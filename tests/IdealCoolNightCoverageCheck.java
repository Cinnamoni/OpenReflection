// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolNightCoverageCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];
   // Mostly cool near-black scenes, with genuine black border and darker blue detail.
   int[]colors={0xff000000,0xff0d1727,0xff101a2b,0xff121c2e,0xff172134,0xff182236,0xff253147,0xff263249,0xff2b3650,0xff303b58};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=colors[x*colors.length/w];
   require(IdealCoolNightCoverage.accepts(IdealSamples.read(p,w,h)),"cool night source gate");
   int[]negative=p.clone();Arrays.fill(negative,0xff124c57);require(!IdealCoolNightCoverage.accepts(IdealSamples.read(negative,w,h)),"cyan exclusion");
   Arrays.fill(negative,0xfff6ddc4);require(!IdealCoolNightCoverage.accepts(IdealSamples.read(negative,w,h)),"daylight exclusion");
   byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   byte[]a=IdealCoolNightCoverage.render(p,base),b=IdealCoolNightCoverage.render(p,base);
   require(Arrays.equals(a,b),"deterministic coverage");for(int i=0;i<p.length;i++){int ink=Vision.ink(a,i);require(ink==0||ink==4,"only black and blue");if(p[i]==0xff000000)require(ink==0,"true black held");}
   int[]q=p.clone();byte[]z=IdealCoolNightCoverage.select(q,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(a,i)];return a;});
   require(Arrays.equals(a,z),"identical parent remains exact");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(z,i)],"preview packed");
  }
  System.out.println("Cool-night source gate, deterministic physical pigments, dark border and exact fallback verified.");
 }
}
