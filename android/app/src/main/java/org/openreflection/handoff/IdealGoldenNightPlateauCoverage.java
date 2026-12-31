// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Warm night illumination: preserve genuine neutral tonal gradients and
 * cool shadows while restoring the physically closer warm pigment mixture.
 * Preserve fine parent grain in light taupe cloth, and retain any source
 * material family whose integrated hue became less faithful.
 * All existing structural, colour, speck and glint proofs remain mandatory.
 */
final class IdealGoldenNightPlateauCoverage {
 private IdealGoldenNightPlateauCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=25*n&&100L*s.dark<=50*n&&100L*s.bright>=10*n&&100L*s.bright<=35*n
    &&100L*s.red>=30*n&&100L*s.red<=60*n&&100L*s.gold>=20*n&&100L*s.gold<=45*n
    &&100L*s.warmDark>=25*n&&100L*s.warmDark<=65*n&&100L*s.muted>=25*n
    &&100L*s.cyan<=5*n&&100L*s.blue<=5*n&&100L*s.green<=5*n;
 }
 static byte[] preserve(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p);byte[]a=d.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],r=c>>16&255,g=c>>8&255,k=c&255,l=Quality.luma(c),old=Vision.ink(b,i),now=Vision.ink(d,i);
   boolean keep=Cartoon.spread(r,g,k)<=8&&l<75||l<35||l>235&&old==1
     ||(IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))!=0
     ||(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))!=0
     ||l<108&&k-r>16&&k-g>10&&now==3&&old!=3;
   if(keep)IdealMoonlitCoverage.put(a,i,old);
  }return a;
 }
 static byte[] repair(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*9/1200f));byte[]a=d.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int x1=Math.min(w,x+step),y1=Math.min(h,y+step),n=(x1-x)*(y1-y),neutral=0,lo=255,hi=0,first=-1,same=0,oldfirst=-1,oldsame=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255,v=Vision.ink(d,i),o=Vision.ink(b,i);
    if(first<0){first=v;oldfirst=o;}if(first==v)same++;if(oldfirst==o)oldsame++;
    lo=Math.min(lo,l);hi=Math.max(hi,l);
    if(l>=45&&l<230&&Cartoon.spread(r,g,k)<=25)neutral++;
   }
   if(hi-lo<10||same<n||oldsame==n||neutral*4<n*3)continue;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++)IdealMoonlitCoverage.put(a,yy*w+xx,Vision.ink(b,yy*w+xx));
  }}return a;
 }
 /** Taupe fabric and paper already render with fine parent grain. */
 static byte[] preserveTaupe(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p);byte[]a=d.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],r=c>>16&255,g=c>>8&255,k=c&255,l=Quality.luma(c);
   if(l>=120&&l<=230&&r-g<=14&&g-k>=-3&&Cartoon.spread(r,g,k)<=55)IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }return a;
 }
 /** A colour family with meaningful support must not lose integrated hue. */
 static boolean[] rollbackFamilies(double[][]old,double[][]now,int pixels){
  boolean[]hold=new boolean[10];for(int j=3;j<=8;j++){
   if(old[3][j]<Math.max(12,pixels*.002))continue;
   hold[j]=now[5][j]>old[5][j]||now[0][j]>old[0][j]+Math.max(1.2,.045*old[0][j]);
  }return hold;
 }
 static byte[] preserveHueFamilies(int[]p,byte[]b,byte[]d){
  double[][]old=IdealPastelHueProof.material(p,b),now=IdealPastelHueProof.material(p,d);
  boolean[]hold=rollbackFamilies(old,now,p.length);byte[]a=d.clone();int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   if(hold[IdealPastelHueProof.family(p[i])])IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }return a;
 }
 static byte[] render(int[]p,byte[]b){
  int w=FrameTools.width(p),radius=Math.max(1,Math.round(w*12/1200f));
  byte[]d=IdealJadePortraitCoverage.render(IdealNeonShadowCoverage.adjust(p,b,radius,.8f,0,95,.3f),.93f,.3f,.15f,.9f,.8f,.1f,.35f,true);
  byte[]a=repair(p,b,preserve(p,b,d));
  return preserveHueFamilies(p,b,preserveTaupe(p,b,a));
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]a=render(p,b);
  return IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a)?a:b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=choose(p,b);if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
