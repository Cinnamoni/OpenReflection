// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Preserve cool shadow materials inside red and rose illustrations. */
final class IdealRedRoseCoolCoverage {
 private IdealRedRoseCoolCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=10*n&&100L*s.dark<=50*n
   &&100L*s.bright<=35*n&&100L*s.red>=45*n&&100L*s.rose>=18*n
   &&100L*s.green<=3*n&&100L*s.blue<=25*n&&100L*s.skin>=3*n
   &&100L*s.cool>=5*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>20&&l<180&&b-r>=6&&(b-g>=1||g-r>=6);
 }
 static boolean needsCoverage(int[]p,byte[]base){
  int w=FrameTools.width(p),count=0;
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   if(!material(p[i]))continue;
   int ink=Vision.ink(base,i);
   if((ink==1||ink==2||ink==5)&&++count*1000L>=p.length)return true;
  }
  return false;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p);byte[]a=base.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i];if(!material(c))continue;
   int old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(Quality.luma(c)<92&&now==1&&old!=1)continue;
   // Red can represent violet undertones, but not distinctly blue material.
   if(now==3&&old!=3&&(c&255)-(c>>16&255)>=25)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  if(!needsCoverage(p,base))return base;
  byte[]a=mask(p,base,IdealMixedInk.rasterRose(p.clone(),3));
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
