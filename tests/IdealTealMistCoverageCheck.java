// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealTealMistCoverageCheck{
 static void check(boolean v,String why){if(!v)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2],bad=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,q=x*100/w;p[i]=q<27?0xff405d64:q<51?0xff395164:q<64?0xffd6b9b2:q<82?0xffeeeeeb:q<92?0xffb39871:0xff343436;
    IdealMoonlitCoverage.put(b,i,Quality.luma(p[i])<70?0:3);IdealMoonlitCoverage.put(bad,i,1);}
   check(IdealTealMistCoverage.accepts(IdealSamples.read(p,w,h)),"mixed cyan and muted portrait gate");
   check(!IdealTealMistCoverage.improved(p,b,bad),"reject incompatible whites");
   check(!IdealTealMistCoverage.improved(p,b,b.clone()),"unchanged fallback");
   byte[]a=IdealTealMistCoverage.render(p,b),a2=IdealTealMistCoverage.render(p.clone(),b);check(Arrays.equals(a,a2),"deterministic local coverage");
   for(int i=0;i<p.length;i++){int ink=Vision.ink(a,i);check(ink>=0&&ink<6,"six-ink output");int c=p[i],r=c>>16&255,g=c>>8&255,bl=c&255;if(r>g+5&&r>bl+5)check(ink==Vision.ink(b,i),"warm material retained");if(Quality.luma(c)<64)check(ink!=1,"no dark white");}
   int[]src=p.clone();byte[]chosen=IdealTealMistCoverage.select(src,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(b,i)];return b;});
   for(int i=0;i<src.length;i++)check(src[i]==Photo.palette[Vision.ink(chosen,i)],"selected preview packed parity");
   Arrays.fill(p,0xff13213b);check(!IdealTealMistCoverage.accepts(IdealSamples.read(p,w,h)),"blue night excluded");
   Arrays.fill(p,0xffd8a2a1);check(!IdealTealMistCoverage.accepts(IdealSamples.read(p,w,h)),"warm portrait excluded");
  }System.out.println("Teal mist source gate, warm protection, dark white guard, packed parity passed.");
 }
}
