// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealDaylightCoverageCheck {
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xffefd4b8,0xffe9c9af,0xffd88f62,0xfff5d080,0xffedb85c,0xffc7894b,0xff65a3d8,0xff97d7e0,0xff30405a,0xff302f3a,0xfffbf8f2,0xfff4e7d0};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=colors[x*colors.length/w];if(mode==1)c=0xffbbbbbb;if(mode==2)c=0xff4b4670;p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealDaylightCoverage.accepts(IdealSamples.read(p,w,h)),"daylight source gate");
   require(!IdealDaylightCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"neutral exclusion");
   require(!IdealDaylightCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"violet exclusion");
   byte[]raw=IdealDaylightCoverage.render(p);
   require(Arrays.equals(raw,IdealDaylightCoverage.render(p.clone())),"physical coverage deterministic");
   for(int i=0;i<p.length;i++){
    int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,ink=Vision.ink(raw,i);
    if(l<=96)require(ink!=1,"shadow white guard");
    if(l>=125&&l<236&&r-g>=7&&r-g<=50&&g-b>=0&&g-b<=38)require(ink!=4&&ink!=5,"warm ray guard");
   }
   byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   int[]render=p.clone();byte[]selected=IdealDaylightCoverage.select(render,a->{Arrays.fill(a,Photo.palette[0]);return base;});
   require(Arrays.equals(base,selected),"zero artifact parent retained");
   for(int i=0;i<p.length;i++)require(render[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Daylight source gate, physical shadow simplex, warm hue constraints, deterministic output and proof fallback passed.");
 }
}
