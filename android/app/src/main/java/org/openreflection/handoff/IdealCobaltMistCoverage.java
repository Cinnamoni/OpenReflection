// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Clean opposing pigments in dark blue mist and stone while retaining
 * genuine warm glints and the existing local gradient. The cheap direct
 * repair is attempted first; a source-local optical mix is the fallback. */
final class IdealCobaltMistCoverage {
 private IdealCobaltMistCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=30*n&&100L*s.dark<=45*n&&100L*s.blue>=70*n&&100L*s.blue<=90*n
   &&100L*s.cyan>=20*n&&100L*s.cyan<=50*n&&100L*s.cool>=50*n&&100L*s.cool<=75*n
   &&100L*s.bright<=5*n&&100L*s.warmDark<=3*n&&100L*s.skin<=2*n;
 }
 static boolean clean(int c,int old,int now){
  return (IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))==0
   &&(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))==0;
 }
 static byte[] direct(int[]p,byte[]base){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
   if(l>=65||b-r<4||b-g<3)continue;
   int k=Vision.ink(base,i);if(k!=2&&k!=3&&k!=5)continue;
   int now=l<12?0:4;
   if((IdealMintGrain.blueNoiseThreshold(x+13,y+29)+1)*.5f<1f&&clean(c,k,now))IdealMoonlitCoverage.put(a,i,now);
  }}
  return a;
 }
 static byte[] local(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p),h=p.length/w;final int step=8;byte[]out=base.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int x1=Math.min(w,x+step),y1=Math.min(h,y+step),n=(x1-x)*(y1-y),vote=0,oldSpots=0,newSpots=0,glints=0,dark=0;
   long sr=0,sg=0,sb=0,br=0,bg=0,bb=0,dr=0,dg=0,db=0;
   // Reject a tile before expensive pigment statistics if insufficient source support.
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int c=p[yy*w+xx],l=Quality.luma(c);if(l>=1&&l<75&&(c&255)-(c>>16&255)>18)vote++;if(l<3)dark++;
   }
   if(vote*4<n*3||dark>n/6)continue;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx,c=p[i],old=Vision.ink(base,i),now=Vision.ink(donor,i),o=Studio.PAPER[old],d=Studio.PAPER[now];
    if(Quality.luma(c)>=235&&old==1&&now!=1)glints++;
    oldSpots+=Integer.bitCount(IdealAuroraCoverage.badMixed(c,old))+Integer.bitCount(IdealAuroraCoverage.badPastel(c,old));
    newSpots+=Integer.bitCount(IdealAuroraCoverage.badMixed(c,now))+Integer.bitCount(IdealAuroraCoverage.badPastel(c,now));
    sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;br+=o>>16&255;bg+=o>>8&255;bb+=o&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;
   }
   if(glints>n/40||newSpots>oldSpots)continue;
   double u=sr-sg,v=sb-sg,ou=br-bg,ov=bb-bg,nu=dr-dg,nv=db-dg;
   double ec0=(u-ou)*(u-ou)+(v-ov)*(v-ov),ec1=(u-nu)*(u-nu)+(v-nv)*(v-nv);
   double e0=(sr-br)*(double)(sr-br)+(sg-bg)*(double)(sg-bg)+(sb-bb)*(double)(sb-bb);
   double e1=(sr-dr)*(double)(sr-dr)+(sg-dg)*(double)(sg-dg)+(sb-db)*(double)(sb-db);
   if(ec1>ec0+4*n*(double)n||e1+2*ec1>=e0+2*ec0)continue;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx,c=p[i],o=Vision.ink(base,i),d=Vision.ink(donor,i),l=Quality.luma(c);
    if(l>=235&&o==1&&d!=1||l<92&&d==1&&o!=1||l<3||l>170&&d==0&&o!=0||!clean(c,o,d))continue;
    IdealMoonlitCoverage.put(out,i,d);
   }
  }}
  return out;
 }
 static boolean proven(int[]p,byte[]base,byte[]a){
  return !java.util.Arrays.equals(base,a)&&IdealBrightCelShadowCoverage.proof(p,base,a)
   &&IdealBrightCelShadowCoverage.improves(p,base,a)&&IdealBlueShadowGradient.structurePreserved(p,base,a);
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]a=direct(p,base);
  if(proven(p,base,a))return a;
  a=local(p,base,IdealBlueShadowGradient.render(p.clone(),base));
  return proven(p,base,a)?a:base;
 }
}
