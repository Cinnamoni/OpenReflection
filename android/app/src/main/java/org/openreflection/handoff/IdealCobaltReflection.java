// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Source-local cobalt/cyan daylight pigment coverage. Preserve warm
 * and green source material, and reject blue gradient flattening. */
final class IdealCobaltReflection{
 private IdealCobaltReflection(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.blue>=55*n&&100L*s.cyan>=10*n&&100L*s.cyan<=50*n&&100L*s.dark>=8*n&&100L*s.dark<=40*n
    &&100L*s.bright>=8*n&&100L*s.bright<=45*n&&100L*s.muted<=25*n&&100L*s.skin<=5*n&&100L*s.gold<=10*n
    &&100L*s.green<=20*n&&100L*s.red<=8*n;
 }
 private static float r(float v){return IdealCyanMaterial.ramp(v);}
 static byte[] render(int[]p,byte[]base){
  byte[]a=IdealMixedInk.rasterSaturatedSunset(p.clone()),o=base.clone();int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c),k=Vision.ink(a,i);
   float blue=r((B-R-12)/25f)*r((B-G-10)/25f),cyan=r((G-R-10)/20f)*r((B-R-12)/25f);
   if(k==1&&l<76)continue;
   if((IdealMintGrain.blueNoiseThreshold(i%w,i/w)+1)*.5f<Math.max(blue,cyan))IdealMoonlitCoverage.put(o,i,k);
  }return o;
 }
 // Independent area-averaged source-blue test. Relative tone correlation,
 // hue and clipped pure-blue coverage must remain coherent at viewing distance.
 static double[] blueProof(int[]p,byte[]raw){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(2,Math.round(w*9/1200f));
  double n=0,sy=0,sz=0,sy2=0,sz2=0,syz=0,angle=0,flat=0;
  for(int y=0;y+step<=h;y+=step){FrameTools.checkpoint(y);
   for(int x=0;x+step<=w;x+=step){int R=0,G=0,B=0,aR=0,aG=0,aB=0,nb=0,A=step*step;
    for(int yy=y;yy<y+step;yy++)for(int xx=x;xx<x+step;xx++){int i=yy*w+xx,c=p[i],k=Vision.ink(raw,i),d=Studio.PAPER[k];R+=c>>16&255;G+=c>>8&255;B+=c&255;aR+=d>>16&255;aG+=d>>8&255;aB+=d&255;if(k==4)nb++;}
    double l=(.2126*R+.7152*G+.0722*B)/A,z=(.2126*aR+.7152*aG+.0722*aB)/A;
    if(B-R<=20*A||B-G<=12*A||l<40||l>160)continue;
    double u=R-G,v=B-G,au=aR-aG,av=aB-aG;double d=Math.abs(Math.atan2(v,u)-Math.atan2(av,au));if(d>Math.PI)d=2*Math.PI-d;if(Math.hypot(au,av)<A)d=Math.PI/2;
    n++;sy+=l;sz+=z;sy2+=l*l;sz2+=z*z;syz+=l*z;angle+=d;if(nb==A)flat++;
   }}
  if(n<20)return new double[]{n,0,0,0};
  double cov=syz-sy*sz/n,den=Math.sqrt(Math.max(0,(sy2-sy*sy/n)*(sz2-sz*sz/n)));
  return new double[]{n,angle/n*180/Math.PI,den>1e-8?cov/den:0,flat/n};
 }
 static boolean gradientSafe(int[]p,byte[]base,byte[]a){
  double[]b=blueProof(p,base),c=blueProof(p,a);
  return b[0]>=20&&c[0]==b[0]&&c[1]<=b[1]+.5&&c[2]>=b[2]-.025&&c[3]<=b[3]+.04;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base);
  if(Arrays.equals(a,base)||IdealMixedInkProof.rejection(source,base,a,false)!=null||IdealNightFloor.rejection(source,base,a)!=null||IdealPastelHueProof.rejection(source,base,a)!=null||!gradientSafe(source,base,a))return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
