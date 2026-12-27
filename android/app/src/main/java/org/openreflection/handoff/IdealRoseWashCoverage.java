// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Physical coverage for warm, rose-rich illustrated daylight. Preserve
 * the parent unless source material and fine shadow detail prove better.
 * A feathered low-luminance lift is only attempted after shadow rejection. */
final class IdealRoseWashCoverage {
 private IdealRoseWashCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=3*n&&100L*s.dark<=30*n&&100L*s.bright>=20*n&&100L*s.bright<=65*n
   &&100L*s.gold>=10*n&&100L*s.gold<=35*n&&100L*s.red>=35*n&&100L*s.red<=80*n
   &&100L*s.rose>=15*n&&100L*s.green<=10*n&&100L*s.cyan<=8*n&&100L*s.skin>=10*n&&100L*s.violet>=3*n;
 }
 static int[] lift(int[]p){
  int[]a=p.clone();int w=FrameTools.width(p);
  for(int i=0;i<a.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c);
   if(l>=115)continue;
   float d=16*IdealCyanMaterial.ramp((115-l)/35f);
   a[i]=Ultra.rgb(Render.clip(Math.round((c>>16&255)+d)),Render.clip(Math.round((c>>8&255)+d)),Render.clip(Math.round((c&255)+d)));
  }return a;
 }
 static byte[] choose(int[]source,byte[]base){
  byte[]a=IdealDaylightCoverage.render(source);
  if(IdealMixedInkProof.rejection(source,base,a,true)!=null)return base;
  if(IdealNightFloor.rejection(source,base,a)!=null){
   a=IdealDaylightCoverage.render(lift(source));
   if(IdealMixedInkProof.rejection(source,base,a,true)!=null||IdealNightFloor.rejection(source,base,a)!=null)return base;
  }return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=choose(source,base);
  if(a==base)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
