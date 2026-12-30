// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBrightCelPaperCoverageCheck{
 static void check(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)
    p[y*w+x]=x<.6*w?Ultra.rgb(247,246,244):x<.8*w?Ultra.rgb(82,149,240):Ultra.rgb(235,194,100);
   check(IdealBrightCelPaperCoverage.accepts(IdealSamples.read(p,w,h)),"paper with distinct blue and gold");
   int[]src=p.clone();
   byte[]packed=new byte[p.length/2];Arrays.fill(packed,(byte)0x11);
   byte[]before=IdealMutedPaperCoverage.select(p.clone(),z->packed.clone());
   byte[]after=IdealBrightCelPaperCoverage.select(p.clone(),z->packed.clone());
   check(Arrays.equals(before,after)&&Arrays.equals(src,p),"exact existing material proof");
   Arrays.fill(p,0xfff0f0f0);check(!IdealBrightCelPaperCoverage.accepts(IdealSamples.read(p,w,h)),"plain white excluded");
   Arrays.fill(p,0xff223355);check(!IdealBrightCelPaperCoverage.accepts(IdealSamples.read(p,w,h)),"dark excluded");
   Arrays.fill(p,0xff38bb66);check(!IdealBrightCelPaperCoverage.accepts(IdealSamples.read(p,w,h)),"green field excluded");
  }
  System.out.println("Bright cel paper source gate, neutral negatives and exact material proof verified.");
 }
}
