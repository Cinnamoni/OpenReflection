// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Source-defined, dark cool artwork with substantial chromatic cyan/blue.
 * Select daylight physical pigment coverage only in saturated cyan material
 * while retaining warm detail, true white highlights and the existing
 * dark/neutral structure. A failed image-level proof retains the parent. */
final class IdealNeonCyanCoverage {
 private IdealNeonCyanCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=35*n&&100L*s.dark<=60*n
    &&100L*s.cyan>=35*n&&100L*s.blue>=35*n
    &&100L*s.warm<=3*n&&100L*s.skin<=2*n;
 }
 static boolean material(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  return l>=75&&l<=235&&Cartoon.spread(r,g,b)>=45&&b-r>=45&&g-r>=5;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p);byte[]a=base.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i];if(!material(c))continue;
   int l=Quality.luma(c),old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(old==now||l>230&&old==1&&now!=1||l>170&&now==0&&old!=0
      ||l<100&&now==1&&old!=1||now==2||now==3)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]a=mask(p,base,IdealPastelPortraitCoverage.render(p.clone(),base));
  return IdealBrightCelShadowCoverage.proof(p,base,a)
    &&IdealBrightCelShadowCoverage.improves(p,base,a)
    &&IdealVioletShadowField.structurePreserved(p,base,a)?a:base;
 }
}
