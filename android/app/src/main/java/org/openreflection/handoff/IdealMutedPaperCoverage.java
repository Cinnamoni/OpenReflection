// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Pale paper, overlapping rose and cool materials. Two successive physical
 * daylight material holds allow neighbouring ink mixtures to settle without
 * sacrificing the independent true-blue budget or the prior renderer. */
final class IdealMutedPaperCoverage {
 private IdealMutedPaperCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<=15*n&&100L*s.bright>=25*n&&100L*s.bright<=60*n&&100L*s.neutral>=10*n&&100L*s.neutral<=45*n
      &&100L*s.muted>=45*n&&100L*s.rose>=8*n&&100L*s.rose<=30*n&&100L*s.blue<=25*n&&100L*s.green<=8*n&&100L*s.gold<=30*n
      &&100L*s.red>=10*n&&100L*s.red<=45*n&&100L*s.skin>=8*n&&100L*s.skin<=30*n&&100L*s.cyan<=20*n;
 }
 static byte[] guardBlue(int[]p,byte[]b,byte[]a){
  byte[]z=a.clone();int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,bl=c&255,old=Vision.ink(b,i);
   if(l<108&&bl-r>16&&bl-g>10&&Vision.ink(a,i)==3&&old!=3)IdealMoonlitCoverage.put(z,i,old);
  }return z;
 }
 static byte[] render(int[]p,byte[]base){
  byte[]a=IdealDaylightCoverage.render(p.clone());
  for(int j=0;j<2;j++)a=IdealAuroraCoverage.adaptiveHold(p,base,a,0,0,.9f,2);
  return guardBlue(p,base,a);
 }
 static boolean improved(int[]p,byte[]b,byte[]a){return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);}
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
