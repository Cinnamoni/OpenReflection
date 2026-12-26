// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSilverIceCoverageCheck{
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];int[]colors={0xffb9afbb,0xffbbc7d5,0xff8aa3b3,0xff8499b0,0xffc0a99f,0xffeee9dc,0xffaaa6a1,0xffaaa4b5,0xffdddce3,0xff9dadc3};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=colors[x*colors.length/w];
   require(IdealSilverIceCoverage.accepts(IdealSamples.read(p,w,h)),"muted mixed-light gate");
   int[]neg=p.clone();Arrays.fill(neg,0xff759f67);require(!IdealSilverIceCoverage.accepts(IdealSamples.read(neg,w,h)),"green exclusion");
   byte[]base=IdealDaylightCoverage.render(p.clone()),a=IdealSilverIceCoverage.render(p,base),b=IdealSilverIceCoverage.render(p,base);
   require(Arrays.equals(a,b),"deterministic coverage");
   for(int i=0;i<p.length;i++)if(IdealMixedInkProof.family(p[i])==13)require(Vision.ink(a,i)==Vision.ink(base,i),"unsupported family hold");
   int[]q=p.clone();byte[]chosen=IdealSilverIceCoverage.select(q,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(chosen,i)],"preview exact");
  }
  System.out.println("Silver ice gate, deterministic coverage and family preservation verified.");
 }
}
