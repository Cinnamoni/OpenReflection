// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Muted mixed cool and warm daylight: physical paper pigment coverage
 * with a cool shadow white budget and independent material/detail proof.
 * Preserve unsupported source families and the complete parent on rejection. */
final class IdealSilverIceCoverage {
 private IdealSilverIceCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  boolean mixed=100L*s.muted>=58*n&&100L*s.bright>=8*n&&100L*s.bright<=85*n
   &&100L*s.skin>=5*n&&100L*s.blue>=8*n&&100L*s.cyan>=4*n&&100L*s.green<=12*n
   &&100L*s.dark<=20*n&&100L*s.red<=25*n&&100L*s.gold<=30*n&&100L*s.violet<=30*n;
  boolean coolDominant=100L*s.muted>=45*n&&100L*s.bright>=15*n&&100L*s.bright<=55*n
   &&100L*s.skin>=3*n&&100L*s.blue>=35*n&&100L*s.cyan>=3*n&&100L*s.green<=8*n
   &&100L*s.dark<=20*n&&100L*s.red<=15*n&&100L*s.gold<=15*n&&100L*s.violet<=25*n;
  return mixed||coolDominant;
 }
 static byte[] render(int[]p,byte[]base){
  byte[]raw=IdealMixedInk.rasterSilverIce(p.clone());int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   // The measured residual family contains pale warm light outside
   // the coverage model's calibrated hue families. Keep the parent
   // raster there rather than losing glints or cream/gold separation.
   if(IdealMixedInkProof.family(p[i])==13){int sh=(i&1)==0?4:0;raw[i/2]=(byte)((raw[i/2]&~(15<<sh))|(Photo.codes[Vision.ink(base,i)]<<sh));}
  }
  return raw;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),candidate=render(source,base);
  if(IdealMixedInkProof.rejection(source,base,candidate,false)!=null||IdealNightFloor.rejection(source,base,candidate)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
