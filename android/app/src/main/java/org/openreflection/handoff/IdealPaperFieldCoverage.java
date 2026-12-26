// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
/** Near-paper neutral fields: remove visible spurious pigment on source-flat
 * highlights while leaving colored, textured and dark details exact. */
final class IdealPaperFieldCoverage{
 private IdealPaperFieldCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=25*n&&100L*s.neutral>=35*n&&100L*s.muted>=65*n
      &&100L*s.dark>=8*n&&100L*s.dark<=40*n&&100L*s.green<=20*n;
 }
 private static int diff(int a,int b){return Math.max(Math.abs((a>>16&255)-(b>>16&255)),Math.max(Math.abs((a>>8&255)-(b>>8&255)),Math.abs((a&255)-(b&255))));}
 static byte[] render(int[]p,byte[]base){
  int w=FrameTools.width(p),h=p.length/w,rad=Math.max(1,Math.round(w*4/1200f));byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
   if(l<215||Cartoon.spread(r,g,b)>15)continue;
   int gap=Math.max(Math.max(diff(c,p[y*w+Math.max(0,x-rad)]),diff(c,p[y*w+Math.min(w-1,x+rad)])),Math.max(diff(c,p[Math.max(0,y-rad)*w+x]),diff(c,p[Math.min(h-1,y+rad)*w+x])));
   if(gap<=8){int sh=(i&1)==0?4:0;a[i/2]=(byte)((a[i/2]&~(15<<sh))|(Photo.codes[1]<<sh));}
  }}return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),candidate=render(source,base);
  if(Arrays.equals(base,candidate)||IdealMixedInkProof.rejection(source,base,candidate,false)!=null||IdealNightFloor.rejection(source,base,candidate)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
