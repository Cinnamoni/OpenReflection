// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Extend the blue-black shadow shoulder to mixed cyan/blue/green illustrations.
 * The source-local mask preserves olive clothes, skin and warm reflected light;
 * only accept candidates that preserve the existing detail and pigment proofs. */
final class IdealMixedBlueReflectionCoverage {
 private IdealMixedBlueReflectionCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=15*n&&100L*s.dark<=55*n&&100L*s.deep<=25*n
   &&100L*s.bright<=20*n&&100L*s.blue>=35*n&&100L*s.cyan>=24*n
   &&100L*s.green>=10*n&&100L*s.skin<=15*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>=8&&l<95&&b-r>=2&&b-g>=4;
 }
 static boolean needsCoverage(int[]p,byte[]base){
  int w=FrameTools.width(p),count=0;
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   if(!material(p[i]))continue;
   int ink=Vision.ink(base,i);
   if((ink==1||ink==2||ink==3)&&++count*1000L>=p.length)return true;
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
  byte[]a=mask(p,base,IdealBlueShadowGradient.render(p,base));
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
