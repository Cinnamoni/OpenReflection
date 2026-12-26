// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Physical pigment coverage for violet-heavy prepared images. Alter
 * only source-local blue/violet material, preserve warm sunrise, and
 * test every candidate against the complete previous rendering path. */
final class IdealVioletCoverage {
 private IdealVioletCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;
  long n=s.n;
  return 100L*s.violet>=30*n&&100L*s.blue>=30*n&&100L*s.dark<=72*n
      &&100L*s.bright<=35*n&&100L*s.gold<=15*n&&100L*s.skin<=8*n;
 }
 private static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 private static void put(byte[]a,int i,int k){
  int shift=(i&1)==0?4:0;
  a[i/2]=(byte)((a[i/2]&~(15<<shift))|(Photo.codes[k]<<shift));
 }
 static byte[] compose(int[]p,byte[]base,byte[]candidate){
  int w=FrameTools.width(p),h=p.length/w;byte[]out=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),ink=Vision.ink(candidate,i);
   float blue=ramp((b-r+7)/8f)*ramp((b-g-6)/8f);
   float violet=ramp((r-g-1)/8f)*ramp((b-g-5)/8f)*ramp((b-r+7)/8f);
   float rank=(IdealMintGrain.blueNoiseThreshold(x+17,y+31)+1)*.5f;
   if(rank<Math.max(blue,violet))put(out,i,ink);
   if(l<90&&Vision.ink(out,i)==1)put(out,i,ink==1?0:ink);
  }}return out;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  // Prefer controlled, flat-region jitter to break directional grain.
  // Only try the original lower-jitter mixture if this version fails.
  for(boolean adaptive:new boolean[]{true,false}){
   byte[]raw=adaptive?IdealMixedInk.rasterVioletSky(source.clone()):IdealMixedInk.raster(source.clone());
   byte[]candidate=compose(source,baseline,raw);
   if(IdealMixedInkProof.rejection(source,baseline,candidate,false)==null){
    for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
    return candidate;
   }
  }
  return baseline;
 }
}
