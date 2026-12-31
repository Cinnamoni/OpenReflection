// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Coherent blue/cyan surfaces with visible daylight highlights. Preserve the
 * parent in pale, non-blue and neighbouring material. Only accept a physical
 * coverage proposal after the complete shadow, colour and structure proofs. */
final class IdealCobaltWaterConservation {
 private IdealCobaltWaterConservation(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  // Prefer the dedicated deep-night route for predominantly dark images.
  return 100L*s.blue>=45*n&&100L*s.cyan>=40*n
   &&100L*s.dark>=15*n&&100L*s.dark<=45*n
   &&100L*s.bright>=4*n&&100L*s.bright<=35*n
   &&100L*s.gold<=5*n&&100L*s.green<=8*n&&100L*s.red<=8*n&&100L*s.warm<=5*n;
 }
 static byte[] conserve(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,s=w+1,rad=Math.max(1,Math.round(w*2/1200f));
  int[]sum=new int[s*(h+1)];byte[]a=d.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int n=0;for(int x=0;x<w;x++){
   int c=p[y*w+x],r=c>>16&255,k=c&255,l=Quality.luma(c);
   if(l>=170||k-r<12)n++;
   sum[(y+1)*s+x+1]=sum[y*s+x+1]+n;
  }}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1);
   if(sum[y1*s+x1]-sum[y0*s+x1]-sum[y1*s+x0]+sum[y0*s+x0]>0)IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }}
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],r=c>>16&255,g=c>>8&255,k=c&255,l=Quality.luma(c),v=Vision.ink(a,i),old=Vision.ink(b,i);
   if(k-r>=8&&k-g>=0&&l<155&&v!=old&&(v==2||v==3||v==1&&l<64||v==5&&k-g>9))
    IdealMoonlitCoverage.put(a,i,old);
  }
  return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return IdealPaleCyanConservation.spotsSafe(p,b,a)
   &&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a)
   &&IdealBlueNightConservation.brightSafe(p,b,a)&&IdealCobaltReflection.gradientSafe(p,b,a);
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]a=conserve(p,b,IdealBlueRainCoverage.render(p.clone(),b,false));
  return improved(p,b,a)?a:b;
 }
}
