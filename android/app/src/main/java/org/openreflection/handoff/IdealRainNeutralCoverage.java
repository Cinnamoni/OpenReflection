// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Refine muted, cool cyan-lit scenes with dark neutral materials. Compete
 * the source-local neutral and blue-shadow ink recipes independently;
 * retain every parent pigment outside the respective source masks. */
final class IdealRainNeutralCoverage {
 private IdealRainNeutralCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=15*n&&100L*s.dark<=55*n&&100L*s.bright<=25*n
   &&100L*s.cyan>=30*n&&100L*s.blue>=8*n&&100L*s.muted>=45*n
   &&100L*s.skin<=12*n&&100L*s.gold<=6*n&&100L*s.red<=8*n&&100L*s.green<=6*n;
 }
 static boolean blueMaterial(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>=8&&l<95&&b-r>=2&&b-g>=4;
 }
 static byte[] blueMask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p),h=p.length/w,stride=w+1;
  int[]block=new int[(h+1)*stride];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int count=0;
   for(int x=0;x<w;x++){if(!blueMaterial(p[y*w+x]))count++;
    block[(y+1)*stride+x+1]=block[y*stride+x+1]+count;
   }
  }
  byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int x0=Math.max(0,x-2),y0=Math.max(0,y-2),x1=Math.min(w,x+3),y1=Math.min(h,y+3);
   if(block[y1*stride+x1]-block[y0*stride+x1]-block[y1*stride+x0]+block[y0*stride+x0]!=0)continue;
   int i=y*w+x,c=p[i],old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(Quality.luma(c)<92&&now==1&&old!=1)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }}
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]neutral=IdealMoonlitNeutralShadowCoverage.choose(p,base);
  if(neutral!=base&&!IdealVioletShadowField.structurePreserved(p,base,neutral))neutral=base;
  boolean blue=false;
  int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);if(blueMaterial(p[i])){blue=true;break;}}
  if(!blue)return neutral;
  byte[]candidate=blueMask(p,base,IdealJadePortraitCoverage.renderFestiveTeal(p.clone()));
  if(!IdealBrightCelShadowCoverage.proof(p,base,candidate)||!IdealBrightCelShadowCoverage.improves(p,base,candidate)
     ||!IdealVioletShadowField.structurePreserved(p,base,candidate))return neutral;
  // Prefer the second recipe only when both measured objectives improve.
  return neutral==base||IdealBrightCelShadowCoverage.improves(p,neutral,candidate)?candidate:neutral;
 }
}
