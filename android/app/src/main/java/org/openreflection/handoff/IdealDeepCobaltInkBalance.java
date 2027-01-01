// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** In very dark, cool-dominated illustrations, misplaced warm pigment
 * contrasts strongly against the blue-black scene. Exchange only compatible
 * source-local ink, keeping the parent if the full material proof rejects it. */
final class IdealDeepCobaltInkBalance {
 private IdealDeepCobaltInkBalance(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=85*n&&100L*s.deep>=70*n&&100L*s.cool>=70*n
    &&100L*s.bright<=5*n&&100L*s.warmDark<=5*n&&100L*s.gold<=2*n
    &&100L*s.green<=3*n&&100L*s.skin<=3*n;
 }
 static byte[] render(int[]p,byte[]base){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(base,i);
   if(l>=60||b-r<8||b-g<4)continue;
   float f=IdealCyanMaterial.ramp((b-r-8)/16f)*IdealCyanMaterial.ramp((b-g-4)/12f);
   float q=(IdealMintGrain.blueNoiseThreshold(x+13,y+29)+1)*.5f;
   if(q>=f)continue;int d=k;
   if(k==3)d=l<12?0:4;
   else if(k==5)d=4;
   else if(k==2)d=0;
   else if(k==1)d=b-r>30?4:0;
   if(d!=k)IdealMoonlitCoverage.put(a,i,d);
  }}return a;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]a=render(p,base);
  if(IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a))return a;
  // Where exchanging existing dots would harm detail, test the existing
  // continuous twilight ink proposal under the same complete safeguards.
  a=IdealCobaltTwilightCoverage.render(p,base);
  return a!=base&&IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
