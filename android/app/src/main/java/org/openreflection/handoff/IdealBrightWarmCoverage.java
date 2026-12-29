// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Bright warm illustrated materials and coloured outlines. Reuse the
 * independent warm coverage and adaptive material hold, retaining prior
 * pigment phase and rejecting any failed material or structure proof. */
final class IdealBrightWarmCoverage{
 private IdealBrightWarmCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<=30*n&&100L*s.bright>=40*n&&100L*s.bright<=80*n
   &&100L*s.gold>=15*n&&100L*s.gold<=75*n&&100L*s.red>=20*n&&100L*s.red<=85*n
   &&100L*s.warmDark>=5*n&&100L*s.warmDark<=40*n&&100L*s.skin>=5*n&&100L*s.skin<=45*n
   &&100L*s.muted>=10*n&&100L*s.muted<=65*n&&100L*s.neutral>=5*n&&100L*s.neutral<=45*n
   &&100L*s.blue<=15*n&&100L*s.cyan<=20*n&&100L*s.green<=15*n;
 }
 static byte[] render(int[]p,byte[]b){
  return IdealAuroraCoverage.adaptiveHold(p,b,IdealWarmMaterialBuffer.render(p.clone(),b),1,0,.9f,0);
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
