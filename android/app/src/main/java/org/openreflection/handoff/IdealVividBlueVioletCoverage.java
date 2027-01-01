// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Highly saturated, mixed blue-violet artwork: retain bright clouds,
 * violet and warm detail, replacing only the source-local cool shadow field
 * with the established silver-ice pigment mixture. All independent material
 * and structure proofs must pass or the original raster is retained. */
final class IdealVividBlueVioletCoverage {
 private IdealVividBlueVioletCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.blue>=65*n&&100L*s.violet>=16*n&&100L*s.cyan<=12*n
   &&100L*s.dark>=10*n&&100L*s.dark<=40*n&&100L*s.bright>=5*n&&100L*s.bright<=30*n
   &&100L*s.skin<=3*n&&100L*s.red<=8*n&&100L*s.gold<=5*n
   &&100L*s.green<=3*n&&100L*s.cool>=25*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>=8&&l<95&&b-r>=2&&b-g>=4;
 }
 static boolean needsCoverage(int[]p,byte[]base){
  int w=FrameTools.width(p),bad=0;
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   if(material(p[i])&&Vision.ink(base,i)==3&&++bad*140L>=p.length)return true;
  }
  return false;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  byte[]a=base.clone();int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i];if(!material(c))continue;
   int l=Quality.luma(c),old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(l<92&&now==1&&old!=1)continue;
   if((IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))!=0
       ||(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))!=0)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  if(!needsCoverage(p,base))return base;
  byte[]a=mask(p,base,IdealMixedInk.rasterSilverIce(p.clone()));
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
