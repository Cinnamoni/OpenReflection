// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealFestiveTealCoverageCheck{
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];int[]colors={0xff267a5e,0xff267a5e,0xff31835e,0xff2b8881,0xffdb453f,0xfff5d98a,0xffa74651,0xfff5e1bd,0xff50423a,0xff313131};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=colors[x*colors.length/w];
   require(IdealFestiveTealCoverage.accepts(IdealSamples.read(p,w,h)),"saturated festive gate");
   int[]neg=p.clone();Arrays.fill(neg,0xff828282);require(!IdealFestiveTealCoverage.accepts(IdealSamples.read(neg,w,h)),"neutral exclusion");
   byte[]base=IdealDaylightCoverage.render(p.clone()),a=IdealFestiveTealCoverage.render(p,base),b=IdealFestiveTealCoverage.render(p,base);
   require(Arrays.equals(a,b),"deterministic");IdealFestiveTealCoverage.holdShadows(p,base,a);
   for(int i=0;i<p.length;i++){int f=IdealMixedInkProof.family(p[i]);if(f==0||f==1||f==6)require(Vision.ink(a,i)==Vision.ink(base,i),"material hold");}
   int[]q=p.clone();byte[]chosen=IdealFestiveTealCoverage.select(q,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(chosen,i)],"preview exact");
  }
  System.out.println("Festive teal gate, deterministic hue coverage and material hold verified.");
 }
}
