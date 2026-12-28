// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Continuous cool/neutral field coverage for high-key muted artwork.
 * Interpolate the desired six-pigment coverages with source-compatible
 * local parent coverage, rather than mixing two independent dot rasters.
 * Preserve the exact parent if independent material, shadow and glint
 * checks reject the alternative. */
final class IdealCoolNeutralField{
 private IdealCoolNeutralField(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.muted>=78*n&&100L*s.bright>=25*n&&100L*s.bright<=70*n&&100L*s.dark>=5*n&&100L*s.dark<=25*n
   &&100L*s.neutral>=20*n&&100L*s.neutral<=70*n&&100L*s.red<=12*n&&100L*s.gold<=15*n&&100L*s.green<=6*n
   &&100L*s.cyan<=10*n&&100L*s.blue>=3*n&&100L*s.blue<=22*n&&100L*s.skin>=3*n&&100L*s.skin<=25*n;
 }
 static float r(float x){return IdealCyanMaterial.ramp(x);}
 static void transfer(float[]q,int off,int from,int a,int b,float strength){float n=q[off+from]*Math.max(0,Math.min(1,strength));q[off+from]-=n;float t=Math.max(0,Math.min(1,(IdealMixedInk.Y[from]-IdealMixedInk.Y[a])/(IdealMixedInk.Y[b]-IdealMixedInk.Y[a])));q[off+a]+=n*(1-t);q[off+b]+=n*t;}
 static byte[] render(int[]p,byte[]base){
 final float sat=.75f,cut=100,width=30,neutral=32,green=.5f,floor=42;final int radius=2;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],direct=new float[6],memo=new float[16384*6],q=new float[6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]co={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,c=p[i],rr=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),z=(x+1)*6,slot=c*0x9e3779b9>>>18,o=slot*6,span=Cartoon.spread(rr,g,b);
 int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
 float cool=Math.max(r((b-rr+5)/12f)*r((g-rr+6)/12f)*r((neutral-span)/20f),r((b-rr-2)/12f)*r((b-g+4)/12f)*r((65-span)/25f));
 float near=r((floor-span)/20f)*r((b-rr+12)/20f)*r((g-rr+12)/20f);
 cool=Math.max(cool,near);
 float f=cool*r((l-cut)/width);
 f=r(f/.4f);
 boolean coherent=(l>=cut&&l<250&&span<neutral&&gap<12&&b>=rr-8&&g>=rr-8);
 if(f<=.001f&&!coherent){Arrays.fill(row,z,z+6,0);continue;}
 if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;IdealMixedInk.weights(c,0,sat,.55f,85,18,memo,o,direct);
  float cold=r((b-rr+3)/12f)*r((g-rr+5)/12f),neu=r((24-span)/15f);
  transfer(memo,o,2,4,1,green*Math.max(cold,neu));transfer(memo,o,3,4,1,green*cold);transfer(memo,o,5,4,1,green*(.65f*cold+.35f*neu));
 }
 int old=Vision.ink(base,i);Arrays.fill(q,0);float total=0;
 if(f<.999f){for(int dy=-radius;dy<=radius;dy++)for(int dx=-radius;dx<=radius;dx++){
  if(x+dx<0||x+dx>=w||y+dy<0||y+dy>=h)continue;int j=i+dy*w+dx;float weight=r((20-Cartoon.distance(p[j],c))/20f);q[Vision.ink(base,j)]+=weight;total+=weight;
 }}
 float ex=0;for(int k=0;k<6;k++){float prior=total>0?q[k]/total:(k==old?1:0);q[k]=f*memo[o+k]+(1-f)*prior;float v=row[z+k];if(q[k]<=.00001f){ex+=v;v=0;}err[k]=q[k]+v;}
 int anchor=0;for(int k=1;k<6;k++)if(q[k]>q[anchor])anchor=k;err[anchor]+=ex;
 int pick=anchor;float best=-Float.MAX_VALUE;for(int k=0;k<6;k++)if(q[k]>.00001f){float score=err[k]+.045f*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(score>best){best=score;pick=k;}}
 err[pick]-=1;IdealMoonlitCoverage.put(raw,i,pick);
 for(int k=0;k<co.length;k+=3){int dx=dir*co[k],dy=co[k+1];if(x+dx<0||x+dx>=w||y+dy<0||y+dy>=h)continue;float sc=co[k+2]/4f;float[]dest=dy==0?row:next;for(int j=0;j<6;j++)dest[z+dx*6+j]+=sc*err[j];}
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
