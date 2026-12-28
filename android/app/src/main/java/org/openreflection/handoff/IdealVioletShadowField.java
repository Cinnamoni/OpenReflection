// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
/** Source-local blue/red/black shadow coverage without paper whites,
 * preserve dark violet separation and fine painted texture. */
final class IdealVioletShadowField{
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=15*n&&100L*s.dark<=60*n&&100L*s.violet>=20*n&&100L*s.violet<=55*n&&100L*s.rose>=15*n
      &&100L*s.muted>=30*n&&100L*s.blue>=8*n&&100L*s.green<=8*n&&100L*s.gold<=12*n&&100L*s.cyan<=12*n
      &&100L*s.bright>=5*n&&100L*s.bright<=45*n;
 }
 static float r(float a){return IdealCyanMaterial.ramp(a);}
 static byte[] render(int[]p,byte[]base){
  final float sat=.7f,lift=.3f,green=.5f,strength=1f;final int cut=95,mode=0;
  int w=FrameTools.width(p),h=p.length/w;byte[]out=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],q=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]taps=mode==0?new int[]{1,0,2,-1,1,1,0,1,1}:Render.kernels[0];float div=mode==0?4:16;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,c=p[i],rr=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i),z=(x+1)*6,slot=c*0x9e3779b9>>>18,o=slot*6;
   float violet=r((b-g-3)/15f)*r((rr-g+4)/14f),cool=r((b-rr+4)/15f)*r((b-g+6)/18f);
   float f=strength*r((cut-l)/25f)*(.3f+.7f*Math.max(violet,cool));if(old==1&&l<64)f=1;
   if(f<=.001f){Arrays.fill(row,z,z+6,0);continue;}
   if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;
    float tgt=48+(cut-48)*(float)Math.pow(l/(float)cut,.9f),t=l+lift*Math.max(0,tgt-l),s=1+.35f*Math.max(violet,cool);
    int adj=Ultra.rgb(Render.clip(Math.round(t+(rr-l)*s)),Render.clip(Math.round(t+(g-l)*s)),Render.clip(Math.round(t+(b-l)*s)));
    IdealDaylightCoverage.darkWeights(adj,sat,.5f,memo,o);
    float rm=memo[o+5]*green*Math.max(violet,.6f*cool);memo[o+5]-=rm;float red=r((rr-b+8)/22f)*violet;memo[o+3]+=rm*.65f*red;memo[o+4]+=rm*.65f*(1-red);memo[o]+=rm*.35f;
    memo[o]+=memo[o+1];memo[o+1]=0;
   }
   float ex=0;int anchor=0;for(int j=0;j<6;j++){q[j]=f*memo[o+j]+(j==old?1-f:0);if(l<64&&j==1){q[0]+=q[j];q[j]=0;}}
   for(int j=0;j<6;j++){float v=row[z+j];if(q[j]<=.00001f){ex+=v;v=0;}err[j]=q[j]+v;if(q[j]>q[anchor])anchor=j;}
   err[anchor]+=ex;int pick=anchor;float best=-Float.MAX_VALUE;for(int j=0;j<6;j++)if(q[j]>.00001f){float score=err[j]+.035f*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(score>best){best=score;pick=j;}}
   err[pick]-=1;IdealMoonlitCoverage.put(out,i,pick);
   for(int j=0;j<taps.length;j+=3){int dx=taps[j]*dir,dy=taps[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=taps[j+2]/div;float[]d=dy==0?row:next;for(int k=0;k<6;k++)d[z+dx*6+k]+=sc*err[k];}
  }float[]t=row;row=next;next=t;Arrays.fill(next,0);}return out;
 }
 static double[] inspect(int[]p,byte[]raw){
  int w=FrameTools.width(p),h=p.length/w;double[]s=new double[10];
  int block=Math.max(4,Math.round(w*9/1200f));
  for(int y=0;y<h;y+=block){FrameTools.checkpoint(y);for(int x=0;x<w;x+=block){
   int n=0,votes=0,blue=0,min=255,max=0;double src=0,dst=0,ss=0,ds=0;
   for(int yy=y;yy<Math.min(h,y+block);yy++)for(int xx=x;xx<Math.min(w,x+block);xx++){
    int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),ink=Vision.ink(raw,i);
    n++;if(b-g>5&&r-g>=-5&&l>=35&&l<150)votes++;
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
