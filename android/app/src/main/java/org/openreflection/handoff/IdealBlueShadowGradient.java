// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** A soft blue-black pigment shoulder for low-light cyan and cobalt material.
 * Constrain the coverage to shadow luminance and protect muted neutral detail.
 * Require the existing independent artifact, tone and material proofs as well
 * as a viewing-distance gradient check; a smooth solid-blue plateau is not
 * considered an improvement. */
final class IdealBlueShadowGradient{
 private IdealBlueShadowGradient(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=58*n&&100L*s.dark<=90*n&&100L*s.cool>=75*n&&100L*s.blue>=35*n&&100L*s.cyan>=20*n
      &&100L*s.bright<=6*n&&100L*s.warmDark<=3*n&&100L*s.gold<=3*n&&100L*s.green<=10*n&&100L*s.red<=3*n;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] render(int[]p,byte[]base){
  final float gamma=.75f,lift=.3f,sat=.4f,blue=.4f,green=.6f,strength=.85f,protect=.5f;final int cut=95;
  int w=FrameTools.width(p),h=p.length/w;byte[]out=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],weights=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[16384];int[]co={1,0,2,-1,1,1,0,1,1};
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i),z=(x+1)*6,slot=c*0x9e3779b9>>>18,off=slot*6;
   float cool=ramp((b-r+4)/15f)*ramp((b-g+6)/18f),pure=ramp((b-r-4)/16f)*ramp((b-g-3)/14f),m=strength*ramp((cut-l)/22f)*(.4f+.6f*cool)*(1-protect*ramp((18-Cartoon.spread(r,g,b))/15f));
   if(m<.005f){Arrays.fill(row,z,z+6,0);continue;}
   if(!valid[slot]||keys[slot]!=c){keys[slot]=c;valid[slot]=true;
    float target=48+(cut-48)*(float)Math.pow(l/(float)cut,gamma);float t=l+lift*cool*Math.max(0,target-l);float s=1+sat*cool;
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

 static double[] inspect(int[]p,byte[]raw){
  int w=FrameTools.width(p),h=p.length/w;double[]s=new double[10];
  int block=Math.max(4,Math.round(w*9/1200f));
  for(int y=0;y<h;y+=block){FrameTools.checkpoint(y);for(int x=0;x<w;x+=block){
   int n=0,votes=0,blue=0,min=255,max=0;double src=0,dst=0,ss=0,ds=0;
   for(int yy=y;yy<Math.min(h,y+block);yy++)for(int xx=x;xx<Math.min(w,x+block);xx++){
    int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),ink=Vision.ink(raw,i);
    n++;if(b-r>12&&g-r>6&&l>=55&&l<165)votes++;
    src+=l;ss+=l*l;int d=Quality.luma(Studio.PAPER[ink]);dst+=d;ds+=d*d;if(ink==4)blue++;
    min=Math.min(min,l);max=Math.max(max,l);
   }
   if(votes*4<n*3)continue;double a=src/n,b=dst/n;
   s[0]++;s[1]+=a;s[2]+=b;s[3]+=a*a;s[4]+=b*b;s[5]+=a*b;
   if(max-min>=10&&blue==n)s[6]++;
   if(max-min>=10)s[7]++;
   s[8]+=Math.sqrt(Math.max(0,ss/n-a*a));s[9]+=Math.sqrt(Math.max(0,ds/n-b*b));
  }}
  double n=s[0];if(n<12)return new double[]{n,0,0,0,0,0};double a=s[1]/n,b=s[2]/n,va=s[3]/n-a*a,vb=s[4]/n-b*b;
  return new double[]{n,(s[5]/n-a*b)/Math.sqrt(Math.max(.0001,va*vb)),Math.sqrt(vb/va),s[6]/Math.max(1,s[7]),s[8]/n,s[9]/n};
 }

 static boolean structurePreserved(int[]source,byte[]base,byte[]candidate){
  double[]before=inspect(source,base),after=inspect(source,candidate);
  if(before[0]<12)return true;
  return Double.isFinite(before[1])&&Double.isFinite(after[1])&&Double.isFinite(before[2])&&Double.isFinite(after[2])
      &&after[1]>=before[1]-.012&&after[2]>=before[2]*.94&&after[3]<=before[3]+.01;
 }
 static boolean improved(int[]source,byte[]base,byte[]candidate){
  if(Arrays.equals(base,candidate))return false;
  IdealProofContext proof=new IdealProofContext(source,base,candidate);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(source,base,candidate)!=null
      ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null||!structurePreserved(source,base,candidate))return false;
  int w=FrameTools.width(source),h=source.length/w,b=IdealLuminousGlass.glints(source,base,w,h),a=IdealLuminousGlass.glints(source,candidate,w,h);
  return b-a<=Math.max(10,100*source.length/1920000f)+.015f*b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),candidate=render(source,base);
  if(!improved(source,base,candidate))return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
