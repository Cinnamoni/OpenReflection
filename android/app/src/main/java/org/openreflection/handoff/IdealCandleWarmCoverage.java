// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Warm candlelight and rich brown material. Keep the established neutral
 * tonal phase, using independently calibrated amber coverage only in source
 * chromatic materials. Accept only a complete material/structure proof. */
final class IdealCandleWarmCoverage {
 private IdealCandleWarmCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=10*n&&100L*s.dark<=60*n&&100L*s.bright>=8*n&&100L*s.bright<=55*n
    &&100L*s.gold>=22*n&&100L*s.gold<=80*n&&100L*s.red>=20*n&&100L*s.red<=85*n
    &&100L*s.warmDark>=15*n&&100L*s.warmDark<=70*n&&100L*s.blue<=15*n&&100L*s.cyan<=15*n
    &&100L*s.green<=15*n&&100L*s.skin<=35*n&&100L*s.muted>=8*n&&100L*s.muted<=65*n;
 }
 static boolean chromatic(int c){
  return 1-IdealDaylightCoverage.ramp((30-Cartoon.spread(c>>16&255,c>>8&255,c&255))/18f)>.6f;
 }
 static byte[] render(int[]p,byte[]b){
  byte[]d=IdealAmberCloudCoverage.render(p.clone(),b),a=b.clone();int w=FrameTools.width(p),h=p.length/w;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x;if(chromatic(p[i]))IdealMoonlitCoverage.put(a,i,Vision.ink(d,i));
  }}return featherHighlight(p,b,a);
 }
 /** Redither a narrow warm white/yellow shoulder in a shared phase.
  * A small local coverage window avoids mixing two unrelated grain patterns;
  * never touch the true glint region or introduce dark/coloured pigments. */
 static byte[] featherHighlight(int[]p,byte[]b,byte[]a){
  final int lo=216,hi=238;
  int w=FrameTools.width(p),h=p.length/w,rad=Math.max(1,Math.round(w*2/1200f));byte[]out=a.clone();
  float[]row=new float[w+2],next=new float[w+2];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
   for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,bl=c&255,k=Vision.ink(a,i),j=Vision.ink(b,i),z=x+1;
    if(l<lo||l>=hi||r-bl<=10||g-bl<=5||k!=1&&k!=2||j!=1&&j!=2)continue;
    int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1);
    int n=(x1-x0)*(y1-y0),n0=0,n1=0,y0count=0,y1count=0;
    for(int yy=y0;yy<y1;yy++)for(int xx=x0;xx<x1;xx++){
     int at=yy*w+xx,v=p[at],lr=Quality.luma(v),rr=v>>16&255,gg=v>>8&255,bb=v&255;
     if(lr<lo-8||rr-bb<=10||gg-bb<=5)continue;
     int xk=Vision.ink(a,at),xj=Vision.ink(b,at);
     if(xk==1||xk==2){n0++;if(xk==2)y0count++;}
     if(xj==1||xj==2){n1++;if(xj==2)y1count++;}
    }
    if(n0*10<n*8||n1*10<n*8)continue;
    float c0=y0count/(float)n0,c1=y1count/(float)n1;
    float mix=IdealDaylightCoverage.ramp((l-lo)/(float)(hi-lo));
    float target=(1-mix)*c0+mix*c1,err=target+row[z];
    int pick=err+.025f*IdealMintGrain.blueNoiseThreshold(x+17,y+31)>=.5f?2:1;
    IdealMoonlitCoverage.put(out,i,pick);err-=pick==2?1:0;
    row[z+dir]+=err*7/16f;next[z-dir]+=err*3/16f;next[z]+=err*5/16f;next[z+dir]+=err/16f;
   }
   float[]t=row;row=next;next=t;Arrays.fill(next,0);
  }return out;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
