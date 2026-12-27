// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolWatercolorCoverageCheck {
 static void check(boolean v,String why){if(!v)throw new AssertionError(why);}
 public static void main(String[]args){
 for(int w:new int[]{120,300}){
  int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],bad=new byte[p.length/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,q=x*100/w;
   p[i]=q<35?0xffb9d1d1:q<60?0xffb9c7dc:q<70?0xff637f9a:q<83?0xff8b9e7e:q<90?0xff293a43:0xffe9efef;
   IdealMoonlitCoverage.put(base,i,1);IdealMoonlitCoverage.put(bad,i,0);
  }
  check(IdealCoolWatercolorCoverage.accepts(IdealSamples.read(p,w,h)),"cool watercolor gate");
  check(!IdealCoolWatercolorCoverage.improved(p,base,bad),"black flecks rejected");
  check(!IdealCoolWatercolorCoverage.improved(p,base,base.clone()),"equal parent rejected");
  byte[]a=IdealCoolWatercolorCoverage.raster(p.clone(),Skipper.ideal()),b=IdealCoolWatercolorCoverage.raster(p.clone(),Skipper.ideal());
  check(Arrays.equals(a,b),"deterministic packed native inks");
  for(int i=0;i<p.length;i++)check(Vision.ink(a,i)>=0&&Vision.ink(a,i)<6,"six native inks");
  int[]q=p.clone();byte[]c=IdealCoolWatercolorCoverage.select(q,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(base,i)];return base;});
  for(int i=0;i<q.length;i++)check(q[i]==Photo.palette[Vision.ink(c,i)],"pixel buffer matches packed result");
  Arrays.fill(p,0xff182536);check(!IdealCoolWatercolorCoverage.accepts(IdealSamples.read(p,w,h)),"dark excluded");
  Arrays.fill(p,0xfffcd09a);check(!IdealCoolWatercolorCoverage.accepts(IdealSamples.read(p,w,h)),"warm gold excluded");
 }
 System.out.println("Cool watercolor gate, opposing specks, six-ink determinism and buffer parity passed.");
 }
}
