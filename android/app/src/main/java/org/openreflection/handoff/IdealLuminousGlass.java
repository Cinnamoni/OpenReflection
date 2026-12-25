// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import static org.openreflection.handoff.IdealLight.*;
/** High-key blue/cyan artwork, with independent source-local rose and
 * luminous aqua rays. Select only a demonstrably improved paper proof. */
final class IdealLuminousGlass{
 private IdealLuminousGlass(){}
 static boolean accepts(int[]p,int w,int h){
 int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,blue=0,green=0,gold=0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
 int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
 if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
 if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(b-r>20&&b-g>12&&l>35)blue++;
 if(g-r>8&&g-b>12&&l>40)green++;if(r-g>7&&g-b>17&&l>100)gold++;
 }}
 return n>0&&100L*dark<10L*n&&100L*bright>=20L*n&&100L*muted<55L*n
 &&100L*blue>=55L*n&&100L*cyan>=25L*n&&100L*green<5L*n&&100L*gold<5L*n;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static int roseRay(int t,int c,int[][]pal,float m,float redGain,float blueGain){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  // Relative pigment chroma, bounded by the paper white/blue/red hull.
  float red=Math.max(0,Math.min(.65f,(r-g+.35f*(b-g))/145f*redGain));
  float blue=Math.max(0,Math.min(.35f,(b-g)/180f*blueGain));
  float rest=1-red-blue,bk=Math.max(0,Math.min(rest,(224-136*red-138*blue-y)/176f)),wh=rest-bk;
  int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,v=wh*pal[1][k]+bk*pal[0][k]+red*pal[3][k]+blue*pal[4][k];z=z<<8|Render.clip(Math.round(u+(v-u)*m));}return z|0xff000000;
 }
 static byte[] raster(int[]p,Panel ideal){
 final float aquaS=.7f,greenMax=.4f,lift=-12,roseS=.85f,redGain=1.5f,blueGain=.75f,roseLuma=60,compactS=1,jitterS=.035f,whiteP=85000,glintS=12,warmPen=30000;
 final int whiteLimit=108;
  int w=FrameTools.width(p),h=p.length/w,rad=Math.max(2,Math.round(w*8/1200f)),beamRad=Math.max(2,Math.round(w*12/1200f));
  byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);
  int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
  final int size=16384,stride=16;int[]keys=new int[size],targets=new int[size];boolean[]valid=new boolean[size];float[]values=new float[size*stride];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t;
  int hash=c*0x9e3779b9;hash^=hash>>>16;int at=hash&(size-1),off=at*stride;
  float m,warm,skin,rose,neutral,dm,vm,cm,aq,rg,cool,wd,jitA,jitB,baseFactor,pigmentValue;
  // The tonal rays and masks depend only on source RGB. Spatial glints,
  // local noise and error transport must never be memoised.
  if(valid[at]&&keys[at]==c){t=targets[at];m=values[off];warm=values[off+1];skin=values[off+2];rose=values[off+3];neutral=values[off+4];dm=values[off+5];vm=values[off+6];cm=values[off+7];aq=values[off+8];rg=values[off+9];cool=values[off+10];wd=values[off+11];jitA=values[off+12];jitB=values[off+13];baseFactor=values[off+14];pigmentValue=values[off+15];}
  else{
  t=ideal.mapped(target(c));m=coolLanternMask(c);warm=lanternWarmMask(c);
  if(m>0)t=IdealCoolKnit.paleBlueRay(t,c,pal,m,2);if(warm>0)t=lanternWarmTarget(t,c,pal,warm);
  float glint=warmGlintMask(c);if(glint>0)t=warmGlintTarget(t,c,pal,glint);warm=Math.max(glint,warm);
  skin=.8f*IdealWarmToneInk.mask(c);rose=.15f*rainRoseMask(c);neutral=.5f*IdealNeutralPigment.mask(c);dm=IdealCoolKnit.darkMask(c);
  if(skin>0)t=IdealWarmToneInk.target(t,c,pal,skin);if(rose>0)t=rainRoseTarget(t,c,pal,rose);float blush=IdealBrightMixed.rubyBlushMask(c)*.6f;if(blush>0)t=IdealBrightMixed.rubyTarget(t,c,pal,0,blush);if(neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutral);
  vm=.7f*IdealHighKeyVivid.violet(c);cm=.6f*IdealHighKeyVivid.cyan(c);if(vm>0)t=IdealCoolKnit.paleBlueRay(t,c,pal,vm,2);if(cm>0)t=rainBlueTarget(t,c,pal,cm,.1f,0);
  aq=aquaS*ramp((g-r-6)/24f)*ramp((b-r-10)/24f)*ramp((b-g+28)/30f)*ramp((yy-60)/40f)*ramp((252-yy)/28f);
  if(aq>0)t=clearCyanTarget(t,c,pal,aq,greenMax,lift);
  rg=roseS*ramp((r-g-18)/14f)*ramp((b-g-10)/14f)*ramp((r-b+20)/20f)*ramp((yy-100)/35f)*ramp((254-yy)/22f);if(rg>0){int oldL=t>>16&255,z=roseRay(t,c,pal,rg,redGain,blueGain);t=Ultra.rgb(Render.clip(Math.round(oldL+roseLuma*rg*Math.max(-1,Math.min(1,(yy-206)/35f)))),z>>8&255,z&255);}
  cool=ramp((b-r-7)/24f)*ramp((b-g-8)/20f)*ramp((g-r+8)/22f);
  wd=ramp((r-b-8)/18f)*ramp((g-b-2)/16f)*ramp((125-yy)/40f);jitA=ramp((yy-16)/25f);jitB=ramp((247-yy)/28f);
  baseFactor=Math.max(compactS,Math.max(Math.max(Math.max(m,warm),Math.max(rose,dm*.5f)),Math.max(vm,cm)));pigmentValue=rg>aq&&rg>m?3:4;
  keys[at]=c;targets[at]=t;valid[at]=true;values[off]=m;values[off+1]=warm;values[off+2]=skin;values[off+3]=rose;values[off+4]=neutral;values[off+5]=dm;values[off+6]=vm;values[off+7]=cm;values[off+8]=aq;values[off+9]=rg;values[off+10]=cool;values[off+11]=wd;values[off+12]=jitA;values[off+13]=jitB;values[off+14]=baseFactor;values[off+15]=pigmentValue;
  }
  float beam=clearHighlightMask(p,w,h,x,y,beamRad,c,yy);if(beam>0&&glintS>0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+glintS*beam)),t>>8&255,t&255);
  int g1=x>0&&x<w-1?Cartoon.distance(p[i-1],p[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(p[i-w],p[i+w]):0,lg=255;
  if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
  float gap=Math.max(g1,g2),flat=ramp((65-gap)/55f),local=ramp((40-lg)/35f),jit=jitterS*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*jitA*jitB;
  int pigment=(int)pigmentValue;
  for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));float axis=yy<110?pal[pigment][k]-pal[0][k]:pal[1][k]-pal[pigment][k];rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*axis));key=(key<<6)|((int)rgb[k]>>2);}
  int ink=IdealTone.protectWhite(protectLantern(ideal.choose(key),c,rgb,pal,m,warm),yy,rgb,pal,16);
  if(skin>0)ink=IdealWarmToneInk.choose(ink,c,rgb,pal,skin);if(neutral>0)ink=IdealNeutralPigment.choose(ink,c,rgb,pal,neutral);if(dm>0)ink=IdealTone.protectWhite(IdealCoolKnit.darkGuard(ink,c,rgb,pal,dm),yy,rgb,pal,16);if(vm>0||cm>0)ink=IdealTone.protectWhite(IdealHighKeyVivid.guard(ink,c,rgb,pal,vm,cm,.1f),yy,rgb,pal,16);
  if((cool>0&&(ink==2||ink==3||ink==5))||(ink==1&&yy<whiteLimit)||(rg>0&&(ink==2||ink==5))){
   float best=Float.MAX_VALUE;int pick=ink;for(int k=0;k<6;k++){float cost=IdealCoolShadowInk.distance(rgb,pal[k])+45000f*cool*(k==2?1:k==3?.8f:k==5?.65f:0)+rg*(k==2?40000:k==5?35000:0)+(k==1?whiteP*ramp((whiteLimit-yy)/36f)*(1-.7f*beam):0);if(cost<best){best=cost;pick=k;}}ink=IdealTone.protectWhite(pick,yy,rgb,pal,16);
  }
  if(wd>0&&(ink==4||ink==5&&r>g+8)){
   float best=Float.MAX_VALUE;int pick=ink;for(int k=0;k<6;k++){float cost=IdealCoolShadowInk.distance(rgb,pal[k])+wd*(k==4?warmPen:k==5?.5f*warmPen*ramp((r-g-4)/15f):0)+(k==1?whiteP*ramp((whiteLimit-yy)/36f):0);if(cost<best){best=cost;pick=k;}}ink=IdealTone.protectWhite(pick,yy,rgb,pal,16);}
  raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
  float f=Math.min(1,baseFactor*ramp((110-gap)/105f));
  for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-f);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?1:1-.08f*dm);}
  if(f>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*f;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?1:1-.08f*dm);}
  }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
  for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }
 static int family(int c){int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
 if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<245)return 0;
 if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)return 1;
 if(b-r>20&&b-g>12&&l>35)return 2;
 if(l>185&&Cartoon.spread(r,g,b)<25)return 3;
 return 4;}
 static double[] material(int[]p,byte[]raw,int w,int h){long[]cnt=new long[5];double[]sum=new double[5];int step=Math.max(2,Math.round(w*6/1200f));int[]m=new int[5];
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){Arrays.fill(m,0);int n=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
 for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){int i=yy*w+xx,c=p[i],d=Studio.PAPER[Vision.ink(raw,i)];n++;m[family(c)]++;sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;}
 double a=(sr-dr)/(double)n,b=(sg-dg)/(double)n,c=(sb-db)/(double)n,e=a*a+b*b+c*c;
 for(int j=0;j<5;j++)if(m[j]*2>=n){sum[j]+=m[j]*e;cnt[j]+=m[j];}
 }}for(int j=0;j<5;j++)sum[j]=cnt[j]==0?0:Math.sqrt(sum[j]/cnt[j]);return sum;}

 /** A luminance improvement must not neutralize a substantial truly
  * teal source area. Compare opponent chroma after local optical averaging. */
 static double[] tealError(int[]p,byte[]raw,int w,int h){
 long count=0;double sum=0;int step=Math.max(2,Math.round(w*6/1200f));
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
 int n=0,m=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
 for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){
 int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,d=Studio.PAPER[Vision.ink(raw,i)];n++;if(g-r>22&&b-r>12&&g>=b-12&&Quality.luma(c)>45)m++;
 sr+=r;sg+=g;sb+=b;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;
 }
 if(m*2<n)continue;double a=(sg-sr-dg+dr)/(double)n,b=(sb-sg-db+dg)/(double)n;sum+=m*(a*a+b*b);count+=m;
 }}
 return new double[]{count,count==0?0:Math.sqrt(sum/count)};
 }
 static int glints(int[]p,byte[]raw,int w,int h){int n=0;for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){int i=y*w+x;if(Quality.luma(p[i])>238&&Vision.ink(raw,i)==1)n++;}}return n;}
 static byte[] choose(int[]p,byte[]baseline,byte[]alternative){
 int w=FrameTools.width(p),h=p.length/w;int[]b=IdealYellowFeedback.artifacts(p,baseline,w,h),a=IdealYellowFeedback.artifacts(p,alternative,w,h);int rem=b[0]-a[0];float unit=p.length/1920000f;
 if(b[0]<Math.max(3,Math.round(p.length*(300f/1920000f)))||rem<.15f*b[0])return baseline;
 if(a[2]-b[2]>Math.max(2,64*unit)+.02f*rem||a[3]-b[3]>Math.max(2,200*unit)+.06f*rem||a[1]-b[1]>Math.max(2,100*unit)+.02f*rem)return baseline;
 ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
 double[]old=ProofScore.autoMetrics(pp,baseline,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display),now=ProofScore.autoMetrics(pp,alternative,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
 if(now[0]-old[0]<.2||100*(now[1]-old[1])<.1)return baseline;
 double[]before=material(p,baseline,w,h),after=material(p,alternative,w,h);
 for(int i=0;i<before.length;i++)if(after[i]>before[i]+Math.max(.5,.02*before[i]))return baseline;
 if(Math.abs(a[4]-b[4])>Math.max(10,240*unit)+.025f*b[4]){double g0=IdealWarmDusk.goldError(p,baseline,w,h),g1=IdealWarmDusk.goldError(p,alternative,w,h);if(g0<=0||g1>g0*.985)return baseline;}
 double[]tealBefore=tealError(p,baseline,w,h),tealAfter=tealError(p,alternative,w,h);
 if(tealBefore[0]>=.02*p.length&&tealAfter[1]>tealBefore[1]+Math.max(.65,.02*tealBefore[1]))return baseline;
 int g0=glints(p,baseline,w,h),g1=glints(p,alternative,w,h);if(g0-g1>Math.max(10,100*unit)+.01f*g0)return baseline;
 int[]wb=IdealWarmDusk.warmSpots(p,baseline),wa=IdealWarmDusk.warmSpots(p,alternative);for(int i=0;i<4;i++)if(wa[i]-wb[i]>Math.max(3,150*unit)+.02f*rem)return baseline;
 return alternative;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,IdealYellowFeedback.Pass guarded){
 int w=FrameTools.width(pixels),h=pixels.length/w;int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
 if(IdealYellowGrid.data()==null||IdealYellowFeedback.artifacts(source,baseline,w,h)[0]<Math.max(3,Math.round(pixels.length*(300f/1920000f))))return baseline;
 int[]trial=source.clone();byte[]alternative=guarded.render(trial);
 if(choose(source,baseline,alternative)!=alternative)return baseline;
 System.arraycopy(trial,0,pixels,0,pixels.length);return alternative;
 }
}
