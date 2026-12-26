// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMoonlitCoverageCheck{
 static void require(boolean ok,String message){if(!ok)throw new AssertionError(message);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[] p=new int[w*h];
  int[] colors={0xff263f50,0xff2b4558,0xff416578,0xff536d7a,0xff869fa9,0xff8ba9bd,0xffa5bbc5,0xffb9d1db,0xffbcd0d8,0xfff3f4f5};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=mode==0?colors[x*colors.length/w]:mode==1?0xff252525:0xffedb959;
  return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealMoonlitCoverage.accepts(IdealSamples.read(p,w,h)),"muted cyan gate");
   require(!IdealMoonlitCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"deep neutral exclusion");
   require(!IdealMoonlitCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"warm gold exclusion");
   byte[]a=IdealMoonlitCoverage.render(p,.25f,1,.4f,.85f,.8f);
   require(Arrays.equals(a,IdealMoonlitCoverage.render(p.clone(),.25f,1,.4f,.85f,.8f)),"physical deterministic");
   for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)require(Vision.ink(a,i)!=1,"deep paper white");
   byte[]base=new byte[a.length],bad=new byte[a.length];
   Arrays.fill(base,(byte)((Photo.codes[4]<<4)|Photo.codes[4]));Arrays.fill(bad,(byte)((Photo.codes[2]<<4)|Photo.codes[2]));
   int[]dark=p.clone();Arrays.fill(dark,0xff263f50);
   require(Arrays.equals(base,IdealMoonlitCoverage.guard(dark,base,bad,.25f,1,2)),"cool yellow guard");
   Arrays.fill(bad,(byte)((Photo.codes[1]<<4)|Photo.codes[1]));
   require(Arrays.equals(base,IdealMoonlitCoverage.guard(dark,base,bad,.25f,1,2)),"dark white guard");
   Arrays.fill(p,0xfff3f4f5);Arrays.fill(base,(byte)((Photo.codes[1]<<4)|Photo.codes[1]));
   Arrays.fill(bad,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   require(Arrays.equals(base,IdealMoonlitCoverage.guard(p,base,bad,.25f,1,2)),"true paper glints");
   int[]q=fixture(w,0);Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   byte[]selected=IdealMoonlitCoverage.select(q,z->{Arrays.fill(z,Photo.palette[0]);return base;});
   require(Arrays.equals(base,selected),"proof rejection retains parent");
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Muted cyan source gate, deterministic coverage, false pigment guards, real glints and proof fallback passed.");
 }
}
