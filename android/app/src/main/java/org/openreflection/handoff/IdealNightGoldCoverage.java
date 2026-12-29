// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Gold illumination in dark, largely muted scenes. Use the independent
 * shadow-aware six-pigment coverage donor in chromatic material only;
 * preserve the exact parent dither phase in neutral shadows. Reject all
 * candidates with material, hue, speck, or shadow structure regressions. */
final class IdealNightGoldCoverage{
 private IdealNightGoldCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=40*n&&100L*s.dark<=85*n&&100L*s.bright<=12*n
   &&100L*s.gold>=8*n&&100L*s.gold<=40*n&&100L*s.red>=8*n&&100L*s.red<=55*n
   &&100L*s.warmDark>=20*n&&100L*s.warmDark<=80*n&&100L*s.muted>=30*n
   &&100L*s.skin<=12*n&&100L*s.blue<=12*n&&100L*s.cyan<=8*n;
 }
 static byte[] preserve(int[]p,byte[]b,byte[]d){
  byte[]a=d.clone();int w=FrameTools.width(p),h=p.length/w;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,k=c&255;
   // The donor keeps the saturated amber/red/blue mixtures, but is not
   // allowed to alter the low-chroma grain and local luminance structure.
   if(Cartoon.spread(r,g,k)<=22)IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }}return a;
 }
 static byte[] render(int[]p,byte[]b){
  int radius=Math.max(1,Math.round(FrameTools.width(p)*12/1200f));
  int[]adjusted=IdealNeonShadowCoverage.adjust(p,b,radius,.8f,0,95,.3f);
  byte[]d=IdealJadePortraitCoverage.render(adjusted,.93f,.3f,.15f,.9f,.8f,.1f,.35f,true);
  return preserve(p,b,d);
 }
 static boolean improved(int[]p,byte[]b,byte[]a){return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);}
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
