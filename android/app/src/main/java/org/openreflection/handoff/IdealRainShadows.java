// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import static org.openreflection.handoff.IdealLight.*;
/** Source-aware, muted blue low-light illustrations. The previous
 * render is retained unless local material and actual prepared proof improve. */
final class IdealRainShadows{
 private IdealRainShadows(){}
 static boolean accepts(int[]p,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,blue=0,cyan=0,gold=0,red=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;
  }}
  return n>0&&100L*dark>=37L*n&&100L*dark<=82L*n&&100L*bright<=24L*n&&100L*muted>=75L*n&&100L*cyan>=8L*n&&100L*blue>=3L*n&&100L*gold<9L*n&&100L*red<8L*n;
 }

 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static byte[] raster(int[]p,Panel ideal){
 final float liftS=15,blueRay=.4f,rayLift=18,neutralS=.35f,skinS=.25f,yellowP=69000,greenP=18000,redP=23000,whiteP=85000,compactS=.5f,jitterS=.06f,retain=.22f,mix=.15f,slope=8;
 int w=FrameTools.width(p),h=p.length/w,rad=Math.max(2,Math.round(w*8/1200f));byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
 final int cacheSize=16384,stride=7;
 int[]cacheKeys=new int[cacheSize],cacheTargets=new int[cacheSize];boolean[]cacheValid=new boolean[cacheSize];float[]cacheMasks=new float[cacheSize*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t;float dim,lift,cool,skin,shadowSkin,wd,brown;
 int hash=c*0x9e3779b9;hash^=hash>>>16;int slot=hash&(cacheSize-1),off=slot*stride;
 if(cacheValid[slot]&&cacheKeys[slot]==c){t=cacheTargets[slot];dim=cacheMasks[off];lift=cacheMasks[off+1];cool=cacheMasks[off+2];skin=cacheMasks[off+3];shadowSkin=cacheMasks[off+4];wd=cacheMasks[off+5];brown=cacheMasks[off+6];}
 else{
 t=ideal.mapped(target(c));dim=ramp((95-yy)/50f);lift=(liftS+4*ramp((b-r-5)/15f)*ramp((b-g-2)/10f)*ramp((75-yy)/30f))*ramp((yy-8)/22f)*ramp((100-yy)/35f);
 cool=Math.max(ramp((20-Cartoon.spread(r,g,b))/18f),ramp((b-r+4)/14f)*ramp((g-r+7)/15f))*ramp((140-yy)/45f);
 float deep=blueRay*ramp((b-r-4)/15f)*ramp((b-g-1)/14f)*ramp((120-yy)/45f)*ramp((yy-8)/18f);
 if(deep>0)t=duskBlueTarget(t,c,pal,deep,rayLift);
 brown=ramp((r-b+3)/13f)*ramp((g-b+2)/9f)*ramp((110-yy)/40f);
 if(mix>0)t=IdealPaperMix.target(t,c,pal,cool*(1-brown),mix);
 lift+=slope*ramp((yy-20)/45f)*ramp((135-yy)/45f);
 float neutral=IdealNeutralPigment.mask(c)*neutralS;if(neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutral);
 skin=IdealWarmToneInk.mask(c);shadowSkin=skinS*ramp((r-g-2)/12f)*ramp((b-g+8)/14f)*ramp((r-b+12)/20f)*ramp((25-Cartoon.spread(r,g,b))/20f)*ramp((yy-25)/35f)*ramp((135-yy)/40f);
 if(skin>0)t=IdealWarmToneInk.target(t,c,pal,skin*.3f);
 if(shadowSkin>0){int z=0;float red=Math.max(0,Math.min(.8f,.45f+(r-b)/30f)),bpart=1-red,ly=86+2*red,yl=yy+rayLift*shadowSkin;
 float bk=Math.max(0,Math.min(1,(ly-yl)/(ly-48))),wh=Math.max(0,Math.min(1,(yl-ly)/(224-ly)));for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,target=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(red*pal[3][k]+bpart*pal[4][k]);z=z<<8|Render.clip(Math.round(u+(target-u)*shadowSkin));}t=z|0xff000000;}
 wd=ramp((r-b-8)/18f)*ramp((g-b-2)/16f)*ramp((125-yy)/40f);
 cacheKeys[slot]=c;cacheTargets[slot]=t;cacheValid[slot]=true;cacheMasks[off]=dim;cacheMasks[off+1]=lift;cacheMasks[off+2]=cool;cacheMasks[off+3]=skin;cacheMasks[off+4]=shadowSkin;cacheMasks[off+5]=wd;cacheMasks[off+6]=brown;}
 int g1=x>0&&x<w-1?Cartoon.distance(p[i-1],p[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(p[i-w],p[i+w]):0,lg=255;float glint=0;
 if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad){lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));float around=(Quality.luma(p[i-rad])+Quality.luma(p[i+rad])+Quality.luma(p[i-rad*w])+Quality.luma(p[i+rad*w]))*.25f;glint=ramp((yy-around-8)/30f)*ramp((yy-120)/45f);}
 float flat=ramp((60-Math.max(g1,g2))/50f),local=ramp((35-lg)/31f),jit=jitterS*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*ramp((yy-12)/25f)*ramp((246-yy)/35f);
 for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]+(k==0?lift:0)));float axis=yy<110?pal[4][k]-pal[0][k]:pal[1][k]-pal[4][k];rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*axis));key=(key<<6)|((int)rgb[k]>>2);}
 int ink=ideal.choose(key);
 if((cool>0&&(ink==2||ink==3||ink==5))||(ink==1&&yy<128)||((wd>0||skin>0||shadowSkin>0)&&(ink==4||ink==5))){
  float best=Float.MAX_VALUE;int pick=ink;for(int k=0;k<6;k++){if(k==1&&yy<64)continue;float cost=IdealCoolShadowInk.distance(rgb,pal[k])+cool*(k==2?yellowP:k==3?redP:k==5?greenP:0)+(k==1?whiteP*ramp((126-yy)/38f)*(1-.7f*glint):0)+(wd+brown*.5f)*(k==4?20000:k==5?12000:0)+skin*(k==4?20000:k==5?14000:0)+shadowSkin*(k==5?20000:k==2?18000:0);if(cost<best){best=cost;pick=k;}}ink=pick;
 }
 raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));float f=compactS*flat,first=1-retain*dim;
 for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-f);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1-.05f*dim);}
 if(f>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*f;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1-.05f*dim);}
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 return raw;}

 /** Retain the proven parent in low-luminance nearly neutral warm material.
  * Smooth source-derived transition avoids cutting fine edges. */
 static byte[] mix(int[]p,byte[]base,byte[]trial){
 int w=FrameTools.width(p),h=p.length/w;byte[]out=new byte[base.length];for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
 float m=ramp((18-Cartoon.spread(r,g,b))/8f)*ramp((g-b+5)/8f)*ramp((70-l)/14f);
 // Warm dark materials are outside the navy-shadow transport.
 m=Math.max(m,ramp((r-b-4)/12f)*ramp((g-b+2)/11f)*ramp((125-l)/25f));
 int k=(m>=1||m>(IdealMintGrain.blueNoiseThreshold(x,y)+1)*.5f)?Vision.ink(base,i):Vision.ink(trial,i);
 out[i/2]|=(byte)(Photo.codes[k]<<((i&1)==0?4:0));}}
 return out;}
 static int family(int c){int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
 if(l<70&&span<19&&g>=b-5)return 0;
 if(l<95&&b-r>8)return 1;
 if(l>25&&l<135&&r-g>2&&b-g>-8&&r>=b-12&&span<30)return 2;
 if(l>=70&&l<180&&b-r>5)return 3;
 if(l>150&&span<25)return 4;
 if(l<120&&r-b>6&&g>=b-1)return 5;return 6;}
 static double[] material(int[]p,byte[]raw,int w,int h){long[]cnt=new long[7];double[]sum=new double[7];int step=Math.max(2,Math.round(w*6/1200f));int[]m=new int[7];
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){Arrays.fill(m,0);int n=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
 for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){int i=yy*w+xx,c=p[i],d=Studio.PAPER[Vision.ink(raw,i)];n++;m[family(c)]++;sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;}
 double a=(sr-dr)/(double)n,b=(sg-dg)/(double)n,c=(sb-db)/(double)n,e=a*a+b*b+c*c;
 for(int j=0;j<7;j++)if(m[j]*2>=n){sum[j]+=m[j]*e;cnt[j]+=m[j];}
 }}for(int j=0;j<7;j++)sum[j]=cnt[j]==0?0:Math.sqrt(sum[j]/cnt[j]);return sum;}


 static int redSpots(int[]p,byte[]raw){int n=0,w=FrameTools.width(p);for(int y=0;y<p.length/w;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255;if(Quality.luma(c)<108&&b>=r-3&&g>=r-5&&Vision.ink(raw,i)==3)n++;}}return n;}
 static byte[] choose(int[]p,byte[]baseline,byte[]alternative){
 int w=FrameTools.width(p),h=p.length/w;int[]b=IdealYellowFeedback.artifacts(p,baseline,w,h),a=IdealYellowFeedback.artifacts(p,alternative,w,h),wb=IdealWarmDusk.warmSpots(p,baseline),wa=IdealWarmDusk.warmSpots(p,alternative);
 int oldBurden=0,newBurden=0;for(int i=0;i<4;i++){oldBurden+=b[i]+wb[i];newBurden+=a[i]+wa[i];}int red0=redSpots(p,baseline),red1=redSpots(p,alternative);oldBurden+=red0;newBurden+=red1;
 int rem=oldBurden-newBurden;float unit=p.length/1920000f;
 if(oldBurden<Math.max(3,Math.round(300*unit))||rem<.15f*oldBurden||a[0]>b[0]*.95f||a[2]>b[2]||red1-red0>Math.max(3,100*unit)+.025f*rem)return baseline;
 for(int i=1;i<4;i++)if(a[i]-b[i]>Math.max(3,100*unit)+.025f*rem)return baseline;
 for(int i=0;i<4;i++)if(wa[i]-wb[i]>Math.max(3,100*unit)+.025f*rem)return baseline;
 ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
 double[]old=ProofScore.autoMetrics(pp,baseline,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display),now=ProofScore.autoMetrics(pp,alternative,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
 if(now[0]-old[0]<.18||100*(now[1]-old[1])<.1)return baseline;
 double[]before=material(p,baseline,w,h),after=material(p,alternative,w,h);
 for(int i=0;i<before.length;i++)if(after[i]>before[i]+Math.max(.6,.025*before[i]))return baseline;
 if(Math.abs(a[4]-b[4])>Math.max(10,240*unit)+.07f*b[4])return baseline;
 int g0=IdealLuminousGlass.glints(p,baseline,w,h),g1=IdealLuminousGlass.glints(p,alternative,w,h);if(g0-g1>Math.max(10,100*unit)+.015f*g0)return baseline;
 return alternative;}
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,Panel ideal){
 int w=FrameTools.width(pixels),h=pixels.length/w;int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
 if(IdealYellowGrid.data()==null)return baseline;int[]b=IdealYellowFeedback.artifacts(source,baseline,w,h);if(b[0]<Math.max(3,Math.round(300*pixels.length/1920000f)))return baseline;
 byte[]alternative=mix(source,baseline,raster(source,ideal));
 if(choose(source,baseline,alternative)!=alternative)return baseline;
 for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(alternative,i)];return alternative;}
}
