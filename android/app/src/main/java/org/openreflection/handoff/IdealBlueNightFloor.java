// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Independent blue-black pigment floor for very dark cool scenes. The
 * continuous, source-luminance target makes deep illumination legible
 * without paper-white and unsupported yellow specks. Keep the previous
 * render outside the eligible shadow range and on any material rejection. */
final class IdealBlueNightFloor{
 private IdealBlueNightFloor(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=75*n&&100L*s.deep>=45*n&&100L*s.bright<=4*n&&100L*s.muted>=55*n&&100L*s.cool>=50*n&&100L*s.blue>=10*n&&100L*s.warmDark<=1*n&&100L*s.gold<=1*n&&100L*s.red<=1*n;
 }

 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] render(int[]p,byte[]base){
  final float gamma=.85f,lift=.6f,sat=.4f,blue=.4f,green=.8f,strength=1f;final int cut=120;
  int w=FrameTools.width(p),h=p.length/w;byte[]out=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],weights=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[16384];int[]co={1,0,2,-1,1,1,0,1,1};
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i),z=(x+1)*6,slot=c*0x9e3779b9>>>18,off=slot*6;
   float cool=ramp((b-r+4)/15f)*ramp((b-g+6)/18f),pure=ramp((b-r-4)/16f)*ramp((b-g-3)/14f),m=strength*ramp((cut-l)/22f)*(.4f+.6f*cool);
   if(m<.005f){Arrays.fill(row,z,z+6,0);continue;}
   if(!valid[slot]||keys[slot]!=c){keys[slot]=c;valid[slot]=true;
    float target=48+(cut-48)*(float)Math.pow(l/(float)cut,gamma);float t=l+lift*Math.max(0,target-l);float s=1+sat*cool;
    int adj=Ultra.rgb(Render.clip(Math.round(t+(r-l)*s)),Render.clip(Math.round(t+(g-l)*s)),Render.clip(Math.round(t+(b-l)*s)));
    IdealDaylightCoverage.darkWeights(adj,.8f,.5f,memo,off);
    float bBudget=Math.min(1,Math.max(0,(t-48)/(IdealMixedInk.Y[4]-48)));
    float k=blue*pure*ramp((100-l)/30f);
    for(int j=0;j<6;j++)memo[off+j]=(1-k)*memo[off+j]+k*(j==4?bBudget:j==0?1-bBudget:0);
    float rem=memo[off+5]*green*Math.max(pure,.5f*cool);memo[off+5]-=rem;float f=Math.min(1,(IdealMixedInk.Y[5]-48)/(IdealMixedInk.Y[4]-48));memo[off+4]+=rem*f;memo[off]+=rem*(1-f);
    if(l<64){memo[off]+=memo[off+1];memo[off+1]=0;}
   }
   float ex=0;for(int j=0;j<6;j++){float f=m*memo[off+j]+(j==old?1-m:0);if(l<64&&j==1)f=0;weights[j]=f;}
   if(l<64&&old==1)weights[0]+=1-m;
   int anchor=0;for(int j=0;j<6;j++){float res=row[z+j];if(weights[j]<=.00001f){ex+=res;res=0;}err[j]=weights[j]+res;if(weights[j]>weights[anchor])anchor=j;}err[anchor]+=ex;
   int pick=anchor;float best=-Float.MAX_VALUE;for(int j=0;j<6;j++)if(weights[j]>.00001f){float score=err[j]+.035f*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(score>best){best=score;pick=j;}}
   err[pick]-=1;IdealMoonlitCoverage.put(out,i,pick);for(int j=0;j<co.length;j+=3){int xx=x+dir*co[j],yy=y+co[j+1];if(xx<0||xx>=w||yy>=h)continue;float f=co[j+2]/4f;float[]dest=co[j+1]==0?row:next;for(int k=0;k<6;k++)dest[(xx+1)*6+k]+=err[k]*f;}
  }float[]t=row;row=next;next=t;Arrays.fill(next,0);}return out;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base);
  if(IdealMixedInkProof.rejection(source,base,a,false)!=null||IdealNightFloor.rejection(source,base,a)!=null||IdealPastelHueProof.rejection(source,base,a)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
