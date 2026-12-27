// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealGreenWashCoverageCheck {
 static void check(boolean value,String why){if(!value)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],bad=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,q=x*100/w;
    p[i]=q<42?0xffe9e8cb:q<57?0xffd8e8d0:q<79?0xff8db470:q<89?0xffddb56b:q<95?0xff6b6e4a:0xff292d20;
    IdealMoonlitCoverage.put(base,i,Quality.luma(p[i])>175?1:0);
    IdealMoonlitCoverage.put(bad,i,0);
   }
   check(IdealGreenWashCoverage.accepts(IdealSamples.read(p,w,h)),"pale green and gold wash gate");
   check(!IdealGreenWashCoverage.improved(p,base,bad),"bright black flecks rejected");
   check(!IdealGreenWashCoverage.improved(p,base,base.clone()),"unchanged candidate rejected");
   byte[]a=IdealGreenWashCoverage.raster(p,base),b=IdealGreenWashCoverage.raster(p,base);
   check(Arrays.equals(a,b),"deterministic packed native inks");
   for(int i=0;i<p.length;i++){
    int k=Vision.ink(a,i);check(k>=0&&k<6,"six native inks");
    if(Quality.luma(p[i])<64)check(k==Vision.ink(base,i),"deep dark anchor unchanged");
   }
   int[]s=p.clone();byte[]raw=IdealGreenWashCoverage.select(s,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<s.length;i++)check(s[i]==Photo.palette[Vision.ink(raw,i)],"pixel buffer matches packed result");
   Arrays.fill(p,0xff14283b);check(!IdealGreenWashCoverage.accepts(IdealSamples.read(p,w,h)),"night excluded");
   Arrays.fill(p,0xfff9e0bd);check(!IdealGreenWashCoverage.accepts(IdealSamples.read(p,w,h)),"unrelated warm portrait excluded");
  }
  System.out.println("Green wash gate, six-ink determinism, deep shadow anchor and proof fallback passed.");
 }
}
