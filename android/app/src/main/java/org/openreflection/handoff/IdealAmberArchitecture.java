// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Correct warm amber light before the existing independent Ideal renderer.
 * Shadow and neutral input colours stay exact. The parent renderer remains
 * responsible for all ink transport and source texture handling. */
final class IdealAmberArchitecture{
 private IdealAmberArchitecture(){}
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static int[] adjust(int[]p){
 int[]q=p.clone();
 for(int i=0;i<q.length;i++){
  int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  float gold=ramp((g-b-4)/20f)*ramp((r-g+3)/15f)*ramp((l-95)/40f)*ramp((255-l)/28f);
  if(gold<=0)continue;
  float sc=.55f*gold,bias=8*gold;
  q[i]=Ultra.rgb(Render.clip(Math.round(r+(r-l)*sc-.3f*bias)),Render.clip(Math.round(g+(g-l)*sc+bias)),Render.clip(Math.round(b+(b-l)*sc-.5f*bias)));
 }
 return q;
 }
 static boolean accepts(int[]p,int w,int h){
 int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,warmDark=0,red=0,gold=0,blue=0,cyan=0,violet=0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
 int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
 if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
 if(l<108&&r-b>10&&g-b>3)warmDark++;if(r-g>32&&r-b>35&&l>48)red++;
 if(r-g>7&&g-b>17&&l>100)gold++;if(b-r>20&&b-g>12&&l>35)blue++;
 if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
 if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
 }}
 return n>0&&100L*dark>=30L*n&&100L*dark<=75L*n&&100L*bright>=8L*n&&100L*bright<=40L*n
 &&100L*muted<65L*n&&100L*warmDark>=15L*n&&100L*red>=15L*n&&100L*gold>=15L*n
 &&100L*blue<10L*n&&100L*cyan<=15L*n&&100L*violet<15L*n;
 }
 static int family(int c){int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
 if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)return l>=105?0:1;
 if(g-r>8&&g-b>12&&l>40)return 2;
 if(r-g>7&&g-b>17&&l>100)return 3;
 if(r-g>12&&r-b>9&&l>35)return 4;
 if(b-r>10&&b-g>8&&l>35)return 5;
 if(l>150&&Cartoon.spread(r,g,b)<25)return 6;
 if(l<108&&r-b>10&&g-b>3)return 7;
 if(Cartoon.spread(r,g,b)<25)return 8;
 return 9;}
 /** Local source material proof: RGB RMS, hue angle, opponent magnitude.
  * Compare chroma only when a source block actually has meaningful chroma. */
 static double[][] material(int[]p,byte[]raw,int w,int h){
  int bins=10,step=Math.max(2,Math.round(w*6/1200f));long[]cnt=new long[bins],chromCnt=new long[bins];double[][]sum=new double[3][bins];int[]m=new int[bins];
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){Arrays.fill(m,0);int n=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
   for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){int i=yy*w+xx,c=p[i],d=Studio.PAPER[Vision.ink(raw,i)];n++;m[family(c)]++;sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;}
   double r=(sr-dr)/(double)n,g=(sg-dg)/(double)n,b=(sb-db)/(double)n,rgb=r*r+g*g+b*b;
   double u=(sr-sg)/(double)n,v=(sb-sg)/(double)n,du=(dr-dg)/(double)n,dv=(db-dg)/(double)n,ch=(u-du)*(u-du)+(v-dv)*(v-dv);
   double mag=Math.hypot(u,v),angle=Math.abs(Math.atan2(v,u)-Math.atan2(dv,du));angle=Math.min(angle,2*Math.PI-angle);
   if(Math.hypot(du,dv)<1)angle=Math.PI/2;
   for(int j=0;j<bins;j++)if(m[j]*2>=n){cnt[j]+=m[j];sum[0][j]+=m[j]*rgb;if(mag>=20){chromCnt[j]+=m[j];sum[1][j]+=m[j]*angle;sum[2][j]+=m[j]*ch;}}
  }}
  for(int j=0;j<bins;j++){sum[0][j]=cnt[j]==0?0:Math.sqrt(sum[0][j]/cnt[j]);sum[1][j]=chromCnt[j]==0?0:sum[1][j]*180/(Math.PI*chromCnt[j]);sum[2][j]=chromCnt[j]==0?0:Math.sqrt(sum[2][j]/chromCnt[j]);}
  return sum;}
 static byte[] choose(int[]p,byte[]base,byte[]a){
 int w=FrameTools.width(p),h=p.length/w;int[]b=IdealYellowFeedback.artifacts(p,base,w,h),z=IdealYellowFeedback.artifacts(p,a,w,h),wb=IdealWarmDusk.warmSpots(p,base),wa=IdealWarmDusk.warmSpots(p,a);
 float unit=p.length/1920000f;
 // A local gold correction must not purchase colour accuracy with new
 // conspicuous shadow specks. Leave small stochastic transport variation.
 for(int i=0;i<4;i++)if(z[i]-b[i]>Math.max(3,80*unit)+.01f*b[i])return base;
 for(int i=0;i<4;i++)if(wa[i]-wb[i]>Math.max(3,150*unit)+.025f*wb[i])return base;
 ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
 double[]x=ProofScore.autoMetrics(pp,base,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display),y=ProofScore.autoMetrics(pp,a,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
 if(y[0]-x[0]<.2||100*(y[1]-x[1])<.1)return base;
 double[][]before=material(p,base,w,h),after=material(p,a,w,h);
 if(before[0][3]<=0||after[0][3]>before[0][3]*.97||after[1][3]>before[1][3]*.9)return base;
 for(int j=0;j<10;j++){
 if(after[0][j]>before[0][j]+Math.max(.8,.04*before[0][j]))return base;
 if(after[1][j]>before[1][j]+Math.max(2,.1*before[1][j]))return base;
 if(after[2][j]>before[2][j]+Math.max(1.5,.06*before[2][j]))return base;
 }
 int g0=IdealLuminousGlass.glints(p,base,w,h),g1=IdealLuminousGlass.glints(p,a,w,h);
 if(g0-g1>Math.max(10,100*unit)+.015f*g0)return base;
 return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
 int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
 if(IdealYellowGrid.data()==null)return baseline;
 int[]trial=adjust(source);byte[]alternative=parent.render(trial);
 if(choose(source,baseline,alternative)!=alternative)return baseline;
 System.arraycopy(trial,0,pixels,0,pixels.length);return alternative;
 }
}
