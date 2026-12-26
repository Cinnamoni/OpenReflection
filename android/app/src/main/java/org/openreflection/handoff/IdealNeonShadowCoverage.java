// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Mixed neon and violet illumination: restore the parent’s local
 * shadow luminance floor while recomputing physically feasible pigment
 * coverages from source hue. Rolling column sums keep the local target
 * cheap; no image identity, post-render blur or camera calibration. */
final class IdealNeonShadowCoverage{
 private IdealNeonShadowCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=25*n&&100L*s.dark<=65*n&&100L*s.deep>=7*n
   &&100L*s.bright>=3*n&&100L*s.bright<=25*n&&100L*s.blue>=30*n
   &&100L*s.cyan>=8*n&&100L*s.cyan<=45*n&&100L*s.muted<=55*n
   &&100L*s.violet>=8*n&&100L*s.violet<=45*n&&100L*s.red>=5*n
   &&100L*s.gold>=2*n&&100L*s.green<=8*n&&100L*s.skin<=12*n;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels);
  int radius=Math.max(1,Math.round(FrameTools.width(source)*12/1200f));
  int[]adjusted=adjust(source,base,radius,.8f,0,100);
  byte[]candidate=IdealJadePortraitCoverage.render(adjusted,.34f,.3f,.15f,.9f,.8f,.1f,.35f);
  if(IdealMixedInkProof.rejection(source,base,candidate,false)!=null
     ||IdealNightFloor.rejection(source,base,candidate)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static int[] adjust(int[]p,byte[]base,int radius,float strength,float chroma,int cutoff){
  return adjust(p,base,radius,strength,chroma,cutoff,0);
 }
 static int[] adjust(int[]p,byte[]base,int radius,float strength,float chroma,int cutoff,float contrast){
  int w=FrameTools.width(p),h=p.length/w;int[]a=p.clone(),src=new int[w],dst=new int[w];int[]py=new int[6];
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
    int i=y*w+x,c=p[i],l=Quality.luma(c);if(l>=cutoff)continue;
    int n=(right-left)*(bottom-top);float mean=ss/(float)n,parent=dd/(float)n;
    float t=contrast==0?l+(parent-mean)*strength*ramp((cutoff-l)/20f):l+((parent-mean)*strength+(l-mean)*contrast)*ramp((cutoff-l)/20f);
    float f=1+chroma*ramp((cutoff-l)/30f);
    int r=c>>16&255,g=c>>8&255,b=c&255;
    a[i]=Ultra.rgb(Render.clip(Math.round(t+(r-l)*f)),Render.clip(Math.round(t+(g-l)*f)),Render.clip(Math.round(t+(b-l)*f)));
   }
  }return a;
 }
}
