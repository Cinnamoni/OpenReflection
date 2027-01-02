// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Cleaner cool shadows in daylight scenes with strong warm/cool separation.
 * Keep the bright sunlit materials and source outlines outside the correction;
 * accept a different pigment mix only when the independent coverage proof agrees. */
final class IdealDaylightCoolShadowCoverage {
 private IdealDaylightCoolShadowCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=3*n&&100L*s.dark<=30*n&&100L*s.bright>=20*n&&100L*s.bright<=65*n
   &&100L*s.blue>=20*n&&100L*s.blue<=65*n&&100L*s.cyan>=8*n&&100L*s.cyan<=50*n
   &&100L*s.gold>=8*n&&100L*s.gold<=55*n&&100L*s.red<=15*n&&100L*s.warmDark<=8*n
   &&100L*s.skin>=10*n&&100L*s.cool>=10*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>=12&&l<95&&b-r>=2&&b-g>=2&&Cartoon.spread(r,g,b)<=75;
 }
 static boolean needsCoverage(int[]p,byte[]base){
  int w=FrameTools.width(p),count=0;
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   if(material(p[i])){int k=Vision.ink(base,i);if((k==1||k==2||k==3||k==5)&&++count*1000L>=p.length)return true;}
  }
  return false;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p);byte[]a=base.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i];if(!material(c))continue;int old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(old==now||now==1)continue;
   if((IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))!=0
    ||(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))!=0)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  if(!needsCoverage(p,base))return base;
  byte[]a=mask(p,base,IdealCyanMistCoverage.render(p.clone(),base));
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)
     &&IdealVioletShadowField.structurePreserved(p,base,a)?a:base;
 }
}
