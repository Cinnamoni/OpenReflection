// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Source-referred violet/blue coverage for mixed daylight and violet
 * material. Leave the complete previous Ideal path untouched unless
 * hue, detail, smoothness and pigment burden independently improve. */
final class IdealLavenderCoverage {
 private IdealLavenderCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=12*n&&100L*s.bright<=65*n&&100L*s.dark<=33*n
   &&100L*s.violet>=25*n&&100L*s.blue>=25*n&&100L*s.green<=8*n
   &&100L*s.skin<=15*n&&100L*s.muted<=60*n;
 }
 static byte[] render(int[]p,byte[]base){
  byte[]raw=IdealMixedInk.rasterLavender(p.clone());int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int l=Quality.luma(p[i]),old=Vision.ink(base,i),now=Vision.ink(raw,i);
   // Retain parent shadow detail through a smooth source luminance
   // feather and prevent newly introduced bright black stipple.
   if(l<=90||(l<102&&((IdealMintGrain.blueNoiseThreshold(i%w+11,i/w+21)+1)*.5f>IdealCyanMaterial.ramp((l-90)/12f)))||(l>180&&now==0&&old!=0)){
    int sh=(i&1)==0?4:0;raw[i/2]=(byte)((raw[i/2]&~(15<<sh))|(Photo.codes[old]<<sh));
   }
  }return raw;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),candidate=render(source,base);
  if(IdealMixedInkProof.rejection(source,base,candidate,false)!=null||IdealNightFloor.rejection(source,base,candidate)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
