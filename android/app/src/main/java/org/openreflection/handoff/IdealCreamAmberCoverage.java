// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Muted cream, gold and warm portrait artwork: independent six-ink warm
 * coverage within coherent source warm regions. The existing amber block
 * renderer retains dark contrast and cool materials, and the full material
 * proof preserves details, hues and true glints before using the candidate. */
final class IdealCreamAmberCoverage {
 private IdealCreamAmberCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.skin>=18*n&&100L*s.skin<=75*n&&100L*s.gold>=20*n&&100L*s.gold<=75*n
      &&100L*s.red>=5*n&&100L*s.red<=50*n&&100L*s.muted>=35*n&&100L*s.muted<=85*n
      &&100L*s.bright>=20*n&&100L*s.bright<=75*n&&100L*s.dark<=30*n
      &&100L*s.blue<=15*n&&100L*s.cyan<=20*n&&100L*s.green<=10*n;
 }
 static byte[] render(int[]p,byte[]base){return IdealAmberCloudCoverage.render(p,base);}
 static boolean improved(int[]p,byte[]b,byte[]a){
  return IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
