// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Dark, mixed warm-light artwork with blue-violet shadow material. Apply
 * the existing physically attainable night floor only to the cool source
 * material, preserving warm lights, neutral structures and the exact parent
 * whenever independent colour, detail or artifact proofs reject it. */
final class IdealMixedNightBlueCoverage {
 private IdealMixedNightBlueCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=70*n&&100L*s.deep>=35*n&&100L*s.bright<=8*n
   &&100L*s.muted>=60*n&&100L*s.cool>=30*n
   &&100L*s.blue>=10*n&&100L*s.blue<=35*n&&100L*s.cyan<=15*n
   &&100L*s.red>=3*n&&100L*s.red<=15*n&&100L*s.gold<=8*n
   &&100L*s.green<=3*n&&100L*s.skin<=5*n&&100L*s.warmDark<=18*n;
 }
 static boolean material(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  return l>=12&&l<170&&b-r>=6&&Cartoon.spread(r,g,b)<80;
 }
 static boolean needsCoverage(int[]p,byte[]base){
  int w=FrameTools.width(p),count=0;
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   if(Quality.luma(p[i])<65&&Vision.ink(base,i)==1&&++count*1000L>=p.length)return true;
  }
  return false;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p);byte[]a=base.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i];if(!material(c))continue;
   int old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(Quality.luma(c)<92&&now==1&&old!=1)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  if(!needsCoverage(p,base))return base;
  byte[]a=mask(p,base,IdealDaylightCoverage.render(IdealNightFloor.adjust(p)));
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
