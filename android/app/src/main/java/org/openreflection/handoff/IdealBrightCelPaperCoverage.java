// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** High-key cel art on light paper, with distinct blue and warm pigments.
 * Reuse the existing independently solved daylight-material alternative,
 * including its shadow, true-blue, fine-structure and pigment proofs.
 * No source-specific coordinates or LUT changes. */
final class IdealBrightCelPaperCoverage{
 private IdealBrightCelPaperCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=65*n&&100L*s.neutral>=25*n&&100L*s.blue>=5*n
   &&100L*s.gold>=3*n&&100L*s.muted>=40*n&&100L*s.dark<=10*n&&100L*s.green<=10*n;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  return IdealMutedPaperCoverage.select(pixels,parent);
 }
}
