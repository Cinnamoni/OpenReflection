// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Select local physical pigment coverage only when source-aligned mean colour and hue improve. */
final class IdealCoolFurCoverage {
 private IdealCoolFurCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=15*n&&100L*s.dark<=40*n&&100L*s.bright>=5*n&&100L*s.bright<=20*n
   &&100L*s.muted>=40*n&&100L*s.muted<=70*n&&100L*s.blue>=25*n&&100L*s.blue<=55*n
   &&100L*s.violet>=25*n&&100L*s.violet<=50*n&&100L*s.cool>=15*n
   &&100L*s.skin<=15*n&&100L*s.gold<=6*n&&100L*s.green<=6*n;
 }
 static byte[] local(int[]p,byte[]base,byte[]donor){int step=24;double cw=.25;int w=FrameTools.width(p),h=p.length/w;byte[]out=base.clone();
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){int x1=Math.min(w,x+step),y1=Math.min(h,y+step),n=(x1-x)*(y1-y);long sr=0,sg=0,sb=0,br=0,bg=0,bb=0,dr=0,dg=0,db=0;int vote=0,oldSpots=0,newSpots=0,glints=0,dark=0;
 for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int i=yy*w+xx,c=p[i],old=Vision.ink(base,i),now=Vision.ink(donor,i),o=Studio.PAPER[old],d=Studio.PAPER[now],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255;boolean cool=k-r>=6&&(k-g>=1||g-r>=6);if(cool&&l>20&&l<175)vote++;if(l<18)dark++;if(l>=235&&old==1&&now!=1)glints++;oldSpots+=Integer.bitCount(IdealAuroraCoverage.badMixed(c,old))+Integer.bitCount(IdealAuroraCoverage.badPastel(c,old));newSpots+=Integer.bitCount(IdealAuroraCoverage.badMixed(c,now))+Integer.bitCount(IdealAuroraCoverage.badPastel(c,now));sr+=r;sg+=g;sb+=k;br+=o>>16&255;bg+=o>>8&255;bb+=o&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;}
 if(vote*4<n*3||glints>n/40||dark>n/6||newSpots>oldSpots)continue;
 double u=sr-sg,v=sb-sg,oldU=br-bg,oldV=bb-bg,newU=dr-dg,newV=db-dg;
 double ec0=(u-oldU)*(u-oldU)+(v-oldV)*(v-oldV),ec1=(u-newU)*(u-newU)+(v-newV)*(v-newV);
 double e0=(sr-br)*(double)(sr-br)+(sg-bg)*(double)(sg-bg)+(sb-bb)*(double)(sb-bb),e1=(sr-dr)*(double)(sr-dr)+(sg-dg)*(double)(sg-dg)+(sb-db)*(double)(sb-db);
 if(ec1>ec0+4*n*(double)n||e1+cw*ec1>=e0+cw*ec0)continue;
 for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int i=yy*w+xx,c=p[i],o=Vision.ink(base,i),d=Vision.ink(donor,i),l=Quality.luma(c);if(l>=235&&o==1&&d!=1||l<92&&d==1&&o!=1||l<18)continue;if(l>170&&d==0&&o!=0)continue;if(((IdealAuroraCoverage.badMixed(c,d)&~IdealAuroraCoverage.badMixed(c,o))!=0||(IdealAuroraCoverage.badPastel(c,d)&~IdealAuroraCoverage.badPastel(c,o))!=0))continue;int r=c>>16&255,g=c>>8&255,b=c&255;
  if(l<80&&b>=r-3&&g>=r-5&&d==3&&o!=3)continue;
  IdealMoonlitCoverage.put(out,i,d);}
 }}return out;}
 static byte[] choose(int[]p,byte[]base){
  byte[] donor=IdealBlueRainCoverage.render(p.clone(),base,true),candidate=local(p,base,donor);
  return IdealBrightCelShadowCoverage.proof(p,base,candidate)&&IdealBrightCelShadowCoverage.improves(p,base,candidate)?candidate:base;
 }
}
