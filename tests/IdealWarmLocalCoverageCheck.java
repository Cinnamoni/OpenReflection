// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWarmLocalCoverageCheck {
 static void check(boolean x,String reason){if(!x)throw new AssertionError(reason);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3,n=w*h;
   int[]p=new int[n];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)
    p[y*w+x]=x<.32*w?Ultra.rgb(240,208,125):x<.50*w?Ultra.rgb(150,65,40):x<.65*w?Ultra.rgb(83,57,30):Ultra.rgb(240,239,235);
   check(IdealWarmLocalCoverage.accepts(IdealSamples.read(p,w,h)),"warm daylight");
   byte[]parent=new byte[n/2],donor=new byte[n/2];
   Arrays.fill(parent,(byte)0x00);Arrays.fill(donor,(byte)0x11);
   int[]white=new int[n];Arrays.fill(white,Studio.PAPER[1]);
   check(Arrays.equals(IdealWarmLocalCoverage.blend(white,parent,donor,7),donor),"local error improved");
   check(Arrays.equals(IdealWarmLocalCoverage.blend(white,donor,parent,7),donor),"local error worsens: hold parent");
   int[]src=p.clone(),probe=p.clone();byte[]direct=IdealWarmLocalCoverage.choose(src,parent);
   byte[]actual=IdealWarmLocalCoverage.select(probe,z->parent.clone());
   check(Arrays.equals(direct,actual),"deterministic parent choice");
   if(Arrays.equals(actual,parent))check(Arrays.equals(src,probe),"rejected parent pixels exact");
   else check(IdealSnowVioletTone.blueRedBudget(src,parent,actual)&&IdealAuroraCoverage.improved(src,parent,actual),"complete proof");
   Arrays.fill(p,0xfff0f0f0);check(!IdealWarmLocalCoverage.accepts(IdealSamples.read(p,w,h)),"plain paper");
   Arrays.fill(p,0xff223355);check(!IdealWarmLocalCoverage.accepts(IdealSamples.read(p,w,h)),"dark blue");
   Arrays.fill(p,0xff38bb66);check(!IdealWarmLocalCoverage.accepts(IdealSamples.read(p,w,h)),"green");
  }
  System.out.println("Warm local material gate, selection and exact parent proof verified.");
 }
}
