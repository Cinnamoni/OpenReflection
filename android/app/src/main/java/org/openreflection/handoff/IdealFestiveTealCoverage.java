// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Saturated mixed teal and warm ornament material. Select physical
 * coverage only after both material and localized shadow proofs. */
final class IdealFestiveTealCoverage{
 private IdealFestiveTealCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.green>=12*n&&100L*s.cyan>=10*n&&(100L*s.red>=8*n||100L*s.gold>=8*n)
   &&100L*s.dark<=35*n&&100L*s.bright>=8*n&&100L*s.bright<=60*n
   &&100L*s.muted<=35*n&&100L*s.blue<=35*n;
 }
 private static void put(byte[]raw,int i,int ink){
  int sh=(i&1)==0?4:0;raw[i/2]=(byte)((raw[i/2]&~(15<<sh))|(Photo.codes[ink]<<sh));
 }
 static byte[] render(int[]p,byte[]base){
  byte[]a=IdealJadePortraitCoverage.renderFestiveTeal(p);int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   // Keep saturated gold material on the trusted parent path.
   if(IdealMixedInkProof.family(p[i])==6)put(a,i,Vision.ink(base,i));
  }
  return a;
 }
 static void holdShadows(int[]p,byte[]base,byte[]a){
  int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int family=IdealMixedInkProof.family(p[i]);
   if(family==0||family==1)put(a,i,Vision.ink(base,i));
  }
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base);
  String proof=IdealMixedInkProof.rejection(source,base,a,false);
  String shadow=IdealNightFloor.rejection(source,base,a);
  if((proof==null&&shadow!=null)||(proof!=null&&(proof.startsWith("RGB family 0 ")||proof.startsWith("RGB family 1 ")))){
   holdShadows(source,base,a);proof=IdealMixedInkProof.rejection(source,base,a,false);
   shadow=IdealNightFloor.rejection(source,base,a);
  }
  if(proof!=null||shadow!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
