// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Restore blue-violet material in cool shadow-rich scenes by mapping the
 * source tonal range to the six-pigment floor. The fallback is exact if
 * the candidate fails color, local material, shadow or pure-blue red proof. */
final class IdealSnowVioletTone {
 private IdealSnowVioletTone(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;
  long n=s.n;
  return 100L*s.violet>=15*n&&100L*s.dark>=25*n&&100L*s.deep>=10*n&&100L*s.blue>=30*n
   &&100L*s.bright<=25*n&&100L*s.green<=5*n&&100L*s.gold<=10*n;
 }
 private static final float[] LIFT=new float[92];
 static{for(int l=0;l<LIFT.length;l++)LIFT[l]=(float)((48+(92-48)*Math.pow(l/(float)92,1.4)-l)*.75f);}
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static int[] adjust(int[]p){
  int[]a=p.clone();int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
   float mask=ramp((b-g-2)/16f)*ramp((r-g+4)/17f)*ramp((b-r+10)/16f);
   float blue=ramp((b-r+5)/16f)*ramp((b-g-3)/16f);
   float d=l<LIFT.length?LIFT[l]:0;
   float f=1+.45f*Math.max(mask,.5f*blue);
   a[i]=Ultra.rgb(Render.clip(Math.round(l+(r-l)*f+d)),Render.clip(Math.round(l+(g-l)*f+d)),Render.clip(Math.round(l+(b-l)*f+d)));
  }return a;
 }
 static byte[] render(int[]p){return IdealDaylightCoverage.render(adjust(p));}
 // Red is necessary in violet. Restrict added red only in distinctly blue,
 // rather than violet, shadow regions while allowing tiny sample noise.
 static boolean blueRedBudget(int[]p,byte[]base,byte[]a){
  int w=FrameTools.width(p),old=0,now=0;
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
   if(l<108&&b-r>16&&b-g>10){
    if(Vision.ink(base,i)==3)old++;if(Vision.ink(a,i)==3)now++;
   }
  }
  return now<=old+Math.max(3,Math.round(20*p.length/1920000f))+.085f*old;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),candidate=render(source);
  if(!blueRedBudget(source,base,candidate)||IdealMixedInkProof.rejection(source,base,candidate,false)!=null
     ||IdealNightFloor.rejection(source,base,candidate)!=null||IdealPastelHueProof.rejection(source,base,candidate)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
