// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** High-key pastel paper and subtle hair/fabric hue. Reuse physical
 * pigment coverage, preserve source-supported blue, cyan and rose
 * where the alternative cannot reproduce them, and keep the full
 * previous raster unless both independent material proofs pass. */
final class IdealPalePaperCoverage {
 private IdealPalePaperCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=90*n&&100L*s.muted>=80*n&&100L*s.neutral>=35*n
   &&100L*s.dark<=3*n&&200L*s.violet>=n;
 }
 static void put(byte[]a,int i,int k){int sh=(i&1)==0?4:0;a[i/2]=(byte)((a[i/2]&~(15<<sh))|(Photo.codes[k]<<sh));}
 static byte[] paperGuard(int[]p,byte[]base,byte[]raw,int mode){
 int w=FrameTools.width(p),h=p.length/w;byte[]a=raw.clone();
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
 int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b),old=Vision.ink(base,i),now=Vision.ink(raw,i);
 boolean skin=l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38;
 boolean neutral=l>=108&&l<235&&span<=18;
 if(l>180&&now==0&&old!=0)put(a,i,mode==0?old:1);
 if(l>235&&span<13&&old==1&&now!=1)put(a,i,1);
 if(skin&&(now==4||now==5)&&old!=4&&old!=5)put(a,i,old);
 if(neutral&&(now==2||now==5)&&old!=now)put(a,i,mode==0?old:1);
 }}
 return a;
 }
 static byte[] hueGuard(int[]p,byte[]base,byte[]raw,int mode){
 int w=FrameTools.width(p),h=p.length/w;byte[]a=raw.clone();
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
 int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b),old=Vision.ink(base,i),now=Vision.ink(raw,i);
 boolean skin=l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38;
 boolean neutral=l>=108&&l<235&&span<=18;
 if(l>180&&now==0&&old!=0)put(a,i,mode==0?old:1);
 if(l>235&&span<13&&old==1&&now!=1)put(a,i,1);
 if(skin&&(now==4||now==5)&&old!=4&&old!=5)put(a,i,old);
 boolean cool=l<108&&b>=r-3&&g>=r-5||l>=108&&b-r>10&&b-g>4||neutral;
 if(cool&&(now==2||now==5)&&old!=now)put(a,i,old==2||old==5?1:old);
 float cyan=IdealCyanMaterial.ramp((g-r-3)/6f)*IdealCyanMaterial.ramp((b-r-3)/6f)*IdealCyanMaterial.ramp((62-Math.abs(b-g))/7f);
 float rose=IdealCyanMaterial.ramp((r-g-8)/7f)*IdealCyanMaterial.ramp((b-g-1)/7f)*IdealCyanMaterial.ramp((r-b+13)/7f);
 float blue=IdealCyanMaterial.ramp((b-r-5)/5f)*IdealCyanMaterial.ramp((b-g-1)/5f);
 float mask=Math.max(Math.max(cyan,blue)*(mode==0?.8f:1f),rose*(mode==2?1f:mode==1?.65f:.3f));
 if((IdealMintGrain.blueNoiseThreshold(x+11,y+21)+1)*.5f<mask)put(a,i,old);
 }}
 return a;
 }
 static boolean proof(int[]source,byte[]base,byte[]candidate){
  return IdealMixedInkProof.rejection(source,base,candidate,false)==null
   &&IdealPastelHueProof.rejection(source,base,candidate)==null;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  byte[]raw=IdealPaperWash.raster(source.clone(),false);
  byte[]candidate=paperGuard(source,baseline,raw,1);
  if(!proof(source,baseline,candidate)){
   candidate=hueGuard(source,baseline,raw,2);
   if(!proof(source,baseline,candidate))return baseline;
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
