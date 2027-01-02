// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Dark cool material inside vivid violet/rose artwork. Borrow the existing
 * silver physical-coverage recipe only in a fully cool neighbourhood.
 * Retain the parent if the pigment, tonal or structure proof fails. */
final class IdealVioletSunsetCoverage {
 private IdealVioletSunsetCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=8*n&&100L*s.dark<=30*n
    &&100L*s.bright>=10*n&&100L*s.bright<=40*n
    &&100L*s.blue>=30*n&&100L*s.violet>=15*n
    &&100L*s.rose>=15*n&&100L*s.muted<=20*n;
 }
 static boolean material(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  return l>=8&&l<95&&b-r>=2&&b-g>=4;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p),h=p.length/w,s=w+1,radius=Math.max(1,Math.round(w*2/1200f));
  int[]count=new int[s*(h+1)];byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int n=0;
   for(int x=0;x<w;x++){if(!material(p[y*w+x]))n++;count[(y+1)*s+x+1]=count[y*s+x+1]+n;}
  }
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int x0=Math.max(0,x-radius),x1=Math.min(w,x+radius+1),y0=Math.max(0,y-radius),y1=Math.min(h,y+radius+1);
   if(count[y1*s+x1]-count[y0*s+x1]-count[y1*s+x0]+count[y0*s+x0]!=0)continue;
   int i=y*w+x,l=Quality.luma(p[i]),old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(l<92&&now==1&&old!=1)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }}
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]a=mask(p,base,IdealMixedInk.rasterSilverIce(p.clone()));
  return IdealBrightCelShadowCoverage.proof(p,base,a)
    &&IdealBrightCelShadowCoverage.improves(p,base,a)
    &&IdealVioletShadowField.structurePreserved(p,base,a)?a:base;
 }
}
