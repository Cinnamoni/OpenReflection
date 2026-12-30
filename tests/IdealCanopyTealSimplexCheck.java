// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCanopyTealSimplexCheck {
 static void check(boolean value,String message){if(!value)throw new AssertionError(message);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3,n=w*h;int[]p=new int[n];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=x<w*.30?Ultra.rgb(25,48,45):x<w*.65?Ultra.rgb(40,95,100):x<w*.83?Ultra.rgb(65,115,60):Ultra.rgb(160,160,160);
   check(IdealCanopyTealSimplex.accepts(IdealSamples.read(p,w,h)),"mixed dark teal and green gate");
   byte[]base=new byte[n/2];for(int i=0;i<n;i++)IdealMoonlitCoverage.put(base,i,i%4==0?0:4);
   int[]warm=new int[n];Arrays.fill(warm,Ultra.rgb(180,100,60));
   check(Arrays.equals(IdealCanopyTealSimplex.render(warm,base,1.3f,.15f,0,1,10,0,8,0),base),"non-teal regions exact");
   int[]dark=new int[n];Arrays.fill(dark,Ultra.rgb(15,47,50));byte[]a=IdealCanopyTealSimplex.render(dark,base,1.3f,.15f,0,1,10,0,8,0);
   for(int i=0;i<n;i++)check(Vision.ink(a,i)!=1,"no new paper in deep shade");
   float[]weights=new float[6];IdealCanopyTealSimplex.weights(Ultra.rgb(45,105,110),1.3f,.15f,0,55,8,weights,0);
   float sum=0;for(float f:weights){check(Float.isFinite(f)&&f>=0,"valid pigment coverage");sum+=f;}check(Math.abs(sum-1)<.0001,"normalized coverage");
   int[]source=p.clone(),probe=p.clone();byte[]direct=IdealCanopyTealSimplex.choose(source,base);byte[]actual=IdealCanopyTealSimplex.select(probe,z->base.clone());
   check(Arrays.equals(actual,direct),"deterministic proof selection");
   if(Arrays.equals(base,actual))check(Arrays.equals(probe,source),"rejected route preserves parent pixels");
   else check(IdealSnowVioletTone.blueRedBudget(source,base,actual)&&IdealAuroraCoverage.improved(source,base,actual),"complete independent proof");
   Arrays.fill(p,Ultra.rgb(230,230,230));check(!IdealCanopyTealSimplex.accepts(IdealSamples.read(p,w,h)),"exclude paper");
   Arrays.fill(p,Ultra.rgb(90,40,30));check(!IdealCanopyTealSimplex.accepts(IdealSamples.read(p,w,h)),"exclude warm material");
  }
  System.out.println("Canopy teal gate, physical coverage, dark-paper guard and deterministic proof passed.");
 }
}
