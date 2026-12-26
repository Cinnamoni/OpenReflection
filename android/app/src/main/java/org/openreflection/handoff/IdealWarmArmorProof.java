// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Refine existing warm-light Ideal routes only when the prepared image
 * improves in both quality metrics, local source families and visible
 * opponent ink. These trials retain the complete prior route on rejection. */
final class IdealWarmArmorProof{
 private IdealWarmArmorProof(){}
 static int burden(int[]a,int[]w){int n=0;for(int i=0;i<4;i++)n+=a[i]+w[i];return n;}
 static int family(int c){
 int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
 if(l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38)return 12;
 return IdealTwilightWater.family(c);
 }
 static double[][] material(int[]p,byte[]raw,int w,int h){
 int bins=13,step=Math.max(2,Math.round(w*6/1200f));long[]cnt=new long[bins],chromCnt=new long[bins];double[][]sum=new double[4][bins];int[]m=new int[bins];
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){Arrays.fill(m,0);int n=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
 for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){int i=yy*w+xx,c=p[i],d=Studio.PAPER[Vision.ink(raw,i)];n++;m[family(c)]++;sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;}
 double r=(sr-dr)/(double)n,g=(sg-dg)/(double)n,b=(sb-db)/(double)n,rgb=r*r+g*g+b*b;
 double u=(sr-sg)/(double)n,v=(sb-sg)/(double)n,du=(dr-dg)/(double)n,dv=(db-dg)/(double)n,ch=(u-du)*(u-du)+(v-dv)*(v-dv);
 double mag=Math.hypot(u,v),angle=Math.abs(Math.atan2(v,u)-Math.atan2(dv,du));angle=Math.min(angle,2*Math.PI-angle);if(Math.hypot(du,dv)<1)angle=Math.PI/2;
 for(int j=0;j<bins;j++)if(m[j]*2>=n){cnt[j]+=m[j];sum[0][j]+=m[j]*rgb;if(mag>=20){chromCnt[j]+=m[j];sum[1][j]+=m[j]*angle;sum[2][j]+=m[j]*ch;}}
 }}
 for(int j=0;j<bins;j++){sum[0][j]=cnt[j]==0?0:Math.sqrt(sum[0][j]/cnt[j]);sum[1][j]=chromCnt[j]==0?0:sum[1][j]*180/(Math.PI*chromCnt[j]);sum[2][j]=chromCnt[j]==0?0:Math.sqrt(sum[2][j]/chromCnt[j]);sum[3][j]=cnt[j];}
 return sum;
 }
 static byte[] choose(int[]p,byte[]base,byte[]a){
 int w=FrameTools.width(p),h=p.length/w;int[]b=IdealYellowFeedback.artifacts(p,base,w,h),z=IdealYellowFeedback.artifacts(p,a,w,h),wb=IdealWarmDusk.warmSpots(p,base),wa=IdealWarmDusk.warmSpots(p,a);
 int old=burden(b,wb),now=burden(z,wa),rem=old-now;float unit=p.length/1920000f;
 if(old<Math.max(3,Math.round(500*unit))||rem<.15f*old||z[2]>b[2]||wa[0]+wa[1]>(wb[0]+wb[1])*.9f)return base;
 for(int i=0;i<4;i++)if(z[i]-b[i]>Math.max(3,100*unit)+.025f*rem||wa[i]-wb[i]>Math.max(3,100*unit)+.025f*rem)return base;
 ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
 double[]x=ProofScore.autoMetrics(pp,base,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display),y=ProofScore.autoMetrics(pp,a,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
 if(y[0]-x[0]<.08||100*(y[1]-x[1])<.05)return base;
 double[][]before=material(p,base,w,h),after=material(p,a,w,h);
 for(int j=0;j<13;j++){
 if(before[3][j]<Math.max(12,p.length*.001))continue;
 if(after[0][j]>before[0][j]+Math.max(.8,.04*before[0][j]))return base;
 if(after[1][j]>before[1][j]+Math.max(2,.1*before[1][j]))return base;
 if(after[2][j]>before[2][j]+Math.max(1.5,.06*before[2][j]))return base;
 }
 if(Math.abs(z[4]-b[4])>Math.max(10,240*unit)+.03f*b[4]&&after[0][3]>before[0][3]*.985)return base;
 int g0=IdealLuminousGlass.glints(p,base,w,h),g1=IdealLuminousGlass.glints(p,a,w,h);if(g0-g1>Math.max(10,100*unit)+.015f*g0)return base;
 return a;
 }
 interface AdaptivePass{byte[] render(int[]source,byte[]baseline);}
 /** Ratio of unintended blue ink to the actual warm shadow material.
  * The strength follows pigment burden rather than a scene identity. */
 static float warmBlueFraction(int[]source,byte[]baseline){
 int n=0,blue=0,w=FrameTools.width(source);
 for(int i=0;i<source.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
 if(l<108&&r-b>10&&g-b>3){n++;if(Vision.ink(baseline,i)==4)blue++;}}
 return blue/(float)Math.max(1,n);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,IdealYellowFeedback.Pass alternative){return select(pixels,parent,(q,b)->alternative.render(q));}
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,AdaptivePass alternative){
 int w=FrameTools.width(pixels),h=pixels.length/w;int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
 if(IdealYellowGrid.data()==null)return baseline;
 int[]warm=IdealWarmDusk.warmSpots(source,baseline);if(warm[0]+warm[1]<Math.max(3,Math.round(500*pixels.length/1920000f)))return baseline;
 int[]trial=source.clone();byte[]a=alternative.render(trial,baseline);
 if(choose(source,baseline,a)!=a)return baseline;System.arraycopy(trial,0,pixels,0,pixels.length);return a;
 }
}
