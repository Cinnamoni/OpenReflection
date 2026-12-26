// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealLanternFloorCoverageCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];
   int[]colors={0xff000000,0xff101010,0xff181818,0xff202020,0xff111416,0xff171b20,0xff28180c,0xff352515,0xff0c1825,0xffa0875a};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=colors[x*colors.length/w];
   require(IdealLanternFloorCoverage.accepts(IdealSamples.read(p,w,h)),"warm/cool night gate");
   int[]negative=p.clone();Arrays.fill(negative,0xff14283c);require(!IdealLanternFloorCoverage.accepts(IdealSamples.read(negative,w,h)),"no warm light exclusion");
   Arrays.fill(negative,0xffe2b889);require(!IdealLanternFloorCoverage.accepts(IdealSamples.read(negative,w,h)),"daylight exclusion");
   byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   byte[]a=IdealLanternFloorCoverage.render(p,base),b=IdealLanternFloorCoverage.render(p,base);require(Arrays.equals(a,b),"deterministic pigment coverage");
   for(int i=0;i<p.length;i++)if(p[i]==0xff000000||p[i]==0xff101010||p[i]==0xff181818)require(Vision.ink(a,i)==0,"deep neutral held");
   int[]q=p.clone();byte[]z=IdealLanternFloorCoverage.select(q,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(a,i)];return a;});
   require(Arrays.equals(a,z),"identical parent remains exact");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(z,i)],"preview packed");
  }
  System.out.println("Lantern floor gate, deterministic physical pigments and exact neutral fallback verified.");
 }
}
