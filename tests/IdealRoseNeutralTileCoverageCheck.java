// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealRoseNeutralTileCoverageCheck {
 static void check(boolean ok,String why){if(!ok)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3,n=w*h;int[]p=new int[n];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=x<w*.20?Ultra.rgb(200,200,200):x<w*.55?Ultra.rgb(240,190,208):Ultra.rgb(206,95,138);
   check(IdealRoseNeutralTileCoverage.accepts(IdealSamples.read(p,w,h)),"rose-heavy bright muted gate");
   byte[]base=new byte[n/2],donor=new byte[n/2];
   for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,i%5==0?0:1);IdealMoonlitCoverage.put(donor,i,3);}
   int[]neutral=new int[n];Arrays.fill(neutral,Ultra.rgb(180,180,180));
   check(Arrays.equals(IdealRoseNeutralTileCoverage.preserve(neutral,base,donor),base),"coherent neutral texture preserved");
   Arrays.fill(neutral,Ultra.rgb(220,100,150));
   check(Arrays.equals(IdealRoseNeutralTileCoverage.preserve(neutral,base,donor),donor),"rose donor remains in chromatic material");
   int[]shadow=p.clone(),probe=p.clone();byte[]direct=IdealRoseNeutralTileCoverage.choose(shadow,base);
   byte[]actual=IdealRoseNeutralTileCoverage.select(probe,z->base.clone());check(Arrays.equals(actual,direct),"deterministic selection");
   if(Arrays.equals(base,actual))check(Arrays.equals(probe,shadow),"rejected route exact parent pixels");
   else check(IdealSnowVioletTone.blueRedBudget(shadow,base,actual)&&IdealAuroraCoverage.improved(shadow,base,actual),"complete proof");
   Arrays.fill(p,Ultra.rgb(220,220,220));check(!IdealRoseNeutralTileCoverage.accepts(IdealSamples.read(p,w,h)),"exclude plain paper");
   Arrays.fill(p,Ultra.rgb(90,40,30));check(!IdealRoseNeutralTileCoverage.accepts(IdealSamples.read(p,w,h)),"exclude warm dark");
   Arrays.fill(p,Ultra.rgb(40,170,50));check(!IdealRoseNeutralTileCoverage.accepts(IdealSamples.read(p,w,h)),"exclude green");
  }
  System.out.println("Rose neutral gate, coherent neutral texture preservation and deterministic guarded selection passed.");
 }
}
