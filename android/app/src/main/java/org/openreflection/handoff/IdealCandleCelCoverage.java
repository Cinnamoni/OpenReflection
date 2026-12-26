// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Saturated warm low-key scenes: recover shadow and golden paper hues
 * within the physical six-pigment gamut. Try a neutral shadow hold only
 * if the physical candidate passes material proof but fails shadow proof. */
final class IdealCandleCelCoverage{
 private IdealCandleCelCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=55*n&&100L*s.dark<=95*n&&100L*s.deep>=35*n&&100L*s.bright<=10*n
   &&100L*s.warmDark>=20*n&&100L*s.red>=8*n&&100L*s.gold>=2*n&&100L*s.muted>=15*n&&100L*s.muted<=70*n
   &&100L*s.cool<=15*n&&100L*s.skin<=10*n&&100L*s.cyan<=15*n;
 }
 static byte[] guard(int[]p,byte[]base,byte[]raw){
  byte[]a=raw.clone();int w=FrameTools.width(p),h=p.length/w;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(a,i),old=Vision.ink(base,i);
   float hold=(1-IdealCyanMaterial.ramp((l-45)/12f))*.75f;
   hold*=1-IdealCyanMaterial.ramp((Cartoon.spread(r,g,b)-12)/25f);
   float q=(IdealMintGrain.blueNoiseThreshold(x+17,y+29)+1)*.5f;
   if(q<hold&&!(old==1&&l<64))k=old;
   if(l<64&&k==1)k=0;
   if(k!=Vision.ink(a,i))IdealMoonlitCoverage.put(a,i,k);
  }}return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=IdealDaylightCoverage.render(IdealNightFloor.adjust(source));
  if(IdealMixedInkProof.rejection(source,base,a,false)!=null)return base;
  if(IdealNightFloor.rejection(source,base,a)!=null){
   a=guard(source,base,a);
   if(IdealMixedInkProof.rejection(source,base,a,false)!=null||IdealNightFloor.rejection(source,base,a)!=null)return base;
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
