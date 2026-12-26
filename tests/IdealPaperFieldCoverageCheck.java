// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealPaperFieldCoverageCheck{
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=x<w*3/5?0xffdbe1e1:x<w*4/5?0xff3a3431:0xff9b744b;
   require(IdealPaperFieldCoverage.accepts(IdealSamples.read(p,w,h)),"paper field gate");
   int[]negative=p.clone();Arrays.fill(negative,0xffe0e0e0);require(!IdealPaperFieldCoverage.accepts(IdealSamples.read(negative,w,h)),"no dark content exclusion");
   byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[2]<<4)|Photo.codes[2]));
   byte[]r=IdealPaperFieldCoverage.render(p,base);require(Arrays.equals(r,IdealPaperFieldCoverage.render(p,base)),"deterministic");
   require(Vision.ink(r,0)==1&&Vision.ink(r,w/4)==1,"flat including boundary");
   require(Vision.ink(r,w*3/5-1)==2,"edge retained");
   for(int y=0;y<h;y++)for(int x=w*3/5;x<w;x++)require(Vision.ink(r,y*w+x)==Vision.ink(base,y*w+x),"non-paper untouched");
   int[]q=p.clone();byte[]z=IdealPaperFieldCoverage.select(q,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(z,i)],"preview packed");
  }
  System.out.println("Paper field gate, deterministic neutral white, intact edges and dark material, packed preview verified.");
 }
}
