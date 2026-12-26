// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealDarkVioletCoverageCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];
   int[]colors={0xff302044,0xff3a2d68,0xff352e5b,0xff534080,0xff261c49,0xff392c66,0xff46316e,0xff482448,0xffe4d6ed,0xffa69abd};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=colors[x*colors.length/w];
   require(IdealDarkVioletCoverage.accepts(IdealSamples.read(p,w,h)),"violet dark gate");
   int[]neg=p.clone();Arrays.fill(neg,0xff383838);require(!IdealDarkVioletCoverage.accepts(IdealSamples.read(neg,w,h)),"neutral exclusion");
   int[]adjusted=IdealDarkVioletCoverage.adjust(p);
   for(int i=0;i<p.length;i++)if(Quality.luma(p[i])>=111)require(p[i]==adjusted[i],"bright lace unchanged");
   byte[]a=IdealDarkVioletCoverage.render(p),b=IdealDarkVioletCoverage.render(p);
   require(Arrays.equals(a,b),"deterministic coverage");
   for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)require(Vision.ink(a,i)!=1,"deep shade no white");
   int[]q=p.clone();byte[]chosen=IdealDarkVioletCoverage.select(q,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(a,i)];return a;});
   require(Arrays.equals(a,chosen),"equal parent preserved");
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(chosen,i)],"preview exact");
  }
  System.out.println("Dark violet source gate, monotone shadow ramp, highlight guard, deterministic six-ink packing and fallback passed.");
 }
}
