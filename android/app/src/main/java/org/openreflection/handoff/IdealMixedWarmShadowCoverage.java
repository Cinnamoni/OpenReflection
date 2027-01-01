// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Reduce blue contamination in coherent warm shadows of mixed warm/cool art.
 * Keep highlights, dark outlines and genuinely cool illumination in the parent. */
final class IdealMixedWarmShadowCoverage {
 private IdealMixedWarmShadowCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=30*n&&100L*s.dark<=45*n&&100L*s.bright>=10*n&&100L*s.bright<=45*n
   &&100L*s.red>=8*n&&100L*s.red<=45*n&&100L*s.gold>=8*n&&100L*s.gold<=40*n
   &&100L*s.blue>=5*n&&100L*s.blue<=40*n&&100L*s.cyan>=2*n&&100L*s.cyan<=30*n
   &&100L*s.warmDark>=5*n&&100L*s.warmDark<=35*n&&100L*s.muted<=55*n&&100L*s.skin>=3*n&&100L*s.skin<=30*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>=10&&l<135&&r-b>=5&&g-b>=1;
 }
 static boolean needsCoverage(int[]p,byte[]base){
  int w=FrameTools.width(p),count=0;
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   if(material(p[i])&&Vision.ink(base,i)==4&&++count*1000L>=p.length)return true;
  }
  return false;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p),h=p.length/w,s=w+1;int[]bad=new int[s*(h+1)];byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int n=0;
   for(int x=0;x<w;x++){if(!material(p[y*w+x]))n++;bad[(y+1)*s+x+1]=bad[y*s+x+1]+n;}}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int x0=Math.max(0,x-2),x1=Math.min(w,x+3),y0=Math.max(0,y-2),y1=Math.min(h,y+3);
   if(bad[y1*s+x1]-bad[y0*s+x1]-bad[y1*s+x0]+bad[y0*s+x0]!=0)continue;
   int i=y*w+x,c=p[i],l=Quality.luma(c),old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(l<92&&now==1&&old!=1)continue;
   if(now==3&&old!=3&&(c>>16&255)-(c&255)<15)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }}return a;
 }
 static byte[] choose(int[]p,byte[]base){
  if(!needsCoverage(p,base))return base;
  byte[]a=mask(p,base,IdealCyanMistCoverage.render(p.clone(),base));
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
