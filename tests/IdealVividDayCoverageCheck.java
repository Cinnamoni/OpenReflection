// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealVividDayCoverageCheck{
 static void require(boolean b,String s){if(!b)throw new AssertionError(s);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];int[]c={0xff43a5cf,0xff37c0e8,0xff416dd0,0xff609fcf,0xff6aaa41,0xffe49f37,0xffe9a242,0xffd95338,0xfff2eadd,0xffece8e0};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=mode==0?c[x*c.length/w]:mode==1?0xff385165:0xffe2a54c;
  return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealVividDayCoverage.accepts(IdealSamples.read(p,w,h)),"mixed vivid source gate");
   require(!IdealVividDayCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"muted blue exclusion");
   require(!IdealVividDayCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"single warm hue exclusion");
   byte[]raw=IdealMoonlitCoverage.render(p,.65f,.3f,.4f,.9f,.8f);
   require(Arrays.equals(raw,IdealMoonlitCoverage.render(p.clone(),.65f,.3f,.4f,.9f,.8f)),"physical coverage deterministic");
   byte[]black=new byte[raw.length];Arrays.fill(black,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   int[]q=fixture(w,0);byte[]selected=IdealVividDayCoverage.select(q,z->{Arrays.fill(z,Photo.palette[0]);return black;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Vivid mixed daylight gate, deterministic source coverage and packed preview verified.");
 }
}
