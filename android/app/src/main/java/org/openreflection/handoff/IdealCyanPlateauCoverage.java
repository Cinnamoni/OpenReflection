// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Dark cyan/cobalt illustrations: choose locally closer physical pigment
 * mixtures while keeping coherent shadow neighbourhoods. Where that donor
 * produces a solid blue plateau over genuine colour or tone structure,
 * restore the parent's entire source-derived comparison block. */
final class IdealCyanPlateauCoverage{
 private IdealCyanPlateauCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=58*n&&100L*s.dark<=82*n&&100L*s.deep>=25*n&&100L*s.cool>=72*n
   &&100L*s.blue>=35*n&&100L*s.cyan>=20*n&&100L*s.bright<=5*n&&100L*s.warmDark<=2*n
   &&100L*s.green<=3*n&&100L*s.gold<=2*n&&100L*s.red<=1*n;
 }
 static byte[] repair(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*9/1200f));byte[]a=d.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int y1=Math.min(h,y+step),x1=Math.min(w,x+step),n=0,sr=0,sg=0,sb=0,lo=255,hi=0,votes=0,blue=0,oldBlue=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,k=c&255,l=Quality.luma(c),o=Vision.ink(b,i),q=Vision.ink(d,i);n++;
    sr+=r;sg+=g;sb+=k;lo=Math.min(lo,l);hi=Math.max(hi,l);
    if(k-r>12&&g-r>6&&l>=55&&l<165)votes++;if(q==4)blue++;if(o==4)oldBlue++;
   }
   double lum=(.2126*sr+.7152*sg+.0722*sb)/n;
   boolean cobalt=sb-sr>20*n&&sb-sg>12*n&&lum>=40&&lum<=160,blueRegion=votes*4>=3*n;
   if((cobalt||blueRegion)&&blue==n&&oldBlue<n&&(hi-lo>=10||cobalt)){
    for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));}
   }
  }}return a;
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]donor=IdealDaylightCoverage.renderAutumnWash(p.clone());
  for(int low:new int[]{50,55}){
   byte[]a=repair(p,b,IdealMutedWarmTileCoverage.render(p,b,donor,1,low,1,0));
   if(IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a))return a;
  }
  return b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=choose(p,b);if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
