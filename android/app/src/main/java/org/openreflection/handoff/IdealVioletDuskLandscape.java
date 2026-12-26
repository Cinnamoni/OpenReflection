// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

import static org.openreflection.handoff.IdealLight.*;
/** Violet/rose dusk with warm highlights and textured dark material.
 * Keep source-local blue/red hue separation and fine grain with guarded proof. */
final class IdealVioletDuskLandscape{
 private IdealVioletDuskLandscape(){}
 static boolean accepts(int[]p,int w,int h){
 int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,blue=0,green=0,gold=0,violet=0,rose=0,red=0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
 int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
 if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
 if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(b-r>20&&b-g>12&&l>35)blue++;
 if(g-r>8&&g-b>12&&l>40)green++;if(r-g>7&&g-b>17&&l>100)gold++;
 if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
 if(r-g>12&&b-g>4&&r>=b-10&&l>35&&l<235)rose++;
 if(r-g>32&&r-b>35&&l>48)red++;
 }}
 return n>0&&100L*dark>=15L*n&&100L*dark<=65L*n&&100L*bright<=20L*n&&100L*muted<65L*n
 &&100L*violet>=15L*n&&100L*blue>=10L*n&&100L*rose>=5L*n&&100L*gold<=16L*n&&100L*red>=2L*n&&100L*red<=35L*n;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static byte[] raster(int[]p,Panel ideal){
 final float violetS=.65f,redS=.55f,violetLift=12,redBase=.12f,violetShift=0,coolPen=35000;
 final float greenS=.45f,grassLift=0,grassLight=.4f,cyanS=.65f,cyanGreen=.45f,lift=-12,compactS=.65f,jitterS=.15f,pen=coolPen,whitePen=65000,blueBias=.1f,warmPen=30000;
 final int whiteLimit=110;
  int w=FrameTools.width(p),h=p.length/w,rad=Math.max(2,Math.round(w*8/1200f));byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);
  int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
  final int size=16384,stride=16;int[]keys=new int[size],targets=new int[size];boolean[]valid=new boolean[size];float[]values=new float[size*stride];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
  for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t;
  int hash=c*0x9e3779b9;hash^=hash>>>16;int at=hash&(size-1),off=at*stride;
  float m,warm,skin,rose,neutral,dm,vm,cm,gr,cy,cool,wd,jitA,jitB,baseFactor,pigmentValue;
  // Cache only exact source colours; local threshold, texture and residuals remain spatial.
  if(valid[at]&&keys[at]==c){t=targets[at];m=values[off];warm=values[off+1];skin=values[off+2];rose=values[off+3];neutral=values[off+4];dm=values[off+5];vm=values[off+6];cm=values[off+7];gr=values[off+8];cy=values[off+9];cool=values[off+10];wd=values[off+11];jitA=values[off+12];jitB=values[off+13];baseFactor=values[off+14];pigmentValue=values[off+15];}
  else{
  t=ideal.mapped(target(c));
  m=coolLanternMask(c);warm=lanternWarmMask(c);if(m>0)t=coolLanternTarget(t,c,pal,m);if(warm>0)t=lanternWarmTarget(t,c,pal,warm);
  float glint=warmGlintMask(c);if(glint>0)t=warmGlintTarget(t,c,pal,glint);warm=Math.max(glint,warm);
  skin=.8f*IdealWarmToneInk.mask(c);rose=.15f*rainRoseMask(c);neutral=.5f*IdealNeutralPigment.mask(c);dm=IdealCoolKnit.darkMask(c);
  if(skin>0)t=IdealWarmToneInk.target(t,c,pal,skin);if(rose>0)t=rainRoseTarget(t,c,pal,rose);if(neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutral);
  vm=.7f*IdealHighKeyVivid.violet(c);cm=.6f*IdealHighKeyVivid.cyan(c);
  if(vm>0)t=coolLanternTarget(t,c,pal,vm);if(cm>0)t=rainBlueTarget(t,c,pal,cm,.1f,0);
  float purple=IdealVioletPetals.violet(c)*violetS;
  if(purple>0)t=IdealVioletPetals.violetTarget(t,c,pal,purple,redS,violetLift,violetShift,redBase);

  gr=greenS*clearGreenMask(c);cy=cyanS*ramp((g-r-8)/24f)*ramp((b-r-10)/24f)*ramp((b-g+24)/28f)*ramp((yy-50)/35f)*ramp((252-yy)/25f);
  if(gr>0)t=clearGreenTarget(t,c,pal,gr,grassLift,grassLight);
  if(cy>0)t=clearCyanTarget(t,c,pal,cy,cyanGreen,lift);
  float dark=ramp((120-yy)/48f);cool=Math.max(ramp((b-r+2)/14f)*ramp((g-r+6)/15f),ramp((20-Cartoon.spread(r,g,b))/18f))*dark;
  wd=ramp((r-b-8)/18f)*ramp((g-b-2)/16f)*ramp((125-yy)/40f);jitA=ramp((yy-15)/30f);jitB=ramp((246-yy)/30f);
  baseFactor=.8f*Math.max(Math.max(Math.max(m,warm),Math.max(rose,dm*.5f)),Math.max(vm,cm));pigmentValue=gr>cy&&g>b?5:4;
  keys[at]=c;targets[at]=t;valid[at]=true;values[off]=m;values[off+1]=warm;values[off+2]=skin;values[off+3]=rose;values[off+4]=neutral;values[off+5]=dm;values[off+6]=vm;values[off+7]=cm;values[off+8]=gr;values[off+9]=cy;values[off+10]=cool;values[off+11]=wd;values[off+12]=jitA;values[off+13]=jitB;values[off+14]=baseFactor;values[off+15]=pigmentValue;
  }
  int g1=x>0&&x<w-1?Cartoon.distance(p[i-1],p[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(p[i-w],p[i+w]):0,lg=255;
  if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
  float flat=ramp((65-Math.max(g1,g2))/55f),local=ramp((30-lg)/26f),jit=jitterS*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*jitA*jitB;
  int pigment=(int)pigmentValue;
  for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));float axis=yy<110?pal[pigment][k]-pal[0][k]:pal[1][k]-pal[pigment][k];rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*axis));key=(key<<6)|((int)rgb[k]>>2);}
  int ink=IdealTone.protectWhite(protectLantern(ideal.choose(key),c,rgb,pal,m,warm),yy,rgb,pal,16);
  if(skin>0)ink=IdealWarmToneInk.choose(ink,c,rgb,pal,skin);if(neutral>0)ink=IdealNeutralPigment.choose(ink,c,rgb,pal,neutral);
  if(dm>0)ink=IdealTone.protectWhite(IdealCoolKnit.darkGuard(ink,c,rgb,pal,dm),yy,rgb,pal,16);
  if(vm>0||cm>0)ink=IdealTone.protectWhite(IdealHighKeyVivid.guard(ink,c,rgb,pal,vm,cm,.1f),yy,rgb,pal,16);
  if(gr>0)ink=IdealTone.protectWhite(protectClearGrass(ink,c,rgb,pal,gr,18000f),yy,rgb,pal,16);
  // Select from a jointly constrained palette only when bright ink has
  // been introduced into a shadow. Keep teal green rather than forcing blue.
  if((ink==1&&yy<whiteLimit)||(cool>0&&(ink==2||ink==3)&&pen>0)){
   float best=Float.MAX_VALUE;int pick=ink;
   for(int k=0;k<6;k++){float cost=IdealCoolShadowInk.distance(rgb,pal[k])+cool*(k==2?pen:k==3?.7f*pen:k==5?blueBias*pen*ramp((b-g+5)/22f):0)+(k==1?whitePen*ramp((whiteLimit-yy)/36f):0);
    if(cost<best){best=cost;pick=k;}}ink=IdealTone.protectWhite(pick,yy,rgb,pal,16);
  }
  if(wd>0&&(ink==4||ink==5&&r>g+8)){
   float best=Float.MAX_VALUE;int pick=ink;for(int k=0;k<6;k++){float cost=IdealCoolShadowInk.distance(rgb,pal[k])+wd*(k==4?warmPen:k==5?.5f*warmPen*ramp((r-g-4)/15f):0)+(k==1?whitePen*ramp((110-yy)/36f):0);if(cost<best){best=cost;pick=k;}}ink=IdealTone.protectWhite(pick,yy,rgb,pal,16);}
  raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
  float f=Math.max(baseFactor*ramp((35-Math.max(g1,g2))/30f),compactS*flat);
  for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-f);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?1:1-.08f*dm);}
  if(f>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*f;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?1:1-.08f*dm);}
  }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
  for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }


 static int family(int c){int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
 if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)return l>=105?0:1;
 if(g-r>8&&g-b>12&&l>40)return 2;
 if(r-g>7&&g-b>17&&l>100)return 3;
 if(r-g>12&&r-b>9&&l>35)return 4;
 if(b-r>10&&b-g>8&&l>35)return 5;
 if(l>150&&Cartoon.spread(r,g,b)<25)return 6;return 7;}
 /** Local source material proof: RGB RMS, hue angle, opponent magnitude.
  * Compare chroma only when a source block actually has meaningful chroma. */
 static double[][] material(int[]p,byte[]raw,int w,int h){
  int bins=8,step=Math.max(2,Math.round(w*6/1200f));long[]cnt=new long[bins],chromCnt=new long[bins];double[][]sum=new double[3][bins];int[]m=new int[bins];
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
 static byte[] choose(int[]p,byte[]baseline,byte[]alternative){
  int w=FrameTools.width(p),h=p.length/w;int[]b=IdealYellowFeedback.artifacts(p,baseline,w,h),a=IdealYellowFeedback.artifacts(p,alternative,w,h),wb=IdealWarmDusk.warmSpots(p,baseline),wa=IdealWarmDusk.warmSpots(p,alternative);
  int oldBurden=0,newBurden=0;for(int i=0;i<4;i++){oldBurden+=b[i]+wb[i];newBurden+=a[i]+wa[i];}int rem=oldBurden-newBurden;float unit=p.length/1920000f;
  if(oldBurden<Math.max(3,Math.round(300*unit))||rem<.12f*oldBurden||a[0]>b[0]*.95f||a[2]>b[2])return baseline;
  for(int i=1;i<4;i++)if(a[i]-b[i]>Math.max(3,100*unit)+.03f*rem)return baseline;
  for(int i=0;i<4;i++)if(wa[i]-wb[i]>Math.max(3,100*unit)+.03f*rem)return baseline;
  ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
  double[]old=ProofScore.autoMetrics(pp,baseline,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display),now=ProofScore.autoMetrics(pp,alternative,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
  if(now[0]-old[0]<.2||100*(now[1]-old[1])<.1)return baseline;
  double[][]before=material(p,baseline,w,h),after=material(p,alternative,w,h);
  for(int j=0;j<8;j++){
   if(after[0][j]>before[0][j]+Math.max(.6,.025*before[0][j]))return baseline;
   if(after[1][j]>before[1][j]+Math.max(2,.08*before[1][j]))return baseline;
   // Permit bounded chroma-amplitude tradeoff only if both hue and RGB improve.
   boolean hueBetter=before[1][j]>0&&after[1][j]<=before[1][j]*.90;
   double allowance=before[0][j]>0&&after[0][j]<=before[0][j]*.90&&hueBetter?.15:
       before[0][j]>0&&after[0][j]<=before[0][j]&&hueBetter?.12:.05;
   if(after[2][j]>before[2][j]+Math.max(1.5,allowance*before[2][j]))return baseline;
  }
  // Ink count can change slightly where actual gold appearance is stable;
  // never accept a substantial material or hue regression for that count.
  float goldAllowance=before[0][3]>0&&after[0][3]<=before[0][3]*1.025&&after[1][3]<=before[1][3]+2?.10f:.04f;
  if(Math.abs(a[4]-b[4])>Math.max(10,240*unit)+goldAllowance*b[4]&&(before[0][3]<=0||after[0][3]>before[0][3]*.985))return baseline;
  int g0=IdealLuminousGlass.glints(p,baseline,w,h),g1=IdealLuminousGlass.glints(p,alternative,w,h);if(g0-g1>Math.max(10,100*unit)+.015f*g0)return baseline;
  return alternative;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,Panel ideal){
  int w=FrameTools.width(pixels),h=pixels.length/w;int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  if(IdealYellowGrid.data()==null||IdealYellowFeedback.artifacts(source,baseline,w,h)[0]<Math.max(3,Math.round(300*pixels.length/1920000f)))return baseline;
  int[]trial=source.clone();byte[]alternative=raster(trial,ideal);
  if(choose(source,baseline,alternative)!=alternative)return baseline;
  System.arraycopy(trial,0,pixels,0,pixels.length);return alternative;
 }
}
