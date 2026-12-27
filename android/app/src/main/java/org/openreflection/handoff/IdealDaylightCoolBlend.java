// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Fractional six-ink coverage in colorful daylight illustrations. Blend
 * a source-local cool pigment budget into the existing render, leave deep
 * shadows and warm areas unchanged, and reject new artifact burdens. */
final class IdealDaylightCoolBlend {
 private IdealDaylightCoolBlend(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;
  long n=s.n;
  return 100L*s.dark<=25*n&&100L*s.bright<=20*n&&100L*s.muted<=40*n
      &&100L*s.cyan>=15*n&&100L*s.blue>=20*n&&100L*s.green>=5*n&&100L*s.gold>=8*n;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] render(int[]p,byte[]base){
 int w=FrameTools.width(p),h=p.length/w;byte[]out=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],weights=new float[6],direct=new float[6],dark=new float[6];int[]co={1,0,2,-1,1,1,0,1,1};int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];float[]memo=new float[keys.length*6];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
 for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,z=(x+1)*6,old=Vision.ink(base,i);
  float a=ramp((l-45)/18f);
  float cool=ramp((b-r+8)/20f)*ramp((b-g+10)/20f),cy=ramp((Math.min(g,b)-r+3)/18f);a*=Math.max(cool,cy);
  if(a<.015f){Arrays.fill(row,z,z+6,0);continue;}
  int slot=(c*0x9e3779b9>>>18),off=slot*6;
  if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;
   IdealMixedInk.weights(c,4,.75f,.35f,72,16,memo,off,direct);
   float f=.35f*(1-ramp((l-90)/20f));if(f>0){IdealDaylightCoverage.darkWeights(c,.8f,.35f,dark,0);for(int j=0;j<6;j++)memo[off+j]+=f*(dark[j]-memo[off+j]);}
   float blue=ramp((b-r-3)/16f)*ramp((b-g-2)/14f),cyan=ramp((g-r-3)/14f)*ramp((b-r-4)/14f),neutral=ramp((20-Cartoon.spread(r,g,b))/15f);
   float m=.5f*Math.max(neutral,blue*(1-.6f*cyan)),rm=memo[off+5]*m;memo[off+5]-=rm;memo[off+4]+=rm*(1-neutral);memo[off]+=rm*neutral;
  }
  float ex=0;for(int k=0;k<6;k++){weights[k]=a*memo[off+k]+(k==old?1-a:0);float e=row[z+k];if(weights[k]<=.00001f){ex+=e;e=0;}err[k]=weights[k]+e;}
  int anchor=weights[0]>weights[1]?0:1;if(weights[anchor]<=.00001f)anchor=old;
  err[anchor]+=ex;float best=-Float.MAX_VALUE;int ink=old;for(int k=0;k<6;k++)if(weights[k]>.00001f){float score=err[k]+.025f*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(score>best){best=score;ink=k;}}
  err[ink]-=1;for(int j=0;j<co.length;j+=3){int xx=x+dir*co[j],yy=y+co[j+1];if(xx<0||xx>=w||yy>=h)continue;float f=co[j+2]/4f;float[]d=co[j+1]==0?row:next;for(int k=0;k<6;k++)d[(xx+1)*6+k]+=err[k]*f;}
  IdealMoonlitCoverage.put(out,i,ink);
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}return out;
 }
 // Reject a substantial increase in dark cool green pixels even when
 // the broader artifact proof would accept the exchange of pigments.
 static boolean greenBudget(int[]p,byte[]base,byte[]a){
  int w=FrameTools.width(p),old=0,now=0;
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255;
   if(Quality.luma(c)<108&&b>=r-3&&g>=r-5){
    if(Vision.ink(base,i)==5)old++;if(Vision.ink(a,i)==5)now++;
   }
  }
  return now<=old+Math.max(3,Math.round(20*p.length/1920000f))+.05f*old;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  byte[]candidate=render(source,baseline);
  if(!greenBudget(source,baseline,candidate)
     ||IdealMixedInkProof.rejection(source,baseline,candidate,false)!=null
     ||IdealPastelHueProof.rejection(source,baseline,candidate)!=null
     ||IdealNightFloor.rejection(source,baseline,candidate)!=null)return baseline;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
