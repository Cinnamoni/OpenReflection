// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Moderately dark cobalt-dominated scenes can retain too much opposing red
 * ink even with small warm highlights. Isolate the existing physical shadow
 * shoulder from earlier trials, preserving the parent unless the complete
 * artifact, detail, material and prepared-score proofs all pass. */
final class IdealCobaltLightCoverage {
 private IdealCobaltLightCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=50*n&&100L*s.deep>=15*n&&100L*s.cool>=75*n
   &&100L*s.blue>=50*n&&100L*s.cyan>=10*n&&100L*s.bright<=6*n
   &&100L*s.warmDark<=3*n&&100L*s.gold<=3*n&&100L*s.green<=3*n
   &&100L*s.red<=8*n&&100L*s.skin<=3*n;
 }
 static boolean needsCoverage(int[]p,byte[]base){
  int w=FrameTools.width(p),bad=0;
  // Skip already clean outputs, in particular near-black and rotated
  // scenes where the previous physical pigment pass has done its work.
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255;
   if(Quality.luma(c)<108&&b-r>=8&&b-g>=4&&Vision.ink(base,i)==3
       &&++bad*140L>=p.length)return true;
  }
  return false;
 }
 static byte[] choose(int[]p,byte[]base){
  if(!needsCoverage(p,base))return base;
  byte[]a=IdealBlueShadowGradient.render(p,base);
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
