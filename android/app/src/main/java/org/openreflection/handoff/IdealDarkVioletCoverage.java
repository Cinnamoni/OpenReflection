// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Violet low-key material: remap the source's shadow range to the physical
 * black-to-color ink floor without white stipple or crushed fold detail.
 * Evaluate the alternative against the complete previous Ideal result. */
final class IdealDarkVioletCoverage{
 private IdealDarkVioletCoverage(){}
 private static final float[] LIFT=new float[111];
 static{for(int l=0;l<LIFT.length;l++)LIFT[l]=(float)(48+63*Math.pow(l/111.,1.4f)-l)*.5f;}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.violet>=25*n&&100L*s.dark>=45*n&&100L*s.bright<=22*n
      &&100L*s.green<10*n&&100L*s.blue>=15*n;
 }
 static int[] adjust(int[]p){
  int[]out=p.clone();int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],l=Quality.luma(c);if(l>=111)continue;
   int r=c>>16&255,g=c>>8&255,b=c&255;
   float lift=LIFT[l],mask=IdealCyanMaterial.ramp((b-g-4)/13f)*IdealCyanMaterial.ramp((r-g-1)/9f),sat=1+mask*.3f;
   out[i]=Ultra.rgb(Render.clip(Math.round(l+(r-l)*sat+lift)),Render.clip(Math.round(l+(g-l)*sat+lift)),Render.clip(Math.round(l+(b-l)*sat+lift)));
  }return out;
 }
 static byte[] render(int[]p){return IdealDaylightCoverage.render(adjust(p));}
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),candidate=render(source);
  if(IdealMixedInkProof.rejection(source,base,candidate,false)!=null||IdealNightFloor.rejection(source,base,candidate)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
