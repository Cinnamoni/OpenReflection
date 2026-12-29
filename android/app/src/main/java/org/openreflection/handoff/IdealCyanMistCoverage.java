// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Cyan-dominant blue atmosphere with substantive mid/dark material.
 * Rebalance the shadow floor using independent physical six-ink coverage.
 * Reject the complete alternative unless pigment, tone, hue, structure and
 * highlight proofs agree; preserve the original rendering for other scenes. */
final class IdealCyanMistCoverage {
 private IdealCyanMistCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.cyan>=70*n&&100L*s.blue>=70*n&&100L*s.dark>=8*n&&100L*s.dark<=35*n
      &&100L*s.bright<=25*n&&100L*s.green<=5*n&&100L*s.neutral<=4*n;
 }
 static byte[] render(int[]p,byte[]b){
  byte[]a=IdealDarkVioletCoverage.render(p);int w=FrameTools.width(p);
  // Do not introduce new red pigment in genuinely cool blue shadows.
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,blue=c&255;
   if(l<108&&blue-r>16&&blue-g>10&&Vision.ink(a,i)==3&&Vision.ink(b,i)!=3)
    IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }
  return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
