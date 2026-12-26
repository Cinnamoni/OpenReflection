// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWarmBlueDayCoverageCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];
   int[]colors={0xffdcb39f,0xffdcb39f,0xfff3bc77,0xffe29c69,0xffe29c69,0xffbfe6f4,0xff7096cd,0xffa7c6e0,0xffaa9b90,0xff887e71};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=colors[x*colors.length/w];
   require(IdealWarmBlueDayCoverage.accepts(IdealSamples.read(p,w,h)),"mixed blue warm daylight gate");
   int[]negative=p.clone();Arrays.fill(negative,0xff78ac79);require(!IdealWarmBlueDayCoverage.accepts(IdealSamples.read(negative,w,h)),"green exclusion");
   byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   byte[]a=IdealWarmBlueDayCoverage.render(p,base),b=IdealWarmBlueDayCoverage.render(p,base);require(Arrays.equals(a,b),"deterministic pigment coverage");
   int[]dark=p.clone();for(int y=0;y<h;y++)for(int x=0;x<w/8;x++)dark[y*w+x]=0xff55585d;byte[]held=IdealWarmBlueDayCoverage.render(dark,base);for(int y=0;y<h;y++)for(int x=0;x<w/8;x++)require(Vision.ink(held,y*w+x)==0,"neutral dark parent held");
   int[]q=p.clone();byte[]z=IdealWarmBlueDayCoverage.select(q,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(a,i)];return a;});
   require(Arrays.equals(a,z),"identical parent remains exact");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(z,i)],"preview packed");
  }
  System.out.println("Warm blue daylight source gate, deterministic physical pigments and exact fallback verified.");
 }
}
