// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealEmberWarmTargetCheck{
 static void check(boolean value,String why){if(!value)throw new AssertionError(why);}
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]source=new int[w*h];byte[]base=new byte[source.length/2],white=new byte[source.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,q=x*100/w;
    source[i]=q<30?0xffe1ad65:q<55?0xffeac1a6:q<70?0xffb74f43:q<82?0xff2c2521:0xffc6b5a8;
    IdealMoonlitCoverage.put(base,i,Quality.luma(source[i])<65?0:3);IdealMoonlitCoverage.put(white,i,1);
   }
   check(IdealEmberWarmTarget.accepts(IdealSamples.read(source,w,h)),"warm skin and gold source gate");
   int[]copy=source.clone();byte[]a=IdealEmberWarmTarget.raster(source,ideal);
   check(Arrays.equals(source,copy),"source remains unmodified");
   check(Arrays.equals(a,IdealEmberWarmTarget.raster(source.clone(),ideal)),"deterministic six-ink coverage");
   for(int i=0;i<source.length;i++){int k=Vision.ink(a,i);check(k>=0&&k<6,"valid packed ink");if(Quality.luma(source[i])<64)check(k!=1,"no white in deep warm shadows");}
   check(!IdealEmberWarmTarget.improved(source,base,white),"reject white shadow regression");
   check(!IdealEmberWarmTarget.improved(source,base,base.clone()),"unchanged candidate rejected");
   int[]pixels=source.clone();byte[]chosen=IdealEmberWarmTarget.select(pixels,p->{for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<pixels.length;i++)check(pixels[i]==Photo.palette[Vision.ink(chosen,i)],"packed and preview parity");
   Arrays.fill(source,0xff253b70);check(!IdealEmberWarmTarget.accepts(IdealSamples.read(source,w,h)),"cool scene excluded");
   Arrays.fill(source,0xffe2e2e2);check(!IdealEmberWarmTarget.accepts(IdealSamples.read(source,w,h)),"neutral paper excluded");
  }
  System.out.println("Ember warm target: source gate, immutable source, deterministic six-ink output, shadow safety and preview parity passed.");
 }
}
