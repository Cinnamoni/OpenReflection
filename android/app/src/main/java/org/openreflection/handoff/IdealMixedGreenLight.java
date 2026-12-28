// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Mixed green/cyan illumination with real gold material. Reuse the proven
 * source-local green-wash coverage without extending the original pale
 * paper gate. Keep the parent if material or blue-gradient proof fails. */
final class IdealMixedGreenLight {
 private IdealMixedGreenLight(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.cyan>=20*n&&100L*s.green>=12*n&&100L*s.blue>=15*n&&100L*s.gold>=2*n
    &&100L*s.dark<=35*n&&100L*s.bright<=40*n;
 }
 static boolean improved(int[]source,byte[]base,byte[]a){
  if(!IdealGreenWashCoverage.improved(source,base,a)||!IdealBlueShadowGradient.structurePreserved(source,base,a))return false;
  int w=FrameTools.width(source),h=source.length/w,b=IdealLuminousGlass.glints(source,base,w,h),z=IdealLuminousGlass.glints(source,a,w,h);
  return b-z<=Math.max(10,100*source.length/1920000f)+.015f*b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=IdealGreenWashCoverage.raster(source,base);
  if(!improved(source,base,a))return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
