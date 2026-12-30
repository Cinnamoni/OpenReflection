// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCyanPlateauCoverageCheck {
 static void check(boolean ok,String why){if(!ok)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3,n=w*h;int[]p=new int[n];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=x<w*.35?Ultra.rgb(3,13,31):x<w*.70?Ultra.rgb(15,55,80):Ultra.rgb(25,100,140);
   check(IdealCyanPlateauCoverage.accepts(IdealSamples.read(p,w,h)),"dark cyan and cobalt gate");
   byte[]base=new byte[n/2],donor=new byte[n/2];
   for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,i%5==0?0:4);IdealMoonlitCoverage.put(donor,i,4);}
   int[]blue=new int[n];Arrays.fill(blue,Ultra.rgb(25,90,142));
   check(Arrays.equals(IdealCyanPlateauCoverage.repair(blue,base,donor),base),"coherent plateau restores parent's ink distribution");
   Arrays.fill(blue,Ultra.rgb(220,220,220));
   check(Arrays.equals(IdealCyanPlateauCoverage.repair(blue,base,donor),donor),"unrelated neutral region unchanged");
   int[]shadow=p.clone(),probe=p.clone();byte[]direct=IdealCyanPlateauCoverage.choose(shadow,base);
   byte[]actual=IdealCyanPlateauCoverage.select(probe,z->base.clone());check(Arrays.equals(actual,direct),"deterministic candidate selection");
   if(Arrays.equals(base,actual))check(Arrays.equals(probe,shadow),"rejected route exact parent pixels");
   else check(IdealSnowVioletTone.blueRedBudget(shadow,base,actual)&&IdealAuroraCoverage.improved(shadow,base,actual),"complete independent proof");
   Arrays.fill(p,Ultra.rgb(220,220,220));check(!IdealCyanPlateauCoverage.accepts(IdealSamples.read(p,w,h)),"exclude plain paper");
   Arrays.fill(p,Ultra.rgb(90,40,30));check(!IdealCyanPlateauCoverage.accepts(IdealSamples.read(p,w,h)),"exclude warm dark material");
   Arrays.fill(p,Ultra.rgb(40,170,50));check(!IdealCyanPlateauCoverage.accepts(IdealSamples.read(p,w,h)),"exclude saturated green");
  }
  System.out.println("Cyan plateau source gate, coherent blue block restoration and guarded deterministic selection passed.");
 }
}
