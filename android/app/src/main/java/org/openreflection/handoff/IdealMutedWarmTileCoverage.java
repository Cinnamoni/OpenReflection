// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Warm, predominantly muted illustrations with mixed dark fabric and
 * lighter material. Preserve whole shadow neighbourhoods, not only dark
 * pixels, so local pigment correction cannot crush their existing detail.
 * Compare local six-ink means and keep the parent's exact output unless
 * the complete independent material, hue, shadow and glint proof passes. */
final class IdealMutedWarmTileCoverage{
 private IdealMutedWarmTileCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=15*n&&100L*s.dark<=42*n&&100L*s.muted>=65*n
   &&100L*s.skin>=25*n&&100L*s.skin<=60*n&&100L*s.gold>=7*n&&100L*s.gold<=42*n
   &&100L*s.warmDark>=6*n&&100L*s.warmDark<=30*n&&100L*s.blue<=8*n
   &&100L*s.cyan<=6*n&&100L*s.green<=10*n&&100L*s.bright>=12*n&&100L*s.bright<=48*n;
 }
 static double error(int sr,int sg,int sb,int rr,int rg,int rb){double dr=sr-rr,dg=sg-rg,db=sb-rb,y=.21*dr+.72*dg+.07*db;return y*y+.65*((dr-dg)*(dr-dg)+(db-dg)*(db-dg));}
 static byte[] render(int[]p,byte[]b,byte[]d,int step,int low,int mode,double gain){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=b.clone();int sw=Math.max(2,Math.round(w*8/1200f)),bw=sw*2,cols=(w+bw-1)/bw,rows=(h+bw-1)/bw;
  boolean[]hold=new boolean[cols*rows];
  for(int y=0;y<h;y+=sw){FrameTools.checkpoint(y);for(int x=0;x<w;x+=sw){int n=0,sum=0;
   for(int yy=y;yy<Math.min(h,y+sw);yy++)for(int xx=x;xx<Math.min(w,x+sw);xx++){sum+=Quality.luma(p[yy*w+xx]);n++;}
   if(sum<=n*low)hold[(y/bw)*cols+x/bw]=true;
  }}
  int tile=bw*step;
  for(int y=0;y<h;y+=tile){FrameTools.checkpoint(y);for(int x=0;x<w;x+=tile){
   int y1=Math.min(h,y+tile),x1=Math.min(w,x+tile),badb=0,badd=0,pb=0,pd=0,total=0;boolean stop=false;
   for(int yy=y;yy<y1;yy+=bw)for(int xx=x;xx<x1;xx+=bw)if(hold[(yy/bw)*cols+xx/bw])stop=true;
   if(stop)continue;
   double eb=0,ed=0;
   for(int yy=y;yy<y1;yy+=sw)for(int xx=x;xx<x1;xx+=sw){
    int sr=0,sg=0,sb=0,br=0,bg=0,bb=0,dr=0,dg=0,db=0,n=0;
    for(int v=yy;v<Math.min(y1,yy+sw);v++)for(int u=xx;u<Math.min(x1,xx+sw);u++){
     int i=v*w+u,c=p[i],k=Vision.ink(b,i),j=Vision.ink(d,i),q=Studio.PAPER[k],z=Studio.PAPER[j];
     sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;br+=q>>16&255;bg+=q>>8&255;bb+=q&255;dr+=z>>16&255;dg+=z>>8&255;db+=z&255;n++;
     int bm=IdealAuroraCoverage.badMixed(c,k),dm=IdealAuroraCoverage.badMixed(c,j),bp=IdealAuroraCoverage.badPastel(c,k),dp=IdealAuroraCoverage.badPastel(c,j);
     badb+=Integer.bitCount(bm);badd+=Integer.bitCount(dm);pb+=Integer.bitCount(bp);pd+=Integer.bitCount(dp);
     if(mode==2&&((dm&~bm)!=0||(dp&~bp)!=0))stop=true;
    }
    eb+=error(sr,sg,sb,br,bg,bb)/n;ed+=error(sr,sg,sb,dr,dg,db)/n;total+=n;
   }
   if(stop||mode>=1&&(badd>badb||pd>pb)||ed+gain*total>=eb)continue;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(d,i));}
  }}return a;
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]donor=IdealWarmBlueDayCoverage.render(p.clone(),b);
  // First try the locally closer mixture; if the full proof rejects it,
  // repeat with an additional per-tile artifact-count constraint.
  for(int mode:new int[]{0,1}){
   byte[]a=render(p,b,donor,1,75,mode,5);
   if(IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a))return a;
  }
  return b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=choose(p,b);if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
