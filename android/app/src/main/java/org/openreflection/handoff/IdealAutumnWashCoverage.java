// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Bright warm/green foliage and paper washes: reuse the physical
 * warm hue ray with a brighter paper anchor, retaining the previous
 * rendering in incompatible cool source cells and on proof rejection. */
final class IdealAutumnWashCoverage {
 private IdealAutumnWashCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=20*n&&100L*s.bright<=75*n&&100L*s.dark<=30*n
      &&100L*s.gold>=18*n&&100L*s.red>=12*n&&100L*s.green>=5*n&&100L*s.skin>=6*n
      &&100L*s.blue<8*n&&100L*s.cyan<8*n&&100L*s.violet<=6*n;
 }
 private static void put(byte[]a,int i,int k){
  int sh=(i&1)==0?4:0;a[i/2]=(byte)((a[i/2]&~(15<<sh))|(Photo.codes[k]<<sh));
 }
 static byte[] protect(int[]p,byte[]base,byte[]candidate){
  int w=FrameTools.width(p),h=p.length/w;byte[]out=candidate.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i),now=Vision.ink(candidate,i);
   boolean cool=(l<108&&b>=r-3&&g>=r-5)||(l>=108&&b-r>10&&b-g>4)||(l>=108&&l<235&&Cartoon.spread(r,g,b)<=18);
   if(cool&&(now==2||now==5)&&old!=now)put(out,i,old);
   // A cool dark source may not benefit from an isolated red speck.
   // Restore the existing black/blue anchor, never a different bright
   // or opposing pigment, and leave genuinely warm source untouched.
   if(l<108&&b>=r-3&&g>=r-5&&now==3&&old!=3&&old!=1&&old!=2&&old!=5)put(out,i,old);
   if(l<105&&now==1&&old!=1)put(out,i,old);
  }}return out;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  byte[]candidate=protect(source,baseline,IdealDaylightCoverage.renderAutumnWash(source));
  if(IdealMixedInkProof.rejection(source,baseline,candidate,false)!=null)return baseline;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
