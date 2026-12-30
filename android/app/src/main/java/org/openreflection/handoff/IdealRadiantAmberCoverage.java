// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Saturated amber and rose light: use the guarded daylight material
 * alternative, but retain entire cool-blue shadow blocks and exact parent
 * whenever any independent material or structural proof rejects it. */
final class IdealRadiantAmberCoverage {
 private IdealRadiantAmberCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.red>=65*n&&100L*s.gold>=25*n&&100L*s.muted<=25*n&&100L*s.dark<=30*n&&100L*s.bright<=50*n;
 }
 static byte[] preserveBlue(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,block=Math.max(4,Math.round(w*9/1200f));byte[]a=d.clone();
  for(int y=0;y<h;y+=block){FrameTools.checkpoint(y);for(int x=0;x<w;x+=block){
   int x1=Math.min(w,x+block),y1=Math.min(h,y+block),n=(x1-x)*(y1-y),votes=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int c=p[yy*w+xx],r=c>>16&255,g=c>>8&255,k=c&255,l=Quality.luma(c);
    if(k-r>12&&g-r>6&&l>=55&&l<165)votes++;
   }
   if(votes*4<n*3)continue;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));}
  }}return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] render(int[]p,byte[]b){
  byte[]d=IdealDaylightCoverage.render(p.clone());
  for(int rad:new int[]{3,0}){
   byte[]a=IdealAuroraCoverage.adaptiveHold(p,b,d,rad,0,.9f,2);
   a=preserveBlue(p,b,IdealMutedPaperCoverage.guardBlue(p,b,a));
   if(improved(p,b,a))return a;
  }
  return b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
