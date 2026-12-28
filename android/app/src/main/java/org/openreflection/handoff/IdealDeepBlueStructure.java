// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Deep cool illumination: local physical blue/black coverage with
 * luminance anchored to the proven parent in coherent blue neighborhoods.
 * Preserve muted midtone material and reject crushed shadow structure,
 * clipped blue plateaus and opposing pigment specks. */
final class IdealDeepBlueStructure{
 private IdealDeepBlueStructure(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=70*n&&100L*s.cool>=85*n&&100L*s.blue>=35*n&&100L*s.cyan>=15*n
    &&100L*s.bright<=2*n&&100L*s.gold<=2*n&&100L*s.green<=4*n&&100L*s.red<=2*n&&100L*s.skin<=3*n&&100L*s.warmDark<=2*n;
 }
 static byte[] local(int[]p,byte[]base,byte[]donor,int step,float mix,int low,int mode,float slope){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=donor.clone();float bl=Quality.luma(Studio.PAPER[0]),bu=Quality.luma(Studio.PAPER[4]),span=bu-bl;
  float[]rank=new float[step*step];int[]ids=new int[step*step];Integer[]order=new Integer[step*step];for(int i=0;i<order.length;i++)order[i]=i;
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int x1=Math.min(w,x+step),y1=Math.min(h,y+step),n=(x1-x)*(y1-y),sr=0,sg=0,sb=0,sl=0,prev=0,now=0,vote=0,cn=0,mn=255,mx=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);sr+=r;sg+=g;sb+=b;sl+=l;
    prev+=Quality.luma(Studio.PAPER[Vision.ink(base,i)]);now+=Quality.luma(Studio.PAPER[Vision.ink(donor,i)]);
    if(b-r>12&&g-r>6&&l>=55&&l<165)vote++;
    if(b-r>12&&g-r>5&&b-g>4)cn++;
    mn=Math.min(mn,l);mx=Math.max(mx,l);
   }
   boolean cobalt=sb-sr>20*n&&sb-sg>12*n&&sl>=40*n&&sl<=160*n;
   boolean blue=vote*4>=n*3;
   if(sl<low*n){
    for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++)IdealMoonlitCoverage.put(a,yy*w+xx,Vision.ink(base,yy*w+xx));continue;
   }
   if(!cobalt&&!blue)continue;
   float target=(mix*prev+(1-mix)*now)/n;
   if(target>bu-1||target<bl+1||cn*4<3*n||(mode==1&&mx-mn>24)||(mode==2&&mx-mn>12)){
    for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++)IdealMoonlitCoverage.put(a,yy*w+xx,Vision.ink(base,yy*w+xx));continue;
   }
   int count=Math.max(1,Math.min(n-1,Math.round(n*(target-bl)/span)));
   float avg=sl/(float)n;int k=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx;ids[k]=i;float l=Quality.luma(p[i]);rank[k]=slope*(l-avg)/span+IdealMintGrain.blueNoiseThreshold(xx,yy)*.7f;k++;
   }
   Arrays.sort(order,0,n,(i,j)->Float.compare(rank[j],rank[i]));
   for(int j=0;j<n;j++)IdealMoonlitCoverage.put(a,ids[order[j]],j<count?4:0);
  }}
  return a;
 }
 static byte[] protect(int[]p,byte[]base,byte[]a,int lmin,int chroma,int rad){
  int w=FrameTools.width(p),h=p.length/w,s=w+1;byte[]z=a.clone();int[]m=new int[s*(h+1)];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int n=0;for(int x=0;x<w;x++){int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);if(l>=lmin&&Cartoon.spread(r,g,b)<=chroma)n++;int i=(y+1)*s+x+1;m[i]=m[i-s]+n;}}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1),n=m[y1*s+x1]-m[y1*s+x0]-m[y0*s+x1]+m[y0*s+x0];
   if(l>=lmin&&Cartoon.spread(r,g,b)<=chroma||n*2>=(x1-x0)*(y1-y0))IdealMoonlitCoverage.put(z,i,Vision.ink(base,i));
  }}return z;
 }
 static byte[] clean(int[]p,byte[]a,int low,int high,int mode,int red,int green,int white){
  int w=FrameTools.width(p),h=p.length/w;byte[]z=a.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(a,i);
   if(l<low||l>high||b-r<8||b-g<0||r-g>8)continue;
   if(mode==1&&l<55&&b-g<8)continue;
   if(k==3&&b-r>=red||k==5&&green>0&&b-g>=green||k==2&&l<65||k==1&&white>0&&l<white)IdealMoonlitCoverage.put(z,i,4);
  }
  }return z;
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
  int[]p=pixels.clone();byte[]base=parent.render(pixels),donor=IdealDarkVioletCoverage.render(p.clone());
  int w=FrameTools.width(p),rad=Math.max(1,Math.round(w*4/1200f));
  byte[]a=protect(p,base,donor,65,38,rad);
  if(!improved(p,base,a)){
   a=clean(p,protect(p,base,local(p,base,donor,Math.max(4,Math.round(w*16/1200f)),1,0,0,1.1f),65,38,rad),35,105,0,8,8,0);
   if(!improved(p,base,a)){
    a=clean(p,protect(p,base,local(p,base,donor,Math.max(4,Math.round(w*9/1200f)),.8f,35,0,1.1f),65,38,rad),35,105,0,8,8,0);
    if(!improved(p,base,a))return base;
   }
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
