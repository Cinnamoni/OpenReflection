// SPDX-License-Identifier: GPL-3.0-only
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show compute;

/// Measurements of the exact displayed, opaque sRGB comparison PNG.
/// Pigment counts are deliberately not inferred from these screen colours.
class DesktopProofRaster {
  final int width,height;
  final Uint8List rgba;
  final List<int> red,green,blue,luminance;
  final int shadows,highlights;
  const DesktopProofRaster._(this.width,this.height,this.rgba,
    this.red,this.green,this.blue,this.luminance,this.shadows,this.highlights);

  static final _linear=List<double>.generate(256,(i)=>_linearize(i/255));
  static double _linearize(double v)=>v<=.04045?v/12.92:math.pow((v+.055)/1.055,2.4).toDouble();
  int get count=>width*height;

  factory DesktopProofRaster.scan(Uint8List rgba,int width,int height){
    if(width<=0||height<=0||rgba.length!=width*height*4)throw ArgumentError('Invalid proof pixels');
    final red=List<int>.filled(256,0),green=List<int>.filled(256,0),
      blue=List<int>.filled(256,0),luminance=List<int>.filled(256,0);
    int shadows=0,highlights=0;
    for(int i=0;i<rgba.length;i+=4){
      final r=rgba[i],g=rgba[i+1],b=rgba[i+2];
      red[r]++;green[g]++;blue[b]++;
      final y=.2126*_linear[r]+.7152*_linear[g]+.0722*_linear[b];
      luminance[(y*255).round().clamp(0,255).toInt()]++;
      if(r==0&&g==0&&b==0)shadows++;
      if(r==255&&g==255&&b==255)highlights++;
    }
    return DesktopProofRaster._(width,height,rgba,red,green,blue,luminance,shadows,highlights);
  }

  DesktopProofSample sample(int x,int y){
    if(x<0||x>=width||y<0||y>=height)throw RangeError('Sample outside proof');
    final i=(y*width+x)*4;
    return DesktopProofSample(rgba[i],rgba[i+1],rgba[i+2]);
  }

  static Future<DesktopProofRaster> decode(Uint8List png)async{
    final codec=await ui.instantiateImageCodec(png);
    try{
      final frame=await codec.getNextFrame();
      try{
        final image=frame.image;
        if(image.width!=1200||image.height!=1600)throw StateError('Invalid proof size');
        final data=await image.toByteData(format:ui.ImageByteFormat.rawStraightRgba);
        if(data==null)throw StateError('Unable to read proof');
        // Move the full-frame scan off the UI isolate.
        return await compute(_scanProof,(data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes),image.width,image.height));
      }finally{frame.image.dispose();}
    }finally{codec.dispose();}
  }

  // Only exact RGB endpoints are flagged. They may be intentional in a
  // dithered proof; these measurements are not evidence of sensor clipping.
  Future<ui.Image> clippingOverlay()async{
    final mask=await compute(_clippingMask,rgba);
    final buffer=await ui.ImmutableBuffer.fromUint8List(mask);
    try{
      final descriptor=ui.ImageDescriptor.raw(buffer,width:width,height:height,
        pixelFormat:ui.PixelFormat.rgba8888);
      try{
        final codec=await descriptor.instantiateCodec();
        try{return (await codec.getNextFrame()).image;}
        finally{codec.dispose();}
      }finally{descriptor.dispose();}
    }finally{buffer.dispose();}
  }
}

DesktopProofRaster _scanProof((Uint8List,int,int) input)=>
  DesktopProofRaster.scan(input.$1,input.$2,input.$3);

Uint8List _clippingMask(Uint8List pixels){
  final mask=Uint8List(pixels.length);
  for(int i=0;i<pixels.length;i+=4){
    final r=pixels[i],g=pixels[i+1],b=pixels[i+2];
    if(r==0&&g==0&&b==0){
      // Premultiplied cyan (alpha 180) on full black.
      mask[i+1]=150;mask[i+2]=180;mask[i+3]=180;
    }else if(r==255&&g==255&&b==255){
      // Premultiplied magenta (alpha 180) on full white.
      mask[i]=180;mask[i+2]=130;mask[i+3]=180;
    }
  }
  return mask;
}

/// CIE Lab with sRGB's D65 reference white, not a measured pigment spectrum.
class DesktopProofSample {
  final int red,green,blue;
  const DesktopProofSample(this.red,this.green,this.blue);
  (double,double,double) get lab{
    final r=DesktopProofRaster._linear[red],g=DesktopProofRaster._linear[green],b=DesktopProofRaster._linear[blue];
    double f(double t)=>t>216/24389?math.pow(t,1/3).toDouble():(24389/27*t+16)/116;
    final x=f((.4124564*r+.3575761*g+.1804375*b)/.95047);
    final y=f(.2126729*r+.7151522*g+.0721750*b);
    final z=f((.0193339*r+.1191920*g+.9503041*b)/1.08883);
    return (116*y-16,500*(x-y),200*(y-z));
  }
}

/// Native counts are in the shared Photo.codes order, not the six RGB bins.
List<int>? desktopValidatedPigmentCounts(Object? value){
  if(value is! List||value.length!=6||value.any((v)=>v is! int||v<0))return null;
  final counts=List<int>.from(value);
  return counts.fold<int>(0,(sum,v)=>sum+v)==1200*1600?List<int>.unmodifiable(counts):null;
}

