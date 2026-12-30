// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealLuminousVioletMaterialCoverageCheck {
 static void check(boolean ok,String message){if(!ok)throw new AssertionError(message);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3,n=w*h;int[]p=new int[n];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=x<w*.40?Ultra.rgb(220,201,225):x<w*.75?Ultra.rgb(185,205,235):Ultra.rgb(210,210,210);
   check(IdealLuminousVioletMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"bright lavender, rose and blue source gate");
   byte[]base=new byte[n/2],donor=new byte[n/2];
   for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,i%5==0?0:1);IdealMoonlitCoverage.put(donor,i,3);}
   int[]material=new int[n];Arrays.fill(material,Ultra.rgb(80,80,90));
   check(Arrays.equals(IdealLuminousVioletMaterialCoverage.preserve(material,base,donor,9,25,2,0,0,0),base),"coherent dark shadow preservation");
   Arrays.fill(material,Ultra.rgb(205,150,220));
   check(Arrays.equals(IdealLuminousVioletMaterialCoverage.preserve(material,base,donor,9,50,0,1,1<<8,0),base),"coherent measured violet family preservation");
   Arrays.fill(material,Ultra.rgb(200,200,200));
   check(Arrays.equals(IdealLuminousVioletMaterialCoverage.preserve(material,base,donor,9,60,0,2,0,0),base),"neutral structure preservation");
   Arrays.fill(material,Ultra.rgb(205,150,220));
   check(Arrays.equals(IdealLuminousVioletMaterialCoverage.preserve(material,base,donor,9,60,0,2,0,0),donor),"unrelated violet material retained");
   int[]shadow=p.clone(),probe=p.clone();byte[]direct=IdealLuminousVioletMaterialCoverage.choose(shadow,base);
   byte[]actual=IdealLuminousVioletMaterialCoverage.select(probe,z->base.clone());check(Arrays.equals(actual,direct),"deterministic proof selection");
   if(Arrays.equals(base,actual))check(Arrays.equals(probe,shadow),"rejected route exact parent pixels");
   else check(IdealSnowVioletTone.blueRedBudget(shadow,base,actual)&&IdealAuroraCoverage.improved(shadow,base,actual),"complete independent proof");
   Arrays.fill(p,Ultra.rgb(220,220,220));check(!IdealLuminousVioletMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"exclude plain paper");
   Arrays.fill(p,Ultra.rgb(90,40,30));check(!IdealLuminousVioletMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"exclude dark material");
   Arrays.fill(p,Ultra.rgb(40,170,50));check(!IdealLuminousVioletMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"exclude green");
  }
  System.out.println("Luminous violet material gate, coherent adaptive proof restoration and deterministic selection passed.");
 }
}
