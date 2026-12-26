// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Bright mixed warm skin, gold and cool blue materials with little foliage.
 * Remote color families use physical pigment coverages only if the complete
 * existing material and shadow proof passes. */
final class IdealWarmBlueDayCoverage{
 private IdealWarmBlueDayCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<=10*n&&100L*s.bright>=15*n&&100L*s.bright<=55*n&&100L*s.skin>=10*n
      &&100L*s.gold>=12*n&&100L*s.red>=18*n&&100L*s.blue>=7*n&&100L*s.cyan>=5*n&&100L*s.green<=8*n;
 }
 static byte[] render(int[]p,byte[]base){
  byte[]a=IdealJadePortraitCoverage.render(p,.4f,.3f,.25f,.9f,.8f,.2f,.35f);int w=FrameTools.width(p);
  // Retain the parent pigment in muted cool shadows; color improvements
  // must not introduce conspicuous olive/green dots into neutral armor.
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
   if(l<108&&Cartoon.spread(r,g,b)<=28&&b>=r-7&&g>=r-7){int sh=(i&1)==0?4:0;a[i/2]=(byte)((a[i/2]&~(15<<sh))|(Photo.codes[Vision.ink(base,i)]<<sh));}
  }return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base);
  if(IdealMixedInkProof.rejection(source,base,a,false)!=null||IdealNightFloor.rejection(source,base,a)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
