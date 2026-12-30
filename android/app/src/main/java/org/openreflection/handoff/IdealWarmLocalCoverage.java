// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Warm daylight and richly coloured paper illustrations. Compare the actual
 * six-ink neighbourhood means against the prepared source. Keep the parent
 * unless a coherent local mixture reduces error and the complete existing
 * material, hue, grain, shadow and glint proofs pass. No LUT change. */
final class IdealWarmLocalCoverage {
 private IdealWarmLocalCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=30*n&&100L*s.bright<=80*n&&100L*s.gold>=12*n&&100L*s.red>=12*n
   &&100L*s.dark<=25*n&&100L*s.warmDark>=3*n&&100L*s.skin<=40*n&&100L*s.cool<=20*n&&100L*s.neutral>=8*n;
 }
 static byte[] blend(int[]p,byte[]b,byte[]d,int step){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=b.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int x1=Math.min(w,x+step),y1=Math.min(h,y+step),n=(x1-x)*(y1-y);
   int sr=0,sg=0,sb=0,br=0,bg=0,bb=0,dr=0,dg=0,db=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx,c=p[i],old=Studio.PAPER[Vision.ink(b,i)],z=Studio.PAPER[Vision.ink(d,i)];
    sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;
    br+=old>>16&255;bg+=old>>8&255;bb+=old&255;
    dr+=z>>16&255;dg+=z>>8&255;db+=z&255;
   }
   double eb=Math.sqrt((double)(sr-br)*(sr-br)+(double)(sg-bg)*(sg-bg)+(double)(sb-bb)*(sb-bb))/n;
   double ed=Math.sqrt((double)(sr-dr)*(sr-dr)+(double)(sg-dg)*(sg-dg)+(double)(sb-db)*(sb-db))/n;
   if(ed+.2f>=eb)continue;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(d,i));
   }
  }}return a;
 }
 static byte[] choose(int[]p,byte[]b){
  int step=Math.max(4,Math.round(FrameTools.width(p)*24/1200f));
  for(boolean autumn:new boolean[]{true,false}){
   byte[]d=autumn?IdealDaylightCoverage.renderAutumnWash(p.clone()):IdealDaylightCoverage.render(p.clone());
   byte[]a=blend(p,b,d,step);
   if(IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a))return a;
  }
  return b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=choose(p,b);if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
