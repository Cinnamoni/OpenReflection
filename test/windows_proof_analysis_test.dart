// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_proof_analysis.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();

  test('RGB and linear luminance bins conserve pixels and only count full endpoints',(){
    final raster=DesktopProofRaster.scan(Uint8List.fromList([
      0,0,0,255, 255,255,255,255, 255,0,0,255, 128,128,128,255,
    ]),2,2);
    expect(raster.count,4);
    for(final bins in [raster.red,raster.green,raster.blue,raster.luminance]){
      expect(bins.length,256);
      expect(bins.reduce((a,b)=>a+b),4);
    }
    expect(raster.red[255],2);
    expect(raster.green[0],2);
    expect(raster.blue[128],1);
    expect(raster.luminance[0],1);
    expect(raster.luminance[255],1);
    expect(raster.luminance[54],1); // linear red Y=.2126
    expect(raster.luminance[55],1); // 128 sRGB maps to linear Y near .216
    expect(raster.shadows,1);
    expect(raster.highlights,1);
    expect(raster.sample(0,1).red,255);
    expect(raster.sample(0,1).green,0);
    expect(()=>raster.sample(2,0),throwsRangeError);
    expect(()=>DesktopProofRaster.scan(Uint8List(3),1,1),throwsArgumentError);
  });

  test('CIE Lab D65 reference black, white and red',(){
    final black=const DesktopProofSample(0,0,0).lab;
    expect(black.$1,closeTo(0,.001));
    expect(black.$2,closeTo(0,.001));
    expect(black.$3,closeTo(0,.001));
    final white=const DesktopProofSample(255,255,255).lab;
    expect(white.$1,closeTo(100,.01));
    expect(white.$2,closeTo(0,.01));
    expect(white.$3,closeTo(0,.01));
    final red=const DesktopProofSample(255,0,0).lab;
    expect(red.$1,closeTo(53.24,.02));
    expect(red.$2,closeTo(80.09,.02));
    expect(red.$3,closeTo(67.20,.02));
  });

  test('native pigment metadata must contain six nonnegative exact counts',(){
    expect(desktopValidatedPigmentCounts([320000,320000,320000,320000,320000,320000]),
      [320000,320000,320000,320000,320000,320000]);
    expect(desktopValidatedPigmentCounts(Int32List.fromList([1920000,0,0,0,0,0])),[1920000,0,0,0,0,0]);
    expect(desktopValidatedPigmentCounts([1920001,-1,0,0,0,0]),isNull);
    expect(desktopValidatedPigmentCounts([0,0,0,0,0,0]),isNull);
    expect(desktopValidatedPigmentCounts([1920000,0,0,0,0]),isNull);
  });

  test('clipping overlay marks only exact endpoint pixels',()async{
    final raster=DesktopProofRaster.scan(Uint8List.fromList([
      0,0,0,255, 128,128,128,255, 255,255,255,255,
    ]),3,1);
    final image=await raster.clippingOverlay();
    try{
      final pixels=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
      expect(image.width,3);
      expect(image.height,1);
      expect(pixels.getUint8(3),180);
      expect(pixels.getUint8(2),greaterThan(pixels.getUint8(0)));
      expect(pixels.getUint8(7),0);
      expect(pixels.getUint8(11),180);
      expect(pixels.getUint8(8),greaterThan(pixels.getUint8(9)));
    }finally{image.dispose();}
  });

  test('decode the actual full-resolution proof before scanning',()async{
    final recorder=ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const ui.Color(0xff808080),ui.BlendMode.src);
    final picture=recorder.endRecording();
    try{
      final image=await picture.toImage(1200,1600);
      try{
        final png=(await image.toByteData(format:ui.ImageByteFormat.png))!;
        final raster=await DesktopProofRaster.decode(png.buffer.asUint8List(png.offsetInBytes,png.lengthInBytes));
        expect(raster.count,1920000);
        expect(raster.red[128],1920000);
        expect(raster.luminance[55],1920000);
        expect(raster.shadows,0);
        expect(raster.highlights,0);
      }finally{image.dispose();}
    }finally{picture.dispose();}
  });
}
