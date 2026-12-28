// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Highly saturated blue/cyan daylight: replace opposing red or yellow
 * pigment only where source blue dominates both other channels. Keep the
 * parent's phase everywhere else and reject any new material regression. */
final class IdealSaturatedBlueBudget {
 private IdealSaturatedBlueBudget(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.blue>=70*n&&100L*s.cyan>=20*n&&100L*s.cyan<=65*n
    &&100L*s.bright>=25*n&&100L*s.bright<=65*n&&100L*s.dark<=20*n
    &&100L*s.gold<=1*n&&100L*s.skin<=3*n&&100L*s.red<=1*n&&100L*s.green<=2*n
    &&100L*s.muted<=25*n&&100L*s.deep<=5*n;
 }
 static byte[] render(int[]p,byte[]base){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,k=Vision.ink(base,i);if(k!=2&&k!=3)continue;
   int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255;
   float blue=IdealCyanMaterial.ramp((b-r-20)/35f)*IdealCyanMaterial.ramp((b-g-24)/30f);
   if(blue<=.001f)continue;
   float rank=(IdealMintGrain.blueNoiseThreshold(x+17,y+31)+1)*.5f;
   if(rank<blue)IdealMoonlitCoverage.put(a,i,4);
  }}return a;
 }
 static boolean noNewArtifacts(int[]p,byte[]base,byte[]a){
  return noNewArtifacts(p.length,IdealMixedInkProof.artifacts(p,base),IdealMixedInkProof.artifacts(p,a));
 }
 static boolean noNewArtifacts(IdealProofContext proof){return noNewArtifacts(proof.source.length,proof.beforeMixed(),proof.afterMixed());}
 private static boolean noNewArtifacts(int n,int[]b,int[]z){
  for(int j=0;j<b.length;j++){
   float allowance=j==2?0:Math.max(3,100*n/1920000f)+.03f*b[j];
   if(z[j]>b[j]+allowance)return false;
  }return true;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base);
  if(Arrays.equals(a,base)||!noNewArtifacts(source,base,a)||IdealPastelHueProof.rejection(source,base,a)!=null||IdealNightFloor.rejection(source,base,a)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
