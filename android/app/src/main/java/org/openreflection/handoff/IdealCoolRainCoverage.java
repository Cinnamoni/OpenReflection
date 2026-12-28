// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Cool blue/cyan-dominant scenes with muted material and little warm
 * pigment. Wider source shadow shoulder retains fine reflective detail.
 * Use only the independent Ideal six-pigment solver; leave the full
 * parent renderer untouched unless all material and artifact checks pass. */
final class IdealCoolRainCoverage {
 private IdealCoolRainCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.blue>=40*n&&100L*s.cyan>=15*n&&100L*s.bright<=35*n&&100L*s.dark<=35*n
    &&100L*s.skin<=15*n&&100L*s.green<=6*n&&100L*s.gold<=6*n&&100L*s.red<=6*n&&100L*s.muted>=12*n;
 }
 static boolean improved(int[]source,byte[]base,byte[]candidate){
  if(Arrays.equals(base,candidate))return false;
  IdealProofContext proof=new IdealProofContext(source,base,candidate);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof))return false;
  if(IdealMixedInkProof.rejection(proof)!=null||IdealNightFloor.rejection(source,base,candidate)!=null
    ||IdealPastelHueProof.rejection(proof)!=null)return false;
  int w=FrameTools.width(source),h=source.length/w;
  int before=IdealLuminousGlass.glints(source,base,w,h),after=IdealLuminousGlass.glints(source,candidate,w,h);
  return before-after<=Math.max(10,100*source.length/1920000f)+.015f*before;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels);
  int[]trial=source.clone();byte[]candidate=IdealMixedInk.raster(trial,40f);
  if(!improved(source,base,candidate))return base;
  System.arraycopy(trial,0,pixels,0,pixels.length);return candidate;
 }
}
