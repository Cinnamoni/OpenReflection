// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Saturated blue/cyan rain and underwater light: independent physical
 * coverage, reduce opposing yellow/red and unwanted green without
 * flattening local blue gradients. Substantial muted material stays on the parent. Reuse one donor for a conservative
 * second candidate when the chroma-oriented branch fails proof. */
final class IdealBlueRainCoverage{
 private IdealBlueRainCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=10*n&&100L*s.dark<=55*n&&100L*s.blue>=80*n
   &&100L*s.cyan>=45*n&&100L*s.bright<=12*n&&100L*s.muted<=12*n
   &&100L*s.gold<=3*n&&100L*s.green<=5*n&&100L*s.red<=3*n&&100L*s.skin<=3*n;
 }
 static byte[] protect(int[]p,byte[]base,byte[]donor,int step,int mode,int cut){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=donor.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int y1=Math.min(y+step,h),x1=Math.min(x+step,w),n=(x1-x)*(y1-y),min=255,max=0,votes=0,blue=0,src=0,prev=0,now=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i),v=Vision.ink(a,i);
    if(b-r>12&&g-r>6&&l>=55&&l<165)votes++;
    min=Math.min(min,l);max=Math.max(max,l);if(v==4)blue++;src+=l;prev+=Quality.luma(Studio.PAPER[old]);now+=Quality.luma(Studio.PAPER[v]);
   }
   boolean plateau=votes*4>=n*3&&max-min>=10&&blue==n;
   boolean shadow=cut>0&&src<cut*n;
   boolean worse=mode>=1&&votes*4>=n*3&&Math.abs(now-src)>Math.abs(prev-src)+3*n;
   if(!plateau&&!shadow&&!worse)continue;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx,c=p[i],l=Quality.luma(c),old=Vision.ink(base,i),v=Vision.ink(a,i);
    if(mode>=2&&old==1&&l<105)continue;
    IdealMoonlitCoverage.put(a,i,old);
   }
  }}return a;
 }
 static byte[] guard(int[]p,byte[]base,byte[]donor,int step){
  final int bias=12,mode=0;final float strength=.6f;
  int w=FrameTools.width(p),h=p.length/w;byte[]a=donor.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i),v=Vision.ink(a,i);
   boolean cd=l<108&&b>=r-3&&g>=r-5,bl=l>=108&&b-r>10&&b-g>4,nn=l>=108&&l<235&&Cartoon.spread(r,g,b)<=18;
   if(v==5&&(cd||bl||nn)&&b-g>=bias&&(old!=5||mode>=2)){
    float q=(IdealMintGrain.blueNoiseThreshold(x+13,y+29)+1)*.5f;if(q<strength)IdealMoonlitCoverage.put(a,i,mode%2==0?4:old!=5?old:4);
   }
  }}return protect(p,base,a,step,0,0);
 }

 static byte[] render(int[]p,byte[]base,boolean conservative){
  int step=Math.max(4,Math.round(FrameTools.width(p)*9/1200f));
  byte[]d=IdealDarkVioletCoverage.render(p.clone());
  return conservative?protect(p,base,d,step,2,0):guard(p,base,d,step);
 }
 static boolean improved(int[]p,byte[]base,byte[]a){
  if(Arrays.equals(base,a))return false;IdealProofContext proof=new IdealProofContext(p,base,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,base,a)!=null
     ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null
     ||!IdealBlueShadowGradient.structurePreserved(p,base,a)||!IdealCobaltReflection.gradientSafe(p,base,a))return false;
  int w=FrameTools.width(p),h=p.length/w,n=IdealLuminousGlass.glints(p,base,w,h),z=IdealLuminousGlass.glints(p,a,w,h);
  return z>=n-Math.max(10,100*p.length/1920000f)-.015f*n;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]base=parent.render(pixels),d=IdealDarkVioletCoverage.render(p.clone());
  int step=Math.max(4,Math.round(FrameTools.width(p)*9/1200f));
  byte[]a=guard(p,base,d,step);
  if(!improved(p,base,a)){a=protect(p,base,d,step,2,0);if(!improved(p,base,a))return base;}
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
