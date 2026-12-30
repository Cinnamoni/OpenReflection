// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Red, rose and gold illustrations with mid-to-dark hair and fabric.
 * Broaden the existing violet/warm material alternative only after all
 * pigment, material, glint and local shadow proofs agree. No LUT change. */
final class IdealWarmRoseShadowCoverage {
 private IdealWarmRoseShadowCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.red>=30*n&&100L*s.gold>=12*n&&100L*s.rose>=10*n&&100L*s.dark>=12*n&&100L*s.dark<=45*n
   &&100L*s.bright>=15*n&&100L*s.bright<=55*n&&100L*s.green<=10*n&&100L*s.skin<=25*n&&100L*s.warmDark<=12*n;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=IdealVioletWarmLight.render(p,b);
  if(!IdealSnowVioletTone.blueRedBudget(p,b,a)||!IdealAuroraCoverage.improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
