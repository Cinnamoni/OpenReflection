// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Separate warm rose fabric from cyan/lavender reflections in rose-heavy
 * mixed light. Reuse one donor and protect fine boundaries, cool material
 * neighborhoods and new white specks in dim coloured regions. */
final class IdealFestiveRoseCoverage{
 private IdealFestiveRoseCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=3*n&&100L*s.dark<=30*n&&100L*s.deep<=10*n
   &&100L*s.bright>=5*n&&100L*s.bright<=55*n&&100L*s.rose>=25*n
   &&100L*s.red>=25*n&&100L*s.violet>=8*n&&100L*s.skin>=3*n&&100L*s.skin<=30*n
   &&100L*s.cyan<=8*n&&100L*s.green<=8*n&&100L*s.gold<=35*n
   &&100L*s.cool<=30*n&&100L*s.warmDark<=15*n;
 }
 static byte[] preserve(int[]p,byte[]b,byte[]d,boolean neighborhood){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=d.clone();int step=Math.max(1,Math.round(w*8/1200f)),stride=w+1;
  int[]mask=neighborhood?new int[stride*(h+1)]:null;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int sum=0;for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255,o=Vision.ink(b,i),n=Vision.ink(d,i);
   int f=IdealMixedInkProof.family(c),g0=IdealPastelHueProof.family(c);
   if(neighborhood){if(f==10||f==4||g0==5)sum++;mask[(y+1)*stride+x+1]=mask[y*stride+x+1]+sum;}
   if(o==n)continue;
   boolean keep=x<2||x>=w-2||y<2||y>=h-2||IdealAuroraCoverage.edge(p,i,w)>30;
   if(!neighborhood)keep|=f==10;
   keep|=(IdealAuroraCoverage.badMixed(c,n)&~IdealAuroraCoverage.badMixed(c,o))!=0
      ||(IdealAuroraCoverage.badPastel(c,n)&~IdealAuroraCoverage.badPastel(c,o))!=0;
   keep|=n==3&&o!=3&&l<108&&k-r>16&&k-g>10;
   if(keep)IdealMoonlitCoverage.put(a,i,o);
  }}
  if(neighborhood)for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int x0=Math.max(0,x-step),x1=Math.min(w,x+step+1),y0=Math.max(0,y-step),y1=Math.min(h,y+step+1);
   if(mask[y1*stride+x1]-mask[y1*stride+x0]-mask[y0*stride+x1]+mask[y0*stride+x0]>0)
    IdealMoonlitCoverage.put(a,y*w+x,Vision.ink(b,y*w+x));
  }}
  return localWhite(p,b,a);
 }
 static byte[] localWhite(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,S=w+1,rad=Math.max(1,Math.round(w*6/1200f));int allowance=Math.max(1,Math.round(2f*(rad*rad/36f)));int[]delta=new int[S*(h+1)];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int sum=0;for(int x=0;x<w;x++){int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255;if(l<110&&((k-r>3&&k-g>4)||(k-g>10&&r-g>4)))sum+=(Vision.ink(d,i)==1?1:0)-(Vision.ink(b,i)==1?1:0);delta[(y+1)*S+x+1]=delta[y*S+x+1]+sum;}}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255;if(l>=110||!((k-r>3&&k-g>4)||(k-g>10&&r-g>4))||Vision.ink(d,i)!=1||Vision.ink(b,i)==1)continue;int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1);if(delta[y1*S+x1]-delta[y1*S+x0]-delta[y0*S+x1]+delta[y0*S+x0]>allowance)IdealMoonlitCoverage.put(d,i,Vision.ink(b,i));}}return d;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] render(int[]p,byte[]b){
  byte[]d=IdealFestiveTealCoverage.render(p.clone(),b),a=preserve(p,b,d,false);
  if(improved(p,b,a))return a;
  a=preserve(p,b,d,true);
  if(improved(p,b,a))return a;
  d=IdealMixedGoldenDaylight.repair(p,b,IdealDaylightCoverage.renderAutumnWash(p.clone()),9,0,0,1);
  a=IdealAuroraCoverage.adaptiveHold(p,b,d,Math.max(1,Math.round(FrameTools.width(p)/1200f)),0,.9f,1);
  return improved(p,b,a=cleanRepair(p,b,a))?a:b;
 }
 static byte[] cleanRepair(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p);for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255,o=Vision.ink(b,i),n=Vision.ink(d,i);if((IdealAuroraCoverage.badMixed(c,n)&~IdealAuroraCoverage.badMixed(c,o))!=0||(IdealAuroraCoverage.badPastel(c,n)&~IdealAuroraCoverage.badPastel(c,o))!=0||(n==3&&o!=3&&l<108&&k-r>16&&k-g>10))IdealMoonlitCoverage.put(d,i,o);}
  return localWhite(p,b,d);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]b=parent.render(pixels),a=render(source,b);
  if(a==b)return b;for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
