// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Backlit warm gold and skin with blue accents. Shape local shadow
 * contrast before physical pigment diffusion without reusing camera LUT
 * patches. Reject any material or correlated shadow detail regression. */
final class IdealWarmGoldCoverage {
 private IdealWarmGoldCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=3*n&&100L*s.dark<=25*n&&100L*s.bright>=8*n&&100L*s.bright<=38*n
    &&100L*s.skin>=12*n&&100L*s.red>=25*n&&100L*s.gold>=18*n
    &&100L*s.blue>=2*n&&100L*s.blue<=20*n&&100L*s.green<=5*n
    &&100L*s.muted>=15*n&&100L*s.muted<=65*n;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels);
  int radius=Math.max(1,Math.round(FrameTools.width(source)*12/1200f));
  int[]adjusted=IdealNeonShadowCoverage.adjust(source,base,radius,.8f,0,95,.3f);
  byte[]candidate=IdealJadePortraitCoverage.render(adjusted,.93f,.3f,.15f,.9f,.8f,.1f,.35f,true);
  if(IdealMixedInkProof.rejection(source,base,candidate,false)!=null||IdealNightFloor.rejection(source,base,candidate)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
