// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWarmArmorProofCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 static int[] fixture(int w,boolean rotate){
  int h=w*4/3;int[]p=new int[w*h];int[]colors={0xff3a3326,0xff504332,0xff63513a,0xff796343,0xff966841,0xffbe814b,0xffcf9c5e,0xffe6b576,0xfff4d29d,0xffa98b6b,0xff6c8398,0xff7e8a95,0xffd9af8d,0xffca9985,0xffedcdaf,0xff7d675c};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[rotate?y*colors.length/h:x*colors.length/w];p[y*w+x]=c;}return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();
  for(int w:new int[]{120,300,600,1200})for(boolean rotate:new boolean[]{false,true}){
   int h=w*4/3;int[]p=fixture(w,rotate);Panel map=ideal.prepareForRaster(p.length);
   int[]a=p.clone(),b=p.clone();byte[]a0=IdealGoldenStone.raster(a,map),a1=IdealGoldenStone.raster(b,map);require(Arrays.equals(a0,a1),"deterministic original golden renderer");
   a=p.clone();b=p.clone();byte[]gold=IdealGoldenStone.refined(a,map);require(Arrays.equals(gold,IdealGoldenStone.refined(b,map)),"deterministic guarded golden renderer");
   for(int i=0;i<a.length;i++)require(a[i]==Photo.palette[Vision.ink(gold,i)],"gold packed display alignment");
   for(int route:new int[]{1,2,3}){a=p.clone();b=p.clone();byte[]old=IdealSunset.raster(a,map,true,route),now=IdealSunset.refined(b,map,true,route,false);if(route!=3)require(Arrays.equals(old,now),"non-amber sunset untouched");else require(Arrays.equals(now,IdealSunset.refined(p.clone(),map,true,route,false)),"deterministic guarded sunset");for(int i=0;i<b.length;i++)require(b[i]==Photo.palette[Vision.ink(now,i)],"sunset packed display alignment");}
   int[]skin=p.clone();Arrays.fill(skin,0xffd6aa90);require(IdealWarmArmorProof.family(skin[0])==12,"skin has independent proof family");
   int[]warm=p.clone();Arrays.fill(warm,0xff60503a);byte[]blue=new byte[p.length/2];Arrays.fill(blue,(byte)(Photo.codes[4]*17));require(IdealWarmArmorProof.warmBlueFraction(warm,blue)==1,"warm blue burden ratio");
   byte[]black=new byte[p.length/2],white=new byte[p.length/2];Arrays.fill(black,(byte)(Photo.codes[0]*17));Arrays.fill(white,(byte)(Photo.codes[1]*17));require(IdealWarmArmorProof.choose(p,black,white)==black,"reject destructive white fallback");
  }
  System.out.println("Warm armor guarded routes, unchanged other sunset variants, skin proof and deterministic packed output passed.");
 }
}
