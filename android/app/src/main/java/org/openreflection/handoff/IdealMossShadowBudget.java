// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Dark green/cyan scenes: keep genuine moss, but replace opposing bright
 * dots in cooler shadows with source-hue and luminance appropriate inks.
 * The complete parent is retained unless both material and shadow pass. */
final class IdealMossShadowBudget {
 private IdealMossShadowBudget(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=25*n&&100L*s.dark<=90*n&&100L*s.bright<=20*n&&100L*s.green>=12*n
   &&100L*s.cyan>=5*n&&100L*s.cyan<=65*n&&100L*s.muted>=30*n&&100L*s.blue<=30*n
   &&100L*s.skin<=8*n&&100L*s.red<=12*n&&100L*s.gold<=12*n&&100L*s.deep<=65*n;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] render(int[]p,byte[]base){
  byte[]a=base.clone();int w=FrameTools.width(p),h=p.length/w;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,k=Vision.ink(base,i);if(k!=1&&k!=2&&k!=3)continue;
   int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=k;
   float rank=(IdealMintGrain.blueNoiseThreshold(x+17,y+29)+1)*.5f;
   float cool=ramp((Math.max(g,b)-r+2)/16f),dark=1-ramp((l-55)/20f);
   if(k==1&&l<64)k=l<35?0:g>b+5?5:4;
   else if(k==2&&rank<cool*dark*.65f){float gf=ramp((g-b+2)/15f),amount=ramp((l-30)/35f);k=rank>amount?0:rank<gf?5:4;}
   else if(k==3&&rank<cool*dark*.65f&&b>r+8)k=l<50?0:4;
   if(k!=old)IdealMoonlitCoverage.put(a,i,k);
  }}return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base);
  if(Arrays.equals(a,base)||!IdealSaturatedBlueBudget.noNewArtifacts(source,base,a)||IdealPastelHueProof.rejection(source,base,a)!=null||IdealNightFloor.rejection(source,base,a)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
