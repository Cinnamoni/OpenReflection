// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Warm washed highlights on pale watercolor-like illustrations. Keep the
 * original Ideal LUT; adjust warm mapped hue and jointly cost opposing inks
 * at selection time, preserving source-supported dark pencil marks. */
final class IdealWatercolorGoldInk {
 private IdealWatercolorGoldInk(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=60*n&&100L*s.gold>=7*n&&100L*s.gold<=40*n&&100L*s.neutral>=20*n&&100L*s.muted>=40*n&&100L*s.skin<=18*n&&100L*s.dark<=8*n&&100L*s.red>=8*n&&100L*s.blue<=5*n&&100L*s.green<=10*n;
 }

 private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static int mix(int a,int b,float f){int z=0;for(int k=0;k<3;k++){int sh=16-8*k;float u=a>>sh&255,v=b>>sh&255;z=z<<8|Render.clip(Math.round(u+(v-u)*f));}return z|0xff000000;}
 /** Source-tapered neutral ink costs and local luminance-axis blue-noise.
  * Diffuse the original coordinates, not the perturbed selection target. */
 static byte[] render(int[]p,Panel ideal){
 final float warmBlue=12000,lightLift=4,jitter=.03f,warmGreen=8000,roseBias=10,greenBias=0,goldBias=12,brightBlack=10000,brightGreen=12000;
 final float baseMix=.3f,neutralS=.45f,yellowPen=30000,coolPenalty=100000,compact=.95f,floor=.7f,longLimit=24,grass=.4f,greenRatio=1.5f,redRatio=.45f;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);
 int[]fs=Render.kernels[0];int rad=Math.max(2,Math.round(w*8/1200f));
 // Exact render-local cache of source-only targets, costs, and masks.
 // Error transport, source gradients, and threshold selection stay per pixel.
 final int cacheSize=16384,stride=7;int[]keys=new int[cacheSize],targets=new int[cacheSize];boolean[]valid=new boolean[cacheSize];float[]masks=new float[cacheSize*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,span=Cartoon.spread(r,g,b),key=0;
  int hash=c*0x9e3779b9;hash^=hash>>>16;int slot=hash&(cacheSize-1),a=slot*stride,t;
  float neu,cool,warm,mixFloor,jitLo,jitHi,whiteCost;
  if(valid[slot]&&keys[slot]==c){t=targets[slot];neu=masks[a];cool=masks[a+1];warm=masks[a+2];mixFloor=masks[a+3];jitLo=masks[a+4];jitHi=masks[a+5];whiteCost=masks[a+6];}
  else{
  int t0=ideal.mapped(IdealLight.target(c));t=IdealWarmWood.target(IdealGold.target(t0,c,2,pal[2][1],pal[2][2]),c,pal[2][1],pal[2][2],pal[4][1],pal[4][2]);
  t=mix(t,t0,baseMix);neu=IdealNeutralPigment.mask(c)*neutralS;
  if(neu>0)t=IdealNeutralPigment.target(t,c,pal,neu);
  float gr=IdealLight.clearGreenMask(c)*grass;if(gr>0)t=IdealLight.clearGreenTarget(t,c,pal,gr,5,.1f);
  t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+lightLift*ramp((yy-100)/45f)*ramp((250-yy)/35f))),t>>8&255,t&255);
  float mild=IdealCyanMaterial.ramp((r-g-4)/12f)*IdealCyanMaterial.ramp((g-b+5)/12f)*IdealCyanMaterial.ramp((42-g+b)/15f)*IdealCyanMaterial.ramp((yy-95)/30f)*IdealCyanMaterial.ramp((240-yy)/18f);
  float gold=IdealCyanMaterial.ramp((r-g-23)/24f)*IdealCyanMaterial.ramp((g-b-12)/25f)*IdealCyanMaterial.ramp((yy-105)/30f);
  t=Ultra.rgb(t>>16&255,Render.clip(Math.round((t>>8&255)-greenBias*mild+goldBias*gold)),Render.clip(Math.round((t&255)+roseBias*mild-goldBias*gold*.55f)));
  cool=ramp((Math.min(g,b)-r+7)/15f)*ramp((155-yy)/45f);warm=ramp((r-b-3)/22f)*ramp((g-b-1)/17f);
  mixFloor=Math.max(floor,compact*IdealNeutralWash.mask(c));jitLo=ramp((yy-30)/40f);jitHi=ramp((250-yy)/30f);whiteCost=180000*ramp((112-yy)/30f);
  keys[slot]=c;targets[slot]=t;valid[slot]=true;masks[a]=neu;masks[a+1]=cool;masks[a+2]=warm;masks[a+3]=mixFloor;masks[a+4]=jitLo;masks[a+5]=jitHi;masks[a+6]=whiteCost;
  }
  int g1=0,g2=0,lg=255;if(x>0&&x<w-1)g1=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(p[i-w],p[i+w]);if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
  float local=.12f+.88f*ramp((longLimit-lg)/Math.max(1,longLimit-4)),flat=ramp((35-Math.max(g1,g2))/30f),jit=jitter*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*jitLo*jitHi;
  for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*(pal[1][k]-pal[0][k])));key=key<<6|((int)rgb[k]>>2);}
  int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,pal,16);
  float warmG=warm*ramp((r-g+3)/12f)*ramp((140-yy)/35f);
  float highWarm=ramp((r-g-2)/12f)*ramp((g-b-2)/15f)*ramp((yy-150)/30f);
  float blackCost=brightBlack*ramp((yy-175)/35f);
  if((ink==0&&blackCost>0)||(ink==5&&(warmG>0||highWarm>0))||((ink==2||ink==3||ink==5)&&(neu>0||cool>0))||(ink==4&&warmBlue>0&&warm>0)||(ink==1&&yy<112)){float best=Float.MAX_VALUE;int chosen=ink;
   for(int k=0;k<6;k++){if(k==1&&yy<=68)continue;float cost=IdealWarmToneInk.distance(rgb,pal[k])+neu*(k==2?yellowPen:k==3?yellowPen*redRatio:k==5?yellowPen*greenRatio:0)+cool*(k==2?coolPenalty:k==3?coolPenalty*.5f:k==5?coolPenalty*.15f:0)+(k==4?warmBlue*warm:0)+(k==5?warmGreen*warmG+brightGreen*highWarm:0)+(k==1?whiteCost:0)+(k==0?blackCost:0);if(cost<best){best=cost;chosen=k;}}
   ink=chosen;}
  raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
  float f=Math.min(1,mixFloor*flat);
  for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*scale;}
  if(f>0)for(int j=0;j<COMPACT.length;j+=3){int dx=dir*COMPACT[j],dy=COMPACT[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=COMPACT[j+2]/4f*f;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*scale;}
 }float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }

 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source.clone(),Skipper.ideal());
  if(IdealMixedInkProof.rejection(source,base,a,false)!=null||IdealNightFloor.rejection(source,base,a)!=null||IdealPastelHueProof.rejection(source,base,a)!=null||IdealGoldWashCoverage.rejection(source,base,a)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
