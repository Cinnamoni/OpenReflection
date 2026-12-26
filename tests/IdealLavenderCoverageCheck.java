// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealLavenderCoverageCheck{
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];int[]c={0xff34273e,0xff734b91,0xff965ac1,0xff6bace9,0xff48adc2,0xff93a9ed,0xfff1f2ec,0xfff7e0db,0xffc4bbdd,0xff9b81c5};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=c[x*c.length/w];
   require(IdealLavenderCoverage.accepts(IdealSamples.read(p,w,h)),"violet daylight gate");
   int[]neg=p.clone();Arrays.fill(neg,0xff759f97);
   require(!IdealLavenderCoverage.accepts(IdealSamples.read(neg,w,h)),"green exclusion");
   byte[]base=IdealDaylightCoverage.render(p.clone()),a=IdealLavenderCoverage.render(p,base),b=IdealLavenderCoverage.render(p,base);
   require(Arrays.equals(a,b),"deterministic");
   for(int i=0;i<p.length;i++){int l=Quality.luma(p[i]);if(l<=90)require(Vision.ink(a,i)==Vision.ink(base,i),"shadow hold");if(l>180&&Vision.ink(base,i)!=0)require(Vision.ink(a,i)!=0,"bright black guard");}
   int[]q=p.clone();byte[]chosen=IdealLavenderCoverage.select(q,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(base,i)];return base;});for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(chosen,i)],"preview exact");
  }
  System.out.println("Lavender source gate, deterministic coverage and detail guards verified.");
 }
}
