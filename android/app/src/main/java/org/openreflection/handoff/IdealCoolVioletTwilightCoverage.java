// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Preserve cool violet/blue twilight surfaces and shadow separation using
 * source-referred pigment coverage, while keeping deep black silhouettes,
 * genuine highlights and all non-cool materials on the parent renderer. */
final class IdealCoolVioletTwilightCoverage {
 private IdealCoolVioletTwilightCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=40*n&&100L*s.dark<=75*n&&100L*s.bright<=12*n
   &&100L*s.muted>=45*n&&100L*s.muted<=85*n
   &&100L*s.blue>=30*n&&100L*s.blue<=60*n&&100L*s.cool>=28*n
   &&100L*s.violet>=4*n&&100L*s.violet<=30*n&&100L*s.skin<=12*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>20&&l<180&&b-r>=6&&(b-g>=1||g-r>=6);
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p);byte[]a=base.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],l=Quality.luma(c);if(!material(c))continue;
   int old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(l<64&&now==1&&old!=1)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]donor=IdealMixedInk.rasterRose(p.clone(),3),a=mask(p,base,donor);
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
