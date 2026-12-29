// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** High-key paper and snow illustrations with rose/cool material. Reuse the
 * independent daylight material holds for bright scenes outside the existing
 * muted-paper gate. The unchanged complete color, texture, shadow and
 * highlight proof rejects alternatives that weaken fine detail. */
final class IdealLuminousRosePaperCoverage {
 private IdealLuminousRosePaperCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<=15*n&&100L*s.bright>60*n&&100L*s.bright<=85*n
      &&100L*s.neutral>=10*n&&100L*s.neutral<=55*n&&100L*s.muted>=45*n
      &&100L*s.rose>=8*n&&100L*s.rose<=35*n&&100L*s.blue<=25*n&&100L*s.green<=8*n&&100L*s.gold<=30*n
      &&100L*s.red>=5*n&&100L*s.red<=45*n&&100L*s.skin>=5*n&&100L*s.skin<=30*n&&100L*s.cyan<=20*n;
 }
 static byte[] render(int[]p,byte[]b){return IdealMutedPaperCoverage.render(p,b);}
 static boolean improved(int[]p,byte[]b,byte[]a){return IdealMutedPaperCoverage.improved(p,b,a);}
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
