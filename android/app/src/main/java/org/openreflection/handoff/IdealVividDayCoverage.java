// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Physical coverage for high-chroma mixed warm/cool daylight materials.
 * Distinct golds, scarlets, foliage and blue/cyan remain source-referred.
 * Try restrained cool-green budgets only with the existing material and
 * opposing-pigment proof; preserve the parent exactly if none passes. */
final class IdealVividDayCoverage {
 private IdealVividDayCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<15*n&&100L*s.bright>=15*n&&100L*s.muted<45*n
   &&100L*s.cyan>=12*n&&100L*s.blue>=25*n&&100L*s.green>=3*n&&100L*s.gold>=4*n&&100L*s.red>=6*n;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  for(float green:new float[]{.65f,.45f,.25f}){
   byte[]candidate=IdealMoonlitCoverage.render(source,green,.3f,.4f,.9f,.8f);
   if(IdealMixedInkProof.rejection(source,baseline,candidate,false)==null){
    for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
    return candidate;
   }
  }
  return baseline;
 }
}
