// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealJadePortraitCoverageCheck{
 static void require(boolean b,String s){if(!b)throw new AssertionError(s);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];int[]c={0xff477f67,0xff476d78,0xff4f935e,0xffd7b596,0xffc05644,0xffc99852,0xffa0aaa4,0xffcacdc9,0xffdccdc5,0xffc5a99c};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=mode==0?c[x*c.length/w]:mode==1?0xff385165:0xffe2a54c;return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealJadePortraitCoverage.accepts(IdealSamples.read(p,w,h)),"mixed jade source gate");
   require(!IdealJadePortraitCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"muted blue exclusion");
   require(!IdealJadePortraitCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"single warm hue exclusion");
   byte[]raw=IdealJadePortraitCoverage.render(p,.4f,.3f,.25f,.9f,.8f,.2f,.35f);
   require(Arrays.equals(raw,IdealJadePortraitCoverage.render(p.clone(),.4f,.3f,.25f,.9f,.8f,.2f,.35f)),"deterministic physical coverage");
   byte[]black=new byte[raw.length];Arrays.fill(black,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   int[]q=fixture(w,0);byte[]selected=IdealJadePortraitCoverage.select(q,z->{Arrays.fill(z,Photo.palette[0]);return black;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Jade portrait source gate, deterministic coverage and packed preview verified.");
 }
}
