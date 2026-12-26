// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealPaperWashCheck {
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xffacf2dd,0xffbef1d8,0xffeaf5e8,0xffffebad,0xfffff09a,0xffc0e6f1,0xffe9e9e9,0xffffffff,0xffedbddd};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[x*colors.length/w];if(mode==1)c=0xffdddddd;if(mode==2)c=Ultra.rgb((c>>16&255)/4,(c>>8&255)/4,(c&255)/4);p[y*w+x]=c;}
  return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);IdealSamples s=IdealSamples.read(p,w,h);
   require(IdealPaperWash.accepts(s),"paper wash source gate");
   require(IdealPaperWash.high(s),"high-key budget");
   require(!IdealPaperWash.accepts(IdealSamples.read(fixture(w,1),w,h)),"neutral exclusion");
   require(!IdealPaperWash.accepts(IdealSamples.read(fixture(w,2),w,h)),"dark exclusion");
   for(boolean high:new boolean[]{false,true}){
    int[]render=p.clone();byte[]raw=IdealPaperWash.raster(render,high);
    require(Arrays.equals(raw,IdealPaperWash.raster(p.clone(),high)),"deterministic");
    for(int i=0;i<p.length;i++)require(render[i]==Photo.palette[Vision.ink(raw,i)],"packed preview");
    int[]black=p.clone();Arrays.fill(black,0xff303030);byte[]b=IdealPaperWash.raster(black,high);
    for(int i=0;i<black.length;i++)require(Vision.ink(b,i)!=1,"deep shadow white");
    int[]white=p.clone();Arrays.fill(white,0xfffafafa);byte[]a=IdealPaperWash.raster(white,high);
    for(int i=0;i<white.length;i++)require(Vision.ink(a,i)==1,"paper white");
    int[]skin=p.clone();Arrays.fill(skin,0xffc9a79a);byte[]k=IdealPaperWash.raster(skin,high);
    for(int i=0;i<skin.length;i++){int ink=Vision.ink(k,i);require(ink!=4&&ink!=5,"skin ink guard");}
    require(IdealPaperWash.rejection(p,raw,a)!=null,"washed output rejected");
   }
  }
  System.out.println("Paper wash source gate, two brightness budgets, deterministic packed output, paper/skin/deep-shadow guards and proof fallback passed.");
 }
}
