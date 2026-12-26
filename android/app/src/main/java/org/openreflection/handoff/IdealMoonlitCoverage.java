// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Muted cyan moonlight: source-constrained physical pigment coverage.
 * Keep real glints and distinct cool materials, accept only a proven
 * alternate raster; otherwise retain the complete existing result. */
final class IdealMoonlitCoverage{
 private IdealMoonlitCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.cyan>=40*n&&100L*s.muted>=30*n&&100L*s.neutral<=35*n&&100L*s.dark>=5*n&&100L*s.dark<=45*n
   &&100L*s.bright>=12*n&&100L*s.bright<=60*n&&100L*s.skin<=16*n&&100L*s.green<=15*n&&100L*s.blue>=8*n;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] render(int[]p,float greenScale,float redScale,float whiteBoost,float sat,float darkSat){
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],direct=new float[6],dark=new float[6];
 int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];float[]memo=new float[keys.length*6];int[]co={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,z=(x+1)*6,k=(c*0x9e3779b9>>>18),off=k*6;
 if(!valid[k]||keys[k]!=c){
  valid[k]=true;keys[k]=c;IdealMixedInk.weightsWarmDaylight(c,sat,memo,off,direct);
  if(l<111){float blend=1-ramp((l-96)/15f);IdealDaylightCoverage.darkWeights(c,darkSat,.35f,dark,0);for(int j=0;j<6;j++)memo[off+j]+=blend*(dark[j]-memo[off+j]);}
  float cool=ramp((b-r+4)/18f)*ramp((g-r+7)/22f),blue=ramp((b-g+8)/20f),neutral=ramp((22-Cartoon.spread(r,g,b))/18f);
  float m=memo[off+5]*cool*greenScale*(.35f+.65f*Math.max(blue,neutral));
  memo[off+5]-=m;
  float light=ramp((l-110)/70f);
  memo[off+4]+=m*(.8f-.4f*light);
  memo[off+1]+=m*light*.4f;memo[off]+=m*.2f;
  m=memo[off+3]*cool*redScale;memo[off+3]-=m;memo[off]+=m;
  m=memo[off+2]*cool;memo[off+2]-=m;memo[off+4]+=m*.65f;memo[off]+=m*.35f;
  m=memo[off]*whiteBoost*ramp((l-175)/55f);memo[off]-=m;memo[off+1]+=m;
 }
 float ex=0;for(int j=0;j<6;j++){float f=memo[off+j],res=row[z+j];if(f<=.00001f){ex+=res;res=0;}err[j]=f+res;}
 int anchor=memo[off+1]>memo[off]?1:0;err[anchor]+=ex;int pick=anchor;float best=-Float.MAX_VALUE;
 for(int j=0;j<6;j++){if(memo[off+j]<=.00001f&&j!=anchor)continue;float score=err[j]+.045f*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(score>best){best=score;pick=j;}}
 err[pick]-=1;
 for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float f=co[j+2]/4f;float[]d=dy==0?row:next;for(int k2=0;k2<6;k2++)d[z+dx*6+k2]+=err[k2]*f;}
 raw[i/2]|=(byte)(Photo.codes[pick]<<((i&1)==0?4:0));
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}
 return raw;
 }
 static void put(byte[]a,int i,int k){int sh=(i&1)==0?4:0;a[i/2]=(byte)((a[i/2]&~(15<<sh))|(Photo.codes[k]<<sh));}
 static byte[] guard(int[]p,byte[]base,byte[]a,float green,float red,int highlight){
  int w=FrameTools.width(p),h=p.length/w;byte[]o=a.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b),old=Vision.ink(base,i),now=Vision.ink(a,i);
   boolean dark=l<108&&b>=r-3&&g>=r-5,blue=l>=108&&b-r>10&&b-g>4,neutral=l>=108&&l<235&&span<=18;
   double q=(IdealMintGrain.blueNoiseThreshold(x+17,y+31)+1)*.5;
   if((dark||blue||neutral)&&now==5&&old!=5&&old!=2&&old!=1&&q<green)put(o,i,old==3?4:old);
   if((dark||blue||neutral)&&now==3&&old!=3&&old!=2&&old!=5&&old!=1&&q<red)put(o,i,old);
   if((dark||blue||neutral)&&now==2&&old!=2&&old!=5&&old!=1)put(o,i,old==3?4:old);
   if(now==1&&l<105&&old!=1)put(o,i,old==2||old==3||old==5?(b>g+4?4:0):old);
   if(highlight>0&&l>180&&now==0&&old!=0&&old!=2&&old!=3&&old!=5)put(o,i,old);
   if(highlight>1&&l>235&&span<15&&old==1)put(o,i,1);
  }}
  return o;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  byte[]candidate=guard(source,baseline,IdealDaylightCoverage.render(source),.25f,1,2);
  if(IdealMixedInkProof.rejection(source,baseline,candidate,false)!=null){
   candidate=render(source,.25f,1,.4f,.85f,.8f);
   if(IdealMixedInkProof.rejection(source,baseline,candidate,false)!=null)return baseline;
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
