// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Chroma-rich red/gold scenes: recover reachable paper luminance while
 * retaining local warm chroma and shadow contrast in a single coverage
 * diffusion. A distinct material and gradient proof protects prior results. */
final class IdealSaturatedSunsetCoverage {
 private IdealSaturatedSunsetCoverage(){}
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=3*n&&100L*s.dark<=35*n&&100L*s.bright>=10*n&&100L*s.bright<=65*n
   &&100L*s.skin<=15*n&&100L*s.red>=55*n&&100L*s.gold>=20*n
   &&100L*s.blue<=15*n&&100L*s.green<=5*n&&100L*s.muted<=25*n;
 }
 static int[] adjust(int[]p,byte[]base,int radius){
  int w=FrameTools.width(p),h=p.length/w;int[]a=p.clone(),src=new int[w],dst=new int[w],py=new int[6];
  for(int k=0;k<6;k++)py[k]=Quality.luma(Studio.PAPER[k]);
  int top=0,bottom=Math.min(h,radius+1);
  for(int y=0;y<bottom;y++)for(int x=0;x<w;x++){int i=y*w+x;src[x]+=Quality.luma(p[i]);dst[x]+=py[Vision.ink(base,i)];}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);
   int nt=Math.max(0,y-radius),nb=Math.min(h,y+radius+1);
   for(;top<nt;top++)for(int x=0;x<w;x++){int i=top*w+x;src[x]-=Quality.luma(p[i]);dst[x]-=py[Vision.ink(base,i)];}
   for(;bottom<nb;bottom++)for(int x=0;x<w;x++){int i=bottom*w+x;src[x]+=Quality.luma(p[i]);dst[x]+=py[Vision.ink(base,i)];}
   int left=0,right=Math.min(w,radius+1);long ss=0,dd=0;
   for(int x=0;x<right;x++){ss+=src[x];dd+=dst[x];}
   for(int x=0;x<w;x++){
    int nl=Math.max(0,x-radius),nr=Math.min(w,x+radius+1);
    for(;left<nl;left++){ss-=src[left];dd-=dst[left];}
    for(;right<nr;right++){ss+=src[right];dd+=dst[right];}
    int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
    float sm=ramp((l-90)/15f)*ramp((245-l)/12f)*ramp((r-g-5)/6f)*ramp((55-r+g)/8f)*ramp((g-b+8)/8f)*ramp((42-g+b)/10f);
    float gm=ramp((l-95)/15f)*ramp((r-g-5)/6f)*ramp((50-r+g)/10f)*ramp((g-b-12)/12f);
    float dm=ramp((108-l)/20f),m=Math.max(dm*.85f,Math.max(sm,gm*.7f));if(m<=0)continue;
    int n=(right-left)*(bottom-top);float mean=ss/(float)n,pm=dd/(float)n,t=l+(pm-mean)*m+.6f*(l-mean)*dm;
    a[i]=Ultra.rgb(Render.clip(Math.round(t+r-l)),Render.clip(Math.round(t+g-l)),Render.clip(Math.round(t+b-l)));
   }
  }return a;
 }
 static byte[] render(int[]source,byte[]base){
  int w=FrameTools.width(source),h=source.length/w,radius=Math.max(1,Math.round(w*10/1200f));
  byte[]candidate=IdealMixedInk.rasterSaturatedSunset(adjust(source,base,radius));
  // Preserve genuine bright highlights; the alternative must not add black stipple.
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,old=Vision.ink(base,i),now=Vision.ink(candidate,i);
   if(Quality.luma(source[i])>180&&now==0&&old!=0){
    int sh=(i&1)==0?4:0;candidate[i/2]=(byte)((candidate[i/2]&~(15<<sh))|(Photo.codes[old]<<sh));
   }
  }}return candidate;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),candidate=render(source,base);
  if(IdealMixedInkProof.rejection(source,base,candidate,false)!=null||IdealNightFloor.rejection(source,base,candidate)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
