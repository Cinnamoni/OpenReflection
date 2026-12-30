// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Muted green/cyan paper washes: keep coherent warm/neutral regions
 * and edges from the parent, then exchange nearby incompatible pigments
 * without changing the local ink totals. */
final class IdealWatercolorPaperCoverage {
 private IdealWatercolorPaperCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=55*n&&100L*s.muted>=50*n&&100L*s.cyan>=2*n
   &&100L*s.green>=3*n&&100L*s.dark<=5*n&&100L*s.rose<=10*n;
 }
 static byte[] preserve(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,stride=w+1,block=Math.max(3,Math.round(27*w/1200f)),rad=Math.max(1,Math.round(2*w/1200f));
  byte[]a=d.clone();int[]mask=new int[stride*(h+1)];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int sum=0;for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255;
   boolean keep=x<2||x>=w-2||y<2||y>=h-2||IdealAuroraCoverage.edge(p,i,w)>16;
   keep|=r-k>10&&g-k>3&&l>=45&&l<230;
   if(keep)sum++;mask[(y+1)*stride+x+1]=mask[y*stride+x+1]+sum;
  }}
  for(int y=0;y<h;y+=block){FrameTools.checkpoint(y);for(int x=0;x<w;x+=block){
   int x1=Math.min(w,x+block),y1=Math.min(h,y+block),n=(x1-x)*(y1-y),warm=0,neutral=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int c=p[yy*w+xx],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255;
    if(r-k>10&&g-k>3&&l>=45&&l<230)warm++;
    if(Cartoon.spread(r,g,k)<=25&&l>=45&&l<230)neutral++;
   }
   if(warm*4>=n*3||neutral*4>=n*3)for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++)IdealMoonlitCoverage.put(a,yy*w+xx,Vision.ink(b,yy*w+xx));
  }}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1);
   if(mask[y1*stride+x1]-mask[y1*stride+x0]-mask[y0*stride+x1]+mask[y0*stride+x0]>0)IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }}
  return a;
 }
 static byte[] exchange(int[]p,byte[]a,int radius,int maxDiff){
  int w=FrameTools.width(p),h=p.length/w;byte[]z=a.clone();boolean[]used=new boolean[p.length];
  for(int y=radius+2;y<h-radius-2;y++){FrameTools.checkpoint(y);for(int x=radius+2;x<w-radius-2;x++){
   int i=y*w+x,c=p[i],k=Vision.ink(z,i);if(used[i])continue;
   int old=IdealAuroraCoverage.badMixed(c,k);if((old&255)==0||IdealAuroraCoverage.edge(p,i,w)>16)continue;
   int best=-1,bestCost=Integer.MAX_VALUE;
   for(int dy=-radius;dy<=radius;dy++)for(int dx=-radius;dx<=radius;dx++){
    if(dx==0&&dy==0)continue;int j=i+dy*w+dx;if(used[j])continue;int d=p[j],n=Vision.ink(z,j);if(n==k)continue;
    int dif=Math.abs((c>>16&255)-(d>>16&255))+Math.abs((c>>8&255)-(d>>8&255))+Math.abs((c&255)-(d&255));
    if(dif>maxDiff||IdealAuroraCoverage.edge(p,j,w)>16)continue;
    int oldJ=IdealAuroraCoverage.badMixed(d,n),newI=IdealAuroraCoverage.badMixed(c,n),newJ=IdealAuroraCoverage.badMixed(d,k);
    if((newI&~old)!=0||(newJ&~oldJ)!=0||Integer.bitCount(newI&255)+Integer.bitCount(newJ&255)>=Integer.bitCount(old&255)+Integer.bitCount(oldJ&255))continue;
    if((IdealAuroraCoverage.badPastel(c,n)&~IdealAuroraCoverage.badPastel(c,k))!=0||(IdealAuroraCoverage.badPastel(d,k)&~IdealAuroraCoverage.badPastel(d,n))!=0)continue;
    int cost=4*(dx*dx+dy*dy)+dif;if(cost<bestCost){best=j;bestCost=cost;}
   }
   if(best>=0){int n=Vision.ink(z,best);IdealMoonlitCoverage.put(z,i,n);IdealMoonlitCoverage.put(z,best,k);used[i]=used[best]=true;}
  }}
  return z;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);}
 static byte[] render(int[]p,byte[]b){byte[]d=IdealPaperWash.raster(p.clone(),false),held=preserve(p,b,d),a=exchange(p,held,1,12);if(improved(p,b,a))return a;a=exchange(p,held,1,30);if(improved(p,b,a))return a;a=exchange(p,held,2,30);return improved(p,b,a)?a:b;}
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
