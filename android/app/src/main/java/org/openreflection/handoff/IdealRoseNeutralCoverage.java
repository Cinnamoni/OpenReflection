// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Warm illustrated colour with delicate neutral and rose material: distribute
 * physically compatible pigment coverage, retain the parent in deep shadows,
 * and admit only independently verified improvements. */
final class IdealRoseNeutralCoverage{
 private IdealRoseNeutralCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=4*n&&100L*s.dark<=24*n&&100L*s.bright>=5*n&&100L*s.bright<=45*n
   &&100L*s.muted>=25*n&&100L*s.muted<=65*n&&100L*s.rose>=10*n&&100L*s.red>=30*n
   &&100L*s.gold>=8*n&&100L*s.gold<=30*n&&100L*s.green<=4*n&&100L*s.skin>=5*n;
 }
 static float r(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] render(int[]p,byte[]base){
 final float saturation=.75f,skinSat=1.1f,darkMix=.35f,darkLimit=75f,violetBoost=.3f,skinGuard=.6f,whiteLimit=.35f,greenScale=.8f;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],direct=new float[6],dark=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]co={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,c=p[i],l=Quality.luma(c),cr=c>>16&255,g=c>>8&255,b=c&255,z=(x+1)*6,k=c*0x9e3779b9>>>18,off=k*6;
 if(!valid[k]||keys[k]!=c){
 valid[k]=true;keys[k]=c;float skin=r((cr-g-7)/10f)*r((g-b+5)/14f)*r((52-cr+g)/14f)*r((40-g+b)/14f)*r((l-95)/30f)*r((236-l)/25f),warmPink=r((cr-g-7)/13f)*r((b-g+7)/13f)*r((cr-b+8)/18f)*r((l-105)/25f);
 float violet=r((b-g-8)/16f)*r((cr-g+4)/14f)*r((b-cr+5)/16f);
 float pink=r((cr-g-5)/13f)*r((b-g+7)/10f)*r((cr-b+8)/15f)*r((l-95)/20f);
 float sat=saturation+(skinSat-saturation)*pink*(1-violet)+violetBoost*violet;
 IdealMixedInk.weights(c,4,sat,.35f,72,16,memo,off,direct);
 float f=darkMix*(1-r((l-90)/20f));if(f>0){IdealDaylightCoverage.darkWeights(c,.8f,.35f,dark,0);for(int j=0;j<6;j++)memo[off+j]+=f*(dark[j]-memo[off+j]);}
 float blue=r((b-cr-3)/16f)*r((b-g-2)/14f),cyan=r((g-cr-3)/14f)*r((b-cr-4)/14f),neutral=r((20-Cartoon.spread(cr,g,b))/15f);
 float a=greenScale*Math.max(neutral,blue*(1-.6f*cyan));float rem=memo[off+5]*a;memo[off+5]-=rem;memo[off+4]+=rem*(1-neutral);memo[off]+=rem*neutral;
 float warm=Math.max(skin,warmPink*(1-violet));rem=memo[off+4]*warm*skinGuard;memo[off+4]-=rem;memo[off+3]+=rem*.65f;memo[off+1]+=rem*.35f;
 rem=memo[off+5]*warm*skinGuard;memo[off+5]-=rem;memo[off+3]+=rem*.7f;memo[off+1]+=rem*.3f;
 float cool=r((b-cr+5)/8f)*r((g-cr+7)/8f);
 float whiteMask=whiteLimit*(1-r((l-101f)/10f))*cool;if(l<64)whiteMask=1;
 rem=memo[off+1]*whiteMask;memo[off+1]-=rem;float bq=.6f*r((b-cr+6)/14f);memo[off+4]+=rem*bq;memo[off]+=rem*(1-bq);
 }
 float ex=0;for(int j=0;j<6;j++){float f=memo[off+j],res=row[z+j];if(f<=.00001f){ex+=res;res=0;}err[j]=f+res;}
 int anchor=memo[off+1]>memo[off]?1:0;err[anchor]+=ex;int pick=anchor;float best=-Float.MAX_VALUE;
 for(int j=0;j<6;j++)if(memo[off+j]>.00001f){float score=err[j]+.025f*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(score>best){best=score;pick=j;}}
 raw[i/2]|=(byte)(Photo.codes[pick]<<((i&1)==0?4:0));err[pick]-=1;
 for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float f=co[j+2]/4f;float[]d=dy==0?row:next;for(int t=0;t<6;t++)d[z+dx*6+t]+=err[t]*f;}
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}
 if(darkLimit>0)for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){int i=y*w+x,l=Quality.luma(p[i]);float f=1-r((l-darkLimit)/20f);if(f>=1||f>(IdealMintGrain.blueNoiseThreshold(x+11,y+23)+1)*.5f)IdealMoonlitCoverage.put(raw,i,Vision.ink(base,i));}}
 // Preserve olive/yellow cloth and other low-red-difference warm material.
 // A source-colour ramp protects the parent's fine grain before proof selection.
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
  int i=y*w+x,c=p[i],rr=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  float alpha=r((30f-(rr-g))/10f)*r((g-b-10f)/15f)*r((180f-l)/20f)*r((l-55f)/20f);
  if(alpha>=1||alpha>(IdealMintGrain.blueNoiseThreshold(x+11,y+23)+1)*.5f)IdealMoonlitCoverage.put(raw,i,Vision.ink(base,i));
 }}
 return raw;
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
