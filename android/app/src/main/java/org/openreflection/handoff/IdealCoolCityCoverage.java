// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Cool, predominantly cyan/blue material with extensive shadows and a
 * luminous background. Preserve the parent's neutral/warm and deep-shadow
 * structure in source-local blocks before testing independent coverage.
 * No change to the spectral LUT, camera or other profiles. */
final class IdealCoolCityCoverage {
 private IdealCoolCityCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=30*n&&100L*s.dark<=80*n&&100L*s.deep>=10*n&&100L*s.deep<=60*n
      &&100L*s.bright>=2*n&&100L*s.bright<=35*n&&100L*s.cyan>=28*n&&100L*s.cyan<=85*n
      &&100L*s.blue>=12*n&&100L*s.blue<=75*n&&100L*s.green<=20*n&&100L*s.red<=7*n
      &&100L*s.gold<=7*n&&100L*s.warmDark<=7*n;
 }
 static byte[] hold(int[]p,byte[]base,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*9/1200f));byte[]a=d.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){int n=0,neu=0,warm=0,deep=0;
   int y1=Math.min(h,y+step),x1=Math.min(w,x+step);
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int c=p[yy*w+xx],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,z=c&255;n++;
    if(l>=45&&l<230&&Cartoon.spread(r,g,z)<=25)neu++;
    if(l>=45&&l<230&&r-z>10&&g-z>3)warm++;
    if(l<35)deep++;
   }
   if(neu*4<n*3&&warm*4<n*3&&deep*4<n*3)continue;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(base,i));}
  }}
  return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]a=hold(p,base,IdealBlueShadowGradient.render(p,base));
  if(improved(p,base,a))return a;
  a=hold(p,base,IdealCyanMistCoverage.render(p.clone(),base));
  return improved(p,base,a)?a:base;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]base=parent.render(pixels),a=choose(p,base);
  if(a==base)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
