// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBrightCyanPeachCoverageCheck {
 static void check(boolean v,String why){if(!v)throw new AssertionError(why);}
 public static void main(String[]args){
 for(int w:new int[]{120,300}){
  int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],bad=new byte[p.length/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,q=x*100/w;
   p[i]=q<52?0xff90d8ff:q<69?0xffffb4d2:q<84?0xffe5b7f1:q<95?0xffe9786b:0xfff2f2f2;
   IdealMoonlitCoverage.put(base,i,1);IdealMoonlitCoverage.put(bad,i,0);
  }
  check(IdealBrightCyanPeachCoverage.accepts(IdealSamples.read(p,w,h)),"bright cyan peach gate");
  check(!IdealBrightCyanPeachCoverage.improved(p,base,bad),"black flecks rejected");
  check(!IdealBrightCyanPeachCoverage.improved(p,base,base.clone()),"equal parent rejected");
  byte[]a=IdealBrightCyanPeachCoverage.render(p,.9f,1.2f,1.1f,4,.8f,.045f,1),b=IdealBrightCyanPeachCoverage.render(p,.9f,1.2f,1.1f,4,.8f,.045f,1);
  check(Arrays.equals(a,b),"deterministic packed native inks");
  for(int i=0;i<p.length;i++)check(Vision.ink(a,i)>=0&&Vision.ink(a,i)<6,"six native inks");
  int[]q=p.clone();byte[]c=IdealBrightCyanPeachCoverage.select(q,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(base,i)];return base;});
  for(int i=0;i<q.length;i++)check(q[i]==Photo.palette[Vision.ink(c,i)],"pixel buffer matches packed result");
  Arrays.fill(p,0xff182536);check(!IdealBrightCyanPeachCoverage.accepts(IdealSamples.read(p,w,h)),"dark excluded");
  Arrays.fill(p,0xfffcd09a);check(!IdealBrightCyanPeachCoverage.accepts(IdealSamples.read(p,w,h)),"warm gold excluded");
 }
 System.out.println("Bright cyan peach gate, opposing specks, six-ink determinism and buffer parity passed.");
 }
}
