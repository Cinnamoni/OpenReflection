// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Luminous blue skies and deep celestial shadows: physical pigment
 * coverage feathered with the already-proven parent where source shadow
 * detail, cyan hue or true glints need its phase. Accept only if both
 * general material and correlated shadow-detail proofs pass. */
final class IdealCelestialBlueCoverage{
 private IdealCelestialBlueCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=30*n&&100L*s.dark<=60*n&&100L*s.deep>=10*n
   &&100L*s.bright>=3*n&&100L*s.bright<=20*n&&100L*s.blue>=50*n
   &&100L*s.cyan>=8*n&&100L*s.cyan<=60*n&&100L*s.muted<=40*n
   &&100L*s.cool>=25*n&&100L*s.skin<=4*n&&100L*s.red<=4*n
   &&100L*s.gold<=4*n&&100L*s.green<=5*n;
 }
 private static void put(byte[]a,int i,int k){
  int sh=(i&1)==0?4:0;a[i/2]=(byte)((a[i/2]&~(15<<sh))|(Photo.codes[k]<<sh));
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels);
  byte[]physical=IdealMoonlitCoverage.render(source,.4f,1,.1f,.9f,.75f);
  // Reuse the exact continuous physical render for both trials.
  for(float cyan:new float[]{0,.15f}){
   byte[]candidate=compose(source,base,physical,60,15,1,.8f,cyan);
   if(IdealMixedInkProof.rejection(source,base,candidate,false)!=null
     ||IdealNightFloor.rejection(source,base,candidate)!=null)continue;
   for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
   return candidate;
  }
  return base;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] compose(int[]p,byte[]base,byte[]physical,float cutoff,float transition,float highlight,float red,float cyanPreserve){
  int w=FrameTools.width(p),h=p.length/w;byte[]out=physical.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,old=Vision.ink(base,i),now=Vision.ink(physical,i);
   float q=(IdealMintGrain.blueNoiseThreshold(x+17,y+29)+1)*.5f;
   float retain=1-ramp((l-cutoff)/transition);
   float cyan=ramp((g-r-7)/18f)*ramp((b-r-7)/18f)*ramp((55-Math.abs(b-g))/28f);
   retain=Math.max(retain,cyanPreserve*cyan);
   if(l>180&&now==0&&old!=0)retain=Math.max(retain,highlight);
   if(l>225&&old==1)retain=1;
   // Maintain shadow phase and local contrast of parent; eliminate
   // residual warm red only when source strongly rejects red.
   if(q<retain){
    if(old==3&&l<108&&b-r>18&&b-g>8&&q<red)old=4;
    put(out,i,old);
   }
  }}return out;
 }
}
