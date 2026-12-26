// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCandleCelCoverageCheck{
 static void require(boolean ok,String why){if(!ok)throw new AssertionError(why);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xff151515,0xff29130b,0xff3a1009,0xff32180d,0xff341000,0xff171717,0xff853a20,0xffa27837,0xff28221e,0xff3d2418};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=colors[x*colors.length/w];
  require(IdealCandleCelCoverage.accepts(IdealSamples.read(p,w,h)),"warm low-key gate");
  int[]neg=p.clone();Arrays.fill(neg,0xffe0b080);require(!IdealCandleCelCoverage.accepts(IdealSamples.read(neg,w,h)),"warm daylight excluded");
  Arrays.fill(neg,0xff09101b);require(!IdealCandleCelCoverage.accepts(IdealSamples.read(neg,w,h)),"no warm light excluded");
  byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));byte[]physical=base.clone();Arrays.fill(physical,(byte)((Photo.codes[1]<<4)|Photo.codes[1]));
  byte[]a=IdealCandleCelCoverage.guard(p,base,physical),b=IdealCandleCelCoverage.guard(p,base,physical);require(Arrays.equals(a,b),"deterministic neutral shadow hold");
  for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)require(Vision.ink(a,i)!=1,"no deep white");
  int[]q=p.clone();byte[]z=IdealCandleCelCoverage.select(q,v->{Arrays.fill(v,Photo.palette[0]);return base;});for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(z,i)],"preview packed");
 }System.out.println("Candle cel source gate, deterministic shadow guard, no deep whites and preview consistency verified.");}
}
