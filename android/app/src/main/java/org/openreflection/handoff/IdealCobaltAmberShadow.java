// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Extend the proven low-luminance blue coverage to scenes with
 * opposing cobalt shadows and warm amber illumination. No warm
 * highlight or shared LUT changes: the existing independent proofs
 * decide whether the complete prior output can safely be replaced. */
final class IdealCobaltAmberShadow {
 private IdealCobaltAmberShadow(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=35*n&&100L*s.dark<=75*n&&100L*s.blue>=25*n
      &&100L*s.gold>=5*n&&100L*s.gold<=25*n&&100L*s.red>=7*n&&100L*s.red<=35*n
      &&100L*s.bright>=3*n&&100L*s.bright<=25*n&&100L*s.muted<=50*n
      &&100L*s.green<=5*n&&100L*s.skin<=8*n&&100L*s.warmDark<=8*n;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  return IdealBlueShadowGradient.select(pixels,parent);
 }
}
