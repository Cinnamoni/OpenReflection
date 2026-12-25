// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import static org.openreflection.handoff.IdealLight.*;
/** Bright, highly chromatic source landscapes with competing blue, green
 * and gold material. Preserve actual local colour families, not a scene ID. */
final class IdealVividLandscape{
 private IdealVividLandscape(){}
 static boolean accepts(int[]p,int w,int h){
 int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,blue=0,green=0,gold=0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
 int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
 if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
 if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(b-r>20&&b-g>12&&l>35)blue++;
 if(g-r>8&&g-b>12&&l>40)green++;if(r-g>7&&g-b>17&&l>100)gold++;
 }}
 return n>0&&100L*dark<15L*n&&100L*bright>=20L*n&&100L*muted<45L*n
 &&100L*cyan>=18L*n&&100L*blue>=12L*n&&100L*green>=8L*n&&100L*gold>=5L*n;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static byte[] raster(int[]p,Panel ideal){
 final float greenS=.45f,grassLift=0,grassLight=.4f,cyanS=.65f,cyanGreen=.45f,lift=-12,compactS=.65f,jitterS=.15f,pen=35000,whitePen=65000,blueBias=.1f,warmPen=30000;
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
 if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)return 0;
 if(g-r>8&&g-b>12&&l>40)return 1;
 if(b-r>20&&b-g>12&&l>35)return 2;
 if(IdealWarmDusk.gold(c))return 3;
 if(l>185&&Cartoon.spread(r,g,b)<25)return 4;
 return 5;}
 static double[] material(int[]p,byte[]raw,int w,int h){long[]cnt=new long[6];double[]sum=new double[6];int step=Math.max(2,Math.round(w*6/1200f));int[]m=new int[6];
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){Arrays.fill(m,0);int n=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
 for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){int i=yy*w+xx,c=p[i],d=Studio.PAPER[Vision.ink(raw,i)];n++;m[family(c)]++;sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;}
 double a=(sr-dr)/(double)n,b=(sg-dg)/(double)n,c=(sb-db)/(double)n,e=a*a+b*b+c*c;
 for(int j=0;j<6;j++)if(m[j]*2>=n){sum[j]+=m[j]*e;cnt[j]+=m[j];}
 }}for(int j=0;j<6;j++)sum[j]=cnt[j]==0?0:Math.sqrt(sum[j]/cnt[j]);return sum;}

 /** Use the paper proof, and reject a gain purchased by deteriorating
  * a distinct pigment family or by replacing yellow with white. */
 static byte[] choose(int[]p,byte[]baseline,byte[]alternative){
 int w=FrameTools.width(p),h=p.length/w;int[]b=IdealYellowFeedback.artifacts(p,baseline,w,h),a=IdealYellowFeedback.artifacts(p,alternative,w,h);int rem=b[0]-a[0];float unit=p.length/1920000f;
 if(b[0]<Math.max(30,Math.round(p.length*(3000f/1920000f)))||rem<.15f*b[0])return baseline;
 if(a[2]-b[2]>Math.max(2,64*unit)+.02f*rem||a[3]-b[3]>Math.max(2,200*unit)+.06f*rem||a[1]-b[1]>Math.max(2,100*unit)+.02f*rem)return baseline;
 ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
 double[]old=ProofScore.autoMetrics(pp,baseline,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display),now=ProofScore.autoMetrics(pp,alternative,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
 if(now[0]-old[0]<.2||100*(now[1]-old[1])<.1)return baseline;
 double[]before=material(p,baseline,w,h),after=material(p,alternative,w,h);
 for(int i=0;i<before.length;i++)if(after[i]>before[i]+Math.max(.5,.02*before[i]))return baseline;
 if(Math.abs(a[4]-b[4])>Math.max(10,240*unit)+.025f*b[4]&&(before[3]<=0||after[3]>before[3]*.985))return baseline;
 return alternative;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,IdealYellowFeedback.Pass guarded){
 int w=FrameTools.width(pixels),h=pixels.length/w;int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
 if(IdealYellowGrid.data()==null||IdealYellowFeedback.artifacts(source,baseline,w,h)[0]<Math.max(30,Math.round(pixels.length*(3000f/1920000f))))return baseline;
 int[]trial=source.clone();byte[]alternative=guarded.render(trial);
 if(choose(source,baseline,alternative)!=alternative)return baseline;
 System.arraycopy(trial,0,pixels,0,pixels.length);return alternative;
 }
}
