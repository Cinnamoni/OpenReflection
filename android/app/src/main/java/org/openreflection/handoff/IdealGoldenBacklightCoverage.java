// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Warm golden backlighting: use independent Ideal physical coverage only
 * where the source supports warm ink. Keep the exact parent if strict
 * colour, shadow, structure, speck or highlight proofs reject a proposal. */
final class IdealGoldenBacklightCoverage {
 private IdealGoldenBacklightCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=8*n&&100L*s.dark<=35*n
   &&100L*s.bright>=10*n&&100L*s.bright<=50*n
   &&100L*s.warmDark>=15*n&&100L*s.gold>=45*n&&100L*s.red>=30*n
   &&100L*s.cool<=10*n&&100L*s.neutral<=20*n&&100L*s.muted<=40*n
   // Leave skin-rich warm material to its established Ember route.
   &&100L*s.skin<12*n;
 }
 static boolean warm(int c,int cutoff){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>20&&l<cutoff&&r-b>=8&&g-b>=2;
 }
 static boolean permitted(int c,int old,int now){
  int l=Quality.luma(c);
  return l>20&&!(l<64&&now==1&&old!=1)&&!(l>235&&old==1&&now!=1)
    &&(IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))==0
    &&(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))==0;
 }
 static byte[] field(int[]p,byte[]base,byte[]d,int cutoff,int radius){
  int w=FrameTools.width(p),h=p.length/w,s=w+1;byte[]a=base.clone();
  int[]sum=radius>0?new int[s*(h+1)]:null;
  if(sum!=null)for(int y=0;y<h;y++){FrameTools.checkpoint(y);int n=0;for(int x=0;x<w;x++){if(!warm(p[y*w+x],cutoff))n++;sum[(y+1)*s+x+1]=sum[y*s+x+1]+n;}}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i];if(!warm(c,cutoff))continue;
   if(sum!=null){int x0=Math.max(0,x-radius),x1=Math.min(w,x+radius+1),y0=Math.max(0,y-radius),y1=Math.min(h,y+radius+1);
    if(sum[y1*s+x1]-sum[y0*s+x1]-sum[y1*s+x0]+sum[y0*s+x0]!=0)continue;}
   int o=Vision.ink(base,i),k=Vision.ink(d,i);if(permitted(c,o,k))IdealMoonlitCoverage.put(a,i,k);
  }}return a;
 }
 static byte[] preserveShadows(int[]p,byte[]base,byte[]d,int step){
  int w=FrameTools.width(p),h=p.length/w,cols=(w+step-1)/step,rows=(h+step-1)/step;boolean[]hold=new boolean[cols*rows];byte[]a=d.clone();
  for(int y=0;y<rows;y++){FrameTools.checkpoint(y*step);for(int x=0;x<cols;x++){int n=0,sum=0;
   for(int yy=y*step;yy<Math.min(h,(y+1)*step);yy++)for(int xx=x*step;xx<Math.min(w,(x+1)*step);xx++){sum+=Quality.luma(p[yy*w+xx]);n++;}
   hold[y*cols+x]=sum<45*n;
  }}
  for(int y=0;y<rows;y++){FrameTools.checkpoint(y*step);for(int x=0;x<cols;x++){boolean keep=false;
   for(int yy=Math.max(0,y-1);yy<=Math.min(rows-1,y+1);yy++)for(int xx=Math.max(0,x-1);xx<=Math.min(cols-1,x+1);xx++)keep|=hold[yy*cols+xx];
   if(!keep)continue;for(int yy=y*step;yy<Math.min(h,(y+1)*step);yy++)for(int xx=x*step;xx<Math.min(w,(x+1)*step);xx++){int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(base,i));}
  }}return a;
 }
 static byte[] protectedTiles(int[]p,byte[]base,byte[]d){
  int w=FrameTools.width(p),step=Math.max(2,Math.round(w*8/1200f));
  byte[]a=preserveShadows(p,base,field(p,base,d,210,0),step);
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,span=Cartoon.spread(r,g,b),old=Vision.ink(base,i),now=Vision.ink(a,i);
   if(old==now)continue;
   boolean bad=l<64&&now==1||l>=115&&l<225&&span<=16&&now==2||l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38&&(now==4||now==5);
   if(bad)IdealMoonlitCoverage.put(a,i,old);
  }return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return IdealSnowVioletTone.blueRedBudget(p,b,a)
    &&IdealAuroraCoverage.improved(p,b,a)
    &&IdealBlueNightConservation.brightSafe(p,b,a);
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]d=IdealGoldenNightPlateauCoverage.render(p,b);
  int w=FrameTools.width(p),radius=Math.max(1,Math.round(w*2/1200f));
  byte[]a=field(p,b,d,115,radius);
  if(improved(p,b,a))return a;
  a=protectedTiles(p,b,d);
  return improved(p,b,a)?a:b;
 }
}
