// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Source-referred warm rose/gold pigment coverage for richly coloured
 * illustrations, with saturated cool shadows and pale material shading
 * retained from the current Quality render. */
final class IdealRoseGoldMaterialCoverage {
 private IdealRoseGoldMaterialCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<=18*n&&100L*s.bright>=24*n&&100L*s.bright<=55*n
   &&100L*s.red>=45*n&&100L*s.gold>=15*n&&100L*s.gold<=45*n
   &&100L*s.green<=5*n&&100L*s.skin<=15*n&&100L*s.blue<=15*n
   &&100L*s.rose>=15*n&&100L*s.rose<=40*n
   &&100L*s.muted>=20*n&&100L*s.muted<=50*n;
 }
 static byte[] retainMaterials(int[]p,byte[]base,byte[]donor){
  final int w=FrameTools.width(p),h=p.length/w,stride=w+1;int[]sum=new int[stride*(h+1)];byte[]out=donor.clone();
  // Integral mask preserves neighbouring shading without painting a
  // hard edge around low-chroma highlighted cloth or paper.
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int run=0;
   for(int x=0;x<w;x++){int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
    if(l>=170&&Cartoon.spread(r,g,b)<=40)run++;
    sum[(y+1)*stride+x+1]=sum[y*stride+x+1]+run;
    if(l<108&&b-r>16&&b-g>10)IdealMoonlitCoverage.put(out,i,Vision.ink(base,i));
   }
  }
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int x0=Math.max(0,x-2),x1=Math.min(w,x+3),y0=Math.max(0,y-2),y1=Math.min(h,y+3);
   if(sum[y1*stride+x1]-sum[y0*stride+x1]-sum[y1*stride+x0]+sum[y0*stride+x0]>0){
    int i=y*w+x;IdealMoonlitCoverage.put(out,i,Vision.ink(base,i));
   }
  }}
  return out;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]donor=IdealMeadowGoldCoverage.render(p,base),candidate=retainMaterials(p,base,donor);
  return IdealBrightCelShadowCoverage.proof(p,base,candidate)&&IdealBrightCelShadowCoverage.improves(p,base,candidate)?candidate:base;
 }
}
