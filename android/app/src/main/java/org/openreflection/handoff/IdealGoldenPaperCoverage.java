// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** High-key golden illustration with substantial warm skin and paper light.
 * Reuse independently solved daylight coverage and the established material
 * holds. Warm, neutral and true-blue source details have the same strict
 * acceptance proofs as the previous muted-paper treatment. No LUT change. */
final class IdealGoldenPaperCoverage {
 private IdealGoldenPaperCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<=15*n&&100L*s.bright>=45*n&&100L*s.bright<=85*n
      &&100L*s.gold>=25*n&&100L*s.gold<=75*n&&100L*s.red>=35*n&&100L*s.red<=85*n
      &&100L*s.skin>=8*n&&100L*s.skin<=45*n&&100L*s.blue<=10*n&&100L*s.cyan<=12*n
      &&100L*s.green<=10*n&&100L*s.muted>=10*n&&100L*s.muted<=75*n;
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
