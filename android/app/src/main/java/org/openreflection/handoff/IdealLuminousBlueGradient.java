// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Blue-dominant luminous artwork: preserve the existing bright glints and
 * violet light while trying the independent fine blue-black shadow shoulder.
 * The original low-key gradient route remains unchanged. */
final class IdealLuminousBlueGradient {
 private IdealLuminousBlueGradient(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=15*n&&100L*s.dark<=50*n&&100L*s.bright>=10*n&&100L*s.bright<=50*n
      &&100L*s.blue>=55*n&&100L*s.violet>=5*n&&100L*s.violet<=35*n&&100L*s.muted<=35*n
      &&100L*s.gold<=5*n&&100L*s.green<=5*n&&100L*s.skin<=6*n&&100L*s.red<=5*n;
 }
 static byte[] render(int[]p,byte[]base){return IdealBlueShadowGradient.render(p,base);}
 static boolean improved(int[]p,byte[]b,byte[]a){
  return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
