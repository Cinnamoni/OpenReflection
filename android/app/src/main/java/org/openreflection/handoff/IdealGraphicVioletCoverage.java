// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Blue/violet/rose-rich graphic daylight: preserve already-correct skin,
 * gold and shadow detail while recovering physical coverage in cool ink.
 * A source-local variant is tried only after a colour/material rejection. */
final class IdealGraphicVioletCoverage{
 private IdealGraphicVioletCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<=18*n&&100L*s.bright>=30*n&&100L*s.bright<=70*n
   &&100L*s.blue>=15*n&&100L*s.violet>=18*n&&100L*s.rose>=10*n
   &&100L*s.gold<=12*n&&100L*s.green<=8*n&&100L*s.skin<=10*n
   &&100L*s.red>=6*n&&100L*s.cyan>=3*n&&100L*s.muted<=60*n;
 }
 static byte[] protect(int[]p,byte[]base,byte[]raw){
  byte[]a=raw.clone();int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,k=Vision.ink(raw,i),old=Vision.ink(base,i);
   float dark=1-IdealCyanMaterial.ramp((l-85)/14f);
   float skin=IdealCyanMaterial.ramp((r-g-3)/4f)*IdealCyanMaterial.ramp((54-r+g)/4f)*IdealCyanMaterial.ramp((g-b+9)/4f)*IdealCyanMaterial.ramp((42-g+b)/4f)*IdealCyanMaterial.ramp((l-91)/4f)*IdealCyanMaterial.ramp((240-l)/4f);
   int f=IdealMixedInkProof.family(c);if(f==5||f==6)skin=1;
   if((IdealMintGrain.blueNoiseThreshold(i%w+17,i/w+29)+1)*.5f<Math.max(dark,skin)&&!(l<64&&old==1))k=old;
   if(l<64&&k==1)k=0;if(k!=Vision.ink(raw,i))IdealMoonlitCoverage.put(a,i,k);
  }return a;
 }
 static byte[] regional(int[]p,byte[]base,byte[]raw){
  byte[]a=base.clone();int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,k=Vision.ink(raw,i),old=Vision.ink(base,i),f=IdealMixedInkProof.family(c);
   float blue=IdealCyanMaterial.ramp((b-r+7)/8f)*IdealCyanMaterial.ramp((b-g-6)/8f);
   float violet=IdealCyanMaterial.ramp((r-g-1)/8f)*IdealCyanMaterial.ramp((b-g-5)/8f)*IdealCyanMaterial.ramp((b-r+7)/8f);
   float rose=IdealCyanMaterial.ramp((r-g-8)/10f)*IdealCyanMaterial.ramp((b-g-2)/7f)*IdealCyanMaterial.ramp((r-b+12)/16f);
   float cyan=IdealCyanMaterial.ramp((b-r-8)/10f)*IdealCyanMaterial.ramp((g-r-8)/10f)*IdealCyanMaterial.ramp((58-Math.abs(b-g))/12f);
   float mask=Math.max(Math.max(blue,violet),Math.max(rose,cyan));
   mask=Math.max(mask,IdealCyanMaterial.ramp((30-Cartoon.spread(r,g,b))/20f)*IdealCyanMaterial.ramp((l-135)/40f));
   if(f==5||f==6||f==7)mask=0;mask*=IdealCyanMaterial.ramp((l-65)/18f);
   if(l>180&&k==0&&old!=0)mask=0;
   if((IdealMintGrain.blueNoiseThreshold(i%w+17,i/w+29)+1)*.5f<mask)IdealMoonlitCoverage.put(a,i,k);
  }return a;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]a=protect(p,base,IdealMixedInk.rasterLavender(p.clone()));
  String why=IdealMixedInkProof.rejection(p,base,a,false);
  if(why==null&&IdealNightFloor.rejection(p,base,a)==null)return a;
  if(why==null||!(why.startsWith("chroma family")||why.startsWith("hue family")||why.startsWith("RGB family")||why.startsWith("integrated hue family")))return base;
  a=regional(p,base,IdealDaylightCoverage.render(p));
  if(IdealMixedInkProof.rejection(p,base,a,false)!=null||IdealNightFloor.rejection(p,base,a)!=null)return base;
  return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=choose(source,base);if(a==base)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
