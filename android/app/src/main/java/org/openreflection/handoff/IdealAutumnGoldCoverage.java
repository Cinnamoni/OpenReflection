// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Warm red-gold backlit material with substantial dark warm structure.
 * Use the existing measured warm-ink coverage recipe only when independent
 * pigment, tonal, perceptual and structure checks all favour it. */
final class IdealAutumnGoldCoverage {
 private IdealAutumnGoldCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=15*n&&100L*s.dark<=40*n&&100L*s.bright>=10*n&&100L*s.bright<=55*n
   &&100L*s.warmDark>=20*n&&100L*s.gold>=25*n&&100L*s.red>=35*n
   &&100L*s.cool<=8*n&&100L*s.neutral<=15*n&&100L*s.muted<=35*n&&100L*s.skin<8*n;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]a=IdealGoldenBacklightCoverage.choose(p,base);
  if(a==base)return base;
  // GoldenBacklight.choose already passed the identical three pigment/tonal
  // proofs. Keep the additional perceptual and structure gates here.
  return IdealBrightCelShadowCoverage.improves(p,base,a)
    &&IdealVioletShadowField.structurePreserved(p,base,a)?a:base;
 }
}
