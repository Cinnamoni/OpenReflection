// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Low-key warm/cool mixed illumination: project onto physically attainable
 * pigment coverages without losing the existing neutral/cool shadow detail.
 * The material and correlated shadow proof must accept the complete trial. */
final class IdealLanternFloorCoverage{
 private IdealLanternFloorCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=80*n&&100L*s.deep>=60*n&&100L*s.bright<=5*n
      &&100L*s.muted>=75*n&&100L*s.warmDark>=10*n&&100L*s.cool>=4*n&&100L*s.cool<=25*n
      &&100L*s.gold>=2*n&&100L*s.gold<=15*n;
 }
 static int[] adjust(int[]p){
  int[]a=p.clone();int w=FrameTools.width(p);
  for(int i=0;i<a.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);if(l>=96)continue;
   float target=48+48*(float)Math.pow(l/96.0,1f);
   float lift=Math.max(0,target-l)*.75f;
   float cool=IdealCyanMaterial.ramp((b-r+3)/18f)*IdealCyanMaterial.ramp((b-g+6)/20f)*IdealCyanMaterial.ramp((96-l)/30f);
   float sat=1+.15f*cool;
   a[i]=Ultra.rgb(Render.clip(Math.round(l+(r-l)*sat+lift)),Render.clip(Math.round(l+(g-l)*sat+lift)),Render.clip(Math.round(l+(b-l)*sat+lift)));
  }return a;
 }
 static byte[] render(int[]p,byte[]base){
  int[]q=adjust(p);byte[]a=IdealDaylightCoverage.render(q);int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,ink=Vision.ink(a,i),old=Vision.ink(base,i),pick=ink;
   boolean cool=l<108&&b>=r-4&&b>=g-4,neutral=l<100&&Cartoon.spread(r,g,b)<20;
   boolean warm=l<108&&r-b>8&&r-g>3;
   if(neutral)pick=old;
   if(cool&&(ink==2||ink==3||ink==5||ink==1&&l<85)){
    pick=old;
   }
   if(warm&&(ink==4||ink==5))pick=old;
   if(l<8&&Cartoon.spread(r,g,b)<10)pick=0;
   int sh=(i&1)==0?4:0;a[i/2]=(byte)((a[i/2]&~(15<<sh))|(Photo.codes[pick]<<sh));
  }return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base);
  if(IdealMixedInkProof.rejection(source,base,a,false)!=null||IdealNightFloor.rejection(source,base,a)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
