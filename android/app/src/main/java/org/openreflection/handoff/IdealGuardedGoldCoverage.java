// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Illustrated warm and neutral material coverage while preserving the parent
 * pigment pattern in dark contrast gradients and blue/cyan structures.
 * The complete candidate must pass all existing independent pigment, hue,
 * material and edge proofs; otherwise return the exact parent. */
final class IdealGuardedGoldCoverage {
 private IdealGuardedGoldCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=5*n&&100L*s.dark<=40*n&&100L*s.bright>=18*n&&100L*s.bright<=65*n
      &&100L*s.neutral>=12*n&&100L*s.neutral<=50*n&&100L*s.muted>=35*n&&100L*s.muted<=85*n
      &&100L*s.skin>=6*n&&100L*s.skin<=35*n&&100L*s.gold>=2*n&&100L*s.gold<=30*n
      &&100L*s.red>=5*n&&100L*s.red<=50*n&&100L*s.blue>=3*n&&100L*s.blue<=35*n
      &&100L*s.green<=25*n&&100L*s.cyan<=25*n;
 }
 private static void restore(byte[]a,byte[]b,int w,int x,int y,int x1,int y1){
  for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));}
 }
 static byte[] shadowHold(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=d.clone();
  for(int pass=0;pass<2;pass++){
   int step=Math.max(2,Math.round(w*(pass==0?8:16)/1200f));
   for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
    int n=0,src=0,x1=Math.min(w,x+step),y1=Math.min(h,y+step);
    for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){src+=Quality.luma(p[yy*w+xx]);n++;}
    if(src<=76*n)restore(a,b,w,x,y,x1,y1);
   }}
  }return a;
 }
 static byte[] blueHold(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*9/1200f));byte[]a=d.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int R=0,G=0,B=0,n=0,votes=0,x1=Math.min(w,x+step),y1=Math.min(h,y+step);
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int c=p[yy*w+xx],r=c>>16&255,g=c>>8&255,z=c&255,l=Quality.luma(c);R+=r;G+=g;B+=z;n++;
    if(z-r>12&&g-r>6&&l>=55&&l<165)votes++;
   }
   double l=(.2126*R+.7152*G+.0722*B)/n;
   if(votes*4>=n*3||B-R>20*n&&B-G>12*n&&l>=40&&l<=160)restore(a,b,w,x,y,x1,y1);
  }}return a;
 }
 static byte[] render(int[]p,byte[]b){
  byte[]a=shadowHold(p,b,IdealMixedInk.rasterIllustratedGold(p.clone()));
  a=IdealAuroraCoverage.adaptiveHold(p,b,a,0,0,.9f,0);
  return blueHold(p,b,a);
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  if(!IdealMutedPaperCoverage.improved(p,b,a))return false;
  IdealProofContext proof=new IdealProofContext(p,b,a);double[][]q=proof.scores();
  return q[1][0]-q[0][0]>=.22&&100*(q[1][1]-q[0][1])>=.20;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
