// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealVioletCoverageCheck {
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xff7664c8,0xff9679d2,0xffa58ae2,0xffb3a2da,0xff7b6da8,0xff625394,0xff383354,0xffb68abd,0xffeab783,0xfffef9ef};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=colors[x*colors.length/w];if(mode==1)c=0xffbbbbbb;if(mode==2)c=0xffe3a03e;p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealVioletCoverage.accepts(IdealSamples.read(p,w,h)),"violet source gate");
   require(!IdealVioletCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"neutral exclusion");
   require(!IdealVioletCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"gold exclusion");
   byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   byte[]raw=IdealMixedInk.rasterVioletSky(p.clone());
   require(Arrays.equals(raw,IdealMixedInk.rasterVioletSky(p.clone())),"adaptive grain deterministic");
   byte[]mixed=IdealVioletCoverage.compose(p,base,raw);
   require(Arrays.equals(mixed,IdealVioletCoverage.compose(p,base,raw)),"local coverage deterministic");
   for(int i=0;i<p.length;i++){
    int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
    if(l<90)require(Vision.ink(mixed,i)!=1,"dark white guard");
    if(b<=r-7||b<=g+5)require(Vision.ink(mixed,i)==0,"non-violet parent retained");
   }
   int[]render=p.clone();byte[]selected=IdealVioletCoverage.select(render,a->{Arrays.fill(a,Photo.palette[0]);return base;});
   require(Arrays.equals(base,selected),"zero artifact parent retained");
   for(int i=0;i<p.length;i++)require(render[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Violet source gate, adaptive grain, warm preservation, dark-white guard and proof fallback passed.");
 }
}
