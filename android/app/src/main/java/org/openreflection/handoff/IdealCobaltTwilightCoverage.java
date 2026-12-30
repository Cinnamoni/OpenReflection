// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Recover cobalt separation in very dark, cool-dominated illustrations.
 * Try the twilight diffusion, then the more conservative water-shadow
 * diffusion. Each candidate must preserve material, edges, glints and
 * pigment budgets; otherwise retain the parent's exact packed output. */
final class IdealCobaltTwilightCoverage {
 private IdealCobaltTwilightCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=75*n&&100L*s.deep>=40*n&&100L*s.cool>=60*n
   &&100L*s.bright<=8*n&&100L*s.gold<=5*n&&100L*s.green<=5*n
   &&100L*s.skin<=5*n&&100L*s.warmDark<=10*n
   &&(100L*s.blue>=10*n||100L*s.violet>=10*n||100L*s.cool>=85*n);
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static byte[] render(int[]p,byte[]b){
  Panel ideal=Skipper.ideal();if(ideal==null)return b;
  byte[]a=IdealTwilightWater.raster(p.clone(),ideal);
  if(improved(p,b,a))return a;
  a=IdealWaterShadowInk.raster(p.clone(),ideal);
  return improved(p,b,a)?a:b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]b=parent.render(pixels),a=render(source,b);
  if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