/// Validates the native row-major index map from the approved packed raster.
/// Null means no visibility filtering is possible, rather than guessing inks
/// from a display proof whose RGB values may be simulated or interpolated.
Uint8List? desktopValidatedPigmentIndices(Object? value){
  if(value is! Uint8List||value.length!=1200*1600||value.any((index)=>index>5))return null;
  return Uint8List.fromList(value);
}

/// Opaque neutral gray marks hidden physical pixels; visible pixels stay
/// transparent so the actual existing RGB proof remains unchanged.
Uint8List desktopPigmentMask(Uint8List indices,int visibility){
  final mask=Uint8List(indices.length*4);
  for(int i=0;i<indices.length;i++){
    if((visibility&(1<<indices[i]))!=0)continue;
    final at=i*4;
    final shade=((i%1200~/8+i~/1200~/8)&1)==0?112:144;
    mask[at]=shade;mask[at+1]=shade;mask[at+2]=shade;mask[at+3]=255;
  }
  return mask;
}

Uint8List _pigmentMaskJob((Uint8List,int) args)=>desktopPigmentMask(args.$1,args.$2);

Future<ui.Image> desktopPigmentOverlay(Uint8List indices,int visibility)async{
  final mask=await compute(_pigmentMaskJob,(indices,visibility));
  final buffer=await ui.ImmutableBuffer.fromUint8List(mask);
  try{
    final descriptor=ui.ImageDescriptor.raw(buffer,width:1200,height:1600,
      pixelFormat:ui.PixelFormat.rgba8888);
    try{
      final codec=await descriptor.instantiateCodec();
      try{return (await codec.getNextFrame()).image;}
      finally{codec.dispose();}
    }finally{descriptor.dispose();}
  }finally{buffer.dispose();}
}

/// Immutable counts of the actual six physical pigments in the native proof.
/// Regions use exact integer pixel boundaries (not averages of percentages).
class DesktopPigmentDistribution {
  final List<int> whole;
  final List<List<int>> regions;
  const DesktopPigmentDistribution._(this.whole,this.regions);
  static const width=1200,height=1600,side=3;
  static int regionAt(int x,int y){
    if(x<0||x>=width||y<0||y>=height)throw RangeError('Pixel outside proof');
    return (y*side~/height)*side+x*side~/width;
  }
  factory DesktopPigmentDistribution.scan(Uint8List indices){
    if(indices.length!=width*height)throw ArgumentError('Invalid pigment raster size');
    final whole=List<int>.filled(6,0);
    final regions=List.generate(side*side,(_)=>List<int>.filled(6,0));
    for(int y=0;y<height;y++){
      final row=y*side~/height*side;
      for(int x=0;x<width;x++){
        final ink=indices[y*width+x];
        if(ink>5)throw ArgumentError('Unknown pigment index');
        whole[ink]++;
        regions[row+x*side~/width][ink]++;
      }
    }
    return DesktopPigmentDistribution._(List.unmodifiable(whole),
      List.unmodifiable(regions.map((counts)=>List<int>.unmodifiable(counts))));
  }
  List<int> counts(int? region)=>region==null?whole:regions[region];
  int total(int? region)=>counts(region).fold(0,(sum,n)=>sum+n);
  double percentage(int ink,int? region)=>100.0*counts(region)[ink]/total(region);
  static Future<DesktopPigmentDistribution> analyse(Uint8List indices)=>
    compute(_scanPigmentDistribution,indices);
}

DesktopPigmentDistribution _scanPigmentDistribution(Uint8List indices)=>
  DesktopPigmentDistribution.scan(indices);

/// Ruler-calibrated monitor logical pixels per millimetre. Native DPI is
/// used only as a change token and to convert to the existing pixel zoom.
class DesktopPhysicalCalibration {
  final String monitor;
  final double dpr,logicalPixelsPerMm,panelDiagonalInches;
  const DesktopPhysicalCalibration._(this.monitor,this.dpr,this.logicalPixelsPerMm,this.panelDiagonalInches);
  static DesktopPhysicalCalibration? measure({required String monitor,required double dpr,
      required double logicalRulerPixels,required double measuredMm,required double activeDiagonalInches}){
    if(monitor.isEmpty||!dpr.isFinite||dpr<=0||!logicalRulerPixels.isFinite||
      logicalRulerPixels<40||logicalRulerPixels>1000||!measuredMm.isFinite||
      measuredMm<10||measuredMm>600||!activeDiagonalInches.isFinite||
      activeDiagonalInches<1||activeDiagonalInches>40)return null;
    final density=logicalRulerPixels/measuredMm;
    if(density<.5||density>20)return null;
    final result=DesktopPhysicalCalibration._(monitor,dpr,density,activeDiagonalInches);
    // Never silently clamp a purported actual-size proof.
    if(result.pixelMagnification<.1||result.pixelMagnification>4)return null;
    return result;
  }
  double get panelWidthMm=>panelDiagonalInches*25.4*3/5;
  double get panelHeightMm=>panelDiagonalInches*25.4*4/5;
  double get pixelMagnification=>panelWidthMm*logicalPixelsPerMm*dpr/1200;
  bool matches(String? currentMonitor,double currentDpr)=>
    monitor==currentMonitor&&dpr==currentDpr;
}
