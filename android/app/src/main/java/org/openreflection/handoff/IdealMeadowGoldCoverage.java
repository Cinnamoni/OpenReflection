// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Mixed bright gold/green artwork. Independent physical daylight coverage
 * restores warm highlights while retaining the prior render in materials that
 * cannot safely accept the extra pigment. No camera-derived coverage is used. */
final class IdealMeadowGoldCoverage {
 private IdealMeadowGoldCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<=10*n&&100L*s.bright>=30*n&&100L*s.bright<=65*n&&100L*s.gold>=14*n&&100L*s.gold<=42*n
      &&100L*s.green>=8*n&&100L*s.green<=30*n&&100L*s.red>=15*n&&100L*s.red<=45*n
      &&100L*s.muted>=20*n&&100L*s.muted<=55*n&&100L*s.skin<=20*n&&100L*s.blue<=18*n;
 }
 static byte[] render(int[]p,byte[]b){
  return IdealAuroraCoverage.adaptiveHold(p,b,IdealDaylightCoverage.render(p.clone()),2,0,.9f,1);
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
