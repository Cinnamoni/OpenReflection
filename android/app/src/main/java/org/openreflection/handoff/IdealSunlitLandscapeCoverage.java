// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Warm sunlit landscapes: an independent six-pigment radiance solution
 * with the previous tonal structure retained below the shadow floor.
 * Reject incompatible hue, material, grain and structure changes. */
final class IdealSunlitLandscapeCoverage{
 private IdealSunlitLandscapeCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=5*n&&100L*s.dark<=45*n&&100L*s.bright>=10*n&&100L*s.bright<=65*n
   &&100L*s.gold>=15*n&&100L*s.gold<=75*n&&100L*s.warmDark>=12*n&&100L*s.warmDark<=65*n
   &&100L*s.skin<=20*n&&100L*s.red<=35*n&&100L*s.blue<=12*n&&100L*s.cyan<=15*n;
 }
 static byte[] render(int[]p,byte[]b){
  byte[]a=IdealLanternRadiance.raster(p.clone(),Skipper.ideal());int w=FrameTools.width(p),h=p.length/w;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x;if(Quality.luma(p[i])<78)IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }}
  return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
