// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Cool, muted cyan-rich mixed-light material. Source-local coverage retains
 * warm materials and high-gradient boundaries, and is accepted only when
 * independent paper, pigment and structural proofs improve. */
final class IdealTealMistCoverage{
 private IdealTealMistCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.cyan>=35*n&&100L*s.cyan<=80*n&&100L*s.muted>=40*n&&100L*s.muted<=85*n&&100L*s.dark<=30*n
   &&100L*s.bright>=8*n&&100L*s.bright<=40*n&&100L*s.skin>=6*n&&100L*s.blue>=10*n&&100L*s.blue<=40*n&&100L*s.gold<=18*n&&100L*s.green<=10*n;
 }
 static float r(float a){return IdealCyanMaterial.ramp(a);}
 static void transfer(float[]f,int from,int a,int b,float strength){
  float n=f[from]*strength;f[from]-=n;float t=Math.max(0,Math.min(1,(IdealMixedInk.Y[from]-IdealMixedInk.Y[a])/(IdealMixedInk.Y[b]-IdealMixedInk.Y[a])));f[a]+=n*(1-t);f[b]+=n*t;
 }
 static byte[] render(int[]p,byte[]base){
 byte[]raw=IdealJadePortraitCoverage.render(p,0,.8f,.1f,.9f,.8f,0,.35f);
 final float width=14,edge=50,dark=45,protect=.7f,neutralWidth=28,neutralBias=12,flatLimit=12;final int radius=2;
 int w=FrameTools.width(p),h=p.length/w;byte[]a=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],f=new float[6];int[]co={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,c=p[i],rr=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(rr,g,b),off=(x+1)*6;
 int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
 float hue=Math.max(r((Math.min(g,b)-rr-3)/width)*r((65-Math.abs(g-b))/30f),r((b-rr-7)/width)*r((b-g+8)/18f));
 int rad=Math.max(2,Math.round(w*24/1200f)),local=60;
 if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)local=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
 float flat=r((20-local)/18f);
 float nearNeutral=r((35-span)/20f)*r((b-g+14)/18f)*r((g-rr+neutralBias)/neutralWidth)*r((b-rr+neutralBias)/neutralWidth);
 hue=Math.max(hue,nearNeutral*flat);
 float alpha=hue*r((l-dark)/20f)*r((edge-gap)/18f);
 // Process the entire broad, low-chroma pigment field with one
 // coverage diffuser, even where the color correction itself is zero.
 // Avoid a transition between independent patterned rasters.
 boolean coherentField=local<flatLimit&&l>90&&l<235&&span<55&&gap<15;
 if((alpha<=0&&!coherentField)||l<64){Arrays.fill(row,off,off+6,0);continue;}
 Arrays.fill(f,0);float count=0;
 for(int dy=-radius;dy<=radius;dy++)for(int dx=-radius;dx<=radius;dx++){
  if(x+dx<0||x+dx>=w||y+dy<0||y+dy>=h)continue;int j=i+dy*w+dx;float ww=r((24-Cartoon.distance(p[j],c))/24f);f[Vision.ink(base,j)]+=ww*(1-alpha);f[Vision.ink(raw,j)]+=ww*alpha;count+=ww;
 }
 if(count<=0){Arrays.fill(row,off,off+6,0);continue;}
 // Continuous source-referred pigment constraints, with luma-preserving substitutions.
 float cool=r((Math.min(g,b)-rr+5)/15f),blue=r((b-rr-5)/15f)*r((b-g-2)/18f);
 float neutral=r((24-span)/15f),cd=r((112-l)/22f)*cool;
 transfer(f,2,4,1,protect*alpha*Math.max(cool,neutral));transfer(f,3,4,1,protect*alpha*Math.max(cd,blue*.8f));
 if(l<105)transfer(f,1,0,4,protect*alpha*cd);float bright=r((l-175)/35f);transfer(f,0,4,1,protect*alpha*bright*.5f);
 float sum=0;for(int k=0;k<6;k++)sum+=f[k];
 if(sum<=0){Arrays.fill(row,off,off+6,0);continue;}
 int anchor=0;float ex=0;for(int k=0;k<6;k++){f[k]/=sum;if(f[k]>f[anchor])anchor=k;float v=row[off+k];if(f[k]<=.00001f){ex+=v;v=0;}err[k]=f[k]+v;}err[anchor]+=ex;
 int pick=anchor;float best=-Float.MAX_VALUE;for(int k=0;k<6;k++)if(f[k]>.00001f){float score=err[k]+.045f*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(score>best){best=score;pick=k;}}
 err[pick]-=1;IdealMoonlitCoverage.put(a,i,pick);
 for(int k=0;k<co.length;k+=3){int dx=dir*co[k],dy=co[k+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[k+2]/4f;float[]dest=dy==0?row:next;for(int z=0;z<6;z++)dest[off+dx*6+z]+=sc*err[z];}
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}return a;
 }
 static boolean improved(int[]source,byte[]baseline,byte[]candidate){
  if(Arrays.equals(baseline,candidate))return false;
  IdealProofContext proof=new IdealProofContext(source,baseline,candidate);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof))return false;
  if(IdealNightFloor.rejection(source,baseline,candidate)!=null||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null)return false;
  int w=FrameTools.width(source),h=source.length/w,b=IdealLuminousGlass.glints(source,baseline,w,h),a=IdealLuminousGlass.glints(source,candidate,w,h);
  return b-a<=Math.max(10,100*source.length/1920000f)+.015f*b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels),candidate=render(source,baseline);
  if(!improved(source,baseline,candidate))return baseline;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
