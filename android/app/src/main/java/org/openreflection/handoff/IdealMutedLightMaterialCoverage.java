// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Extend local warm/cool pigment balancing to lighter, mixed-material
 * illustrations, while retaining the exact earlier dark-material route.
 * The existing tile comparison and complete material, shadow, hue and
 * glint proof remain mandatory; rejection returns the unchanged parent.
 */
final class IdealMutedLightMaterialCoverage {
 private IdealMutedLightMaterialCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=5*n&&100L*s.dark<=25*n&&100L*s.bright>=20*n&&100L*s.bright<=55*n
    &&100L*s.muted>=40*n&&100L*s.skin>=18*n&&100L*s.gold>=10*n&&100L*s.gold<=40*n
    &&100L*s.green<=10*n&&100L*s.cyan<=20*n&&100L*s.blue<=25*n;
 }
 static byte[] choose(int[]p,byte[]b){return IdealMutedWarmTileCoverage.choose(p,b);}
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[] p=pixels.clone();byte[]b=parent.render(pixels),a=choose(p,b);
  if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
