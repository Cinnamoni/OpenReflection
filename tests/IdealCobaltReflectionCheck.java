// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCobaltReflectionCheck{
 static void check(boolean c,String m){if(!c)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300,1200}){int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,q=x*100/w;p[i]=q<25?0xff122266:q<65?0xff3564d0:q<80?0xff82c1e4:0xffededdf;IdealMoonlitCoverage.put(base,i,0);}
   check(IdealCobaltReflection.accepts(IdealSamples.read(p,w,h)),"cobalt daylight gate");
   byte[]a=IdealCobaltReflection.render(p,base),b=IdealCobaltReflection.render(p,base);check(Arrays.equals(a,b),"deterministic packed render");
   for(int i=0;i<p.length;i++)check(Vision.ink(a,i)>=0&&Vision.ink(a,i)<6,"six pigments");
   int[]ng=p.clone();Arrays.fill(ng,0xfff4ddaa);check(!IdealCobaltReflection.accepts(IdealSamples.read(ng,w,h)),"warm paper rejected");
   byte[]flat=base.clone();for(int i=0;i<p.length;i++)IdealMoonlitCoverage.put(flat,i,4);
   check(!IdealCobaltReflection.gradientSafe(p,a,flat),"flat blue rejected");
  }System.out.println("Cobalt reflection gate, palette, repeatability and gradient proof passed.");
 }
}
