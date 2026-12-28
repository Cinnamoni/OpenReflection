// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Warm golden and russet source material: a constrained physical red/yellow/white/black
 * simplex, continuous source-local parent coverage and a bright-paper black-speck guard.
 * Preserve the exact parent whenever independent material and structural proofs fail. */
final class IdealWarmSimplexField{
 private IdealWarmSimplexField(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.gold>=50*n&&100L*s.gold<=85*n&&100L*s.red>=65*n&&100L*s.red<=92*n&&100L*s.muted<=12*n
   &&100L*s.dark<=30*n&&100L*s.bright>=5*n&&100L*s.bright<=35*n&&100L*s.cyan<=3*n&&100L*s.blue<=3*n&&100L*s.green<=6*n&&100L*s.skin<=10*n;
 }
 static float r(float a){return IdealCyanMaterial.ramp(a);}
 static float clip(float a,float max){return Math.max(0,Math.min(max,a));}
 private static final float BOOST=.5f,BRIGHT=175;static final float[]Y=IdealMixedInk.Y,U=IdealMixedInk.U,V=IdealMixedInk.V;
 static void weights(int c,float sat,float chroma,float dark,float lift,float[]m,int o){
  int rr=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  float u=(rr-g)*sat,v=(b-g)*sat,det=U[2]*V[3]-U[3]*V[2],a=Math.max(0,(u*V[3]-v*U[3])/det),z=Math.max(0,(v*U[2]-u*V[2])/det);
  // Joint luminance and hue reachability within black, white, yellow and red.
  float y=clip(l+lift*r((l-80)/45f)*r((248-l)/30f),Y[1]);y=Math.max(Y[0],y);
  float mass=a+z,dl=a*(Y[2]-Y[0])+z*(Y[3]-Y[0]),dh=dl-mass*(Y[1]-Y[0]);
  float t=IdealMixedInk.pickT(1/Math.max(.00001f,mass),y,Y[0],dl,Y[1],dh,chroma*(u*u+v*v));
  float white=clip((y-Y[0]-t*dl)/(Y[1]-Y[0]),Math.max(0,1-mass*t));
  white*=r((l-dark)/26f);
  Arrays.fill(m,o,o+6,0);m[o]=Math.max(0,1-mass*t-white);m[o+1]=white;m[o+2]=a*t;m[o+3]=z*t;float add=m[o]*BOOST*r((l-BRIGHT)/35f);m[o]-=add;m[o+1]+=add;
 }
 static byte[] render(int[]p,byte[]base){
 final float sat=1.05f,cw=.35f,dark=80,lift=0,low=75,strength=1;final int mode=0;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],q=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]taps=mode==0?new int[]{1,0,2,-1,1,1,0,1,1}:Render.kernels[0];float div=mode==0?4:16;
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,c=p[i],rr=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),off=(x+1)*6,slot=c*0x9e3779b9>>>18,o=slot*6;
  float warm=r((rr-g-1)/12f)*r((g-b+4)/12f)*r((4*(rr-g)-g+b+8)/25f);
  float f=strength*warm*r((l-low)/25f);
  if(f<=.001f){Arrays.fill(row,off,off+6,0);continue;}
  if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;weights(c,sat,cw,dark,lift,memo,o);}
  Arrays.fill(q,0);float total=0;int old=Vision.ink(base,i);
  if(f<.999f){for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){if(x+dx<0||x+dx>=w||y+dy<0||y+dy>=h)continue;int j=i+dy*w+dx;float wt=r((20-Cartoon.distance(p[j],c))/20f);q[Vision.ink(base,j)]+=wt;total+=wt;}}
  float ex=0;int anchor=0;for(int k=0;k<6;k++){float prior=total>0?q[k]/total:(k==old?1:0);q[k]=f*memo[o+k]+(1-f)*prior;float v=row[off+k];if(q[k]<=.00001f){ex+=v;v=0;}err[k]=q[k]+v;if(q[k]>q[anchor])anchor=k;}
  err[anchor]+=ex;int pick=anchor;float best=-Float.MAX_VALUE;for(int k=0;k<6;k++)if(q[k]>.00001f){float score=err[k]+.045f*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(score>best){best=score;pick=k;}}
  err[pick]-=1;IdealMoonlitCoverage.put(raw,i,pick);
  for(int j=0;j<taps.length;j+=3){int dx=dir*taps[j],dy=taps[j+1];if(x+dx<0||x+dx>=w||y+dy<0||y+dy>=h)continue;float sc=taps[j+2]/div;float[]dest=dy==0?row:next;for(int k=0;k<6;k++)dest[off+dx*6+k]+=sc*err[k];}
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}return raw;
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
