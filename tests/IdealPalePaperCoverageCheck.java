// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealPalePaperCoverageCheck{
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];int[]colors={0xfff5f4f5,0xffeeeef0,0xffe8e7e9,0xffe3e0ef,0xffe5d9ed,0xffe6d7e4,0xffe4e5ef,0xffeaf1f4,0xfff3f0f2,0xffe7e4e2};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=mode==0?colors[x*colors.length/w]:mode==1?0xff202030:0xffe8b660;
  return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealPalePaperCoverage.accepts(IdealSamples.read(p,w,h)),"pale pastel source gate");
   require(!IdealPalePaperCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"dark exclusion");
   require(!IdealPalePaperCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"warm gold exclusion");
   byte[]raw=IdealPaperWash.raster(p.clone(),false);
   require(Arrays.equals(raw,IdealPaperWash.raster(p.clone(),false)),"deterministic paper coverage");
   byte[]base=new byte[raw.length],bad=new byte[raw.length];
   Arrays.fill(p,0xfff3f3f3);
   Arrays.fill(base,(byte)((Photo.codes[1]<<4)|Photo.codes[1]));Arrays.fill(bad,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   require(Arrays.equals(base,IdealPalePaperCoverage.paperGuard(p,base,bad,1)),"bright paper black guard");
   Arrays.fill(p,0xffdce3e6);Arrays.fill(bad,(byte)((Photo.codes[2]<<4)|Photo.codes[2]));
   require(Arrays.equals(base,IdealPalePaperCoverage.paperGuard(p,base,bad,1)),"neutral paper yellow guard");
   int[]q=fixture(w,0);Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   byte[]selected=IdealPalePaperCoverage.select(q,z->{Arrays.fill(z,Photo.palette[0]);return base;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Pale paper source gate, physical coverage, paper speck guards and packed preview verified.");
 }
}
