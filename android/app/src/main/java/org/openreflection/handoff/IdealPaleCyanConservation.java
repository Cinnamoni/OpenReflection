// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** High-key cyan and pale material: preserve real warm colours and small
 * bright structures while independently reducing opposing cool-area specks.
 * The full six-ink material, shadow and bright-detail proof is mandatory. */
final class IdealPaleCyanConservation {
 private IdealPaleCyanConservation(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.cyan>=25*n&&100L*s.bright>=40*n&&100L*s.bright<=80*n
   &&100L*s.dark<=15*n&&100L*s.green<=35*n&&100L*s.red<=25*n&&100L*s.gold<=25*n
   &&100L*s.muted>=20*n&&100L*s.muted<=75*n&&100L*s.neutral>=10*n;
 }
 static byte[] conserve(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*6/1200f));byte[]a=d.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],r=c>>16&255,g=c>>8&255,k=c&255;
   if(r-g>5&&r-k>5)IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int y1=Math.min(h,y+step),x1=Math.min(w,x+step),n=(y1-y)*(x1-x),pale=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int c=p[yy*w+xx],l=Quality.luma(c),span=Cartoon.spread(c>>16&255,c>>8&255,c&255);if(l>=175&&span<=35)pale++;
   }
   if(pale*4>=n*3)for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
   }
  }}
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],r=c>>16&255,g=c>>8&255,k=c&255,l=Quality.luma(c);
   if(l<135&&g>=r-10&&k>=r-10&&Vision.ink(a,i)==3&&Vision.ink(b,i)!=3)
    IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }
  return a;
 }
 static long[] spots(int[]p,byte[]raw){
  int w=FrameTools.width(p);long[]n=new long[8];for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(raw,i);
   if(l<64&&k==1)n[0]++;
   if(l<108&&b>=r-3&&g>=r-5){if(k==3)n[1]++;if(k==2)n[2]++;if(k==5)n[3]++;if(k==1)n[4]++;}
   if(l<108&&r-b>10&&g-b>3&&(k==4||k==5))n[5]++;
   boolean skin=l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38;
   if(skin&&k==4)n[6]++;if(skin&&k==5)n[7]++;
  }return n;
 }
 static boolean spotsSafe(int[]p,byte[]b,byte[]a){
  long[]x=spots(p,b),y=spots(p,a);for(int i=0;i<x.length;i++)if(y[i]>x[i]+Math.max(4,x[i]/40))return false;return true;
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]a=conserve(p,b,IdealMutedPaperCoverage.render(p,b));
  return spotsSafe(p,b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a)&&IdealBlueNightConservation.brightSafe(p,b,a)?a:b;
 }
}
