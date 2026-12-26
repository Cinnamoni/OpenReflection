// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealAutumnWashCoverageCheck {
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xffeee5c8,0xffecdab4,0xffe4d2a4,0xffc56832,0xffbe5527,0xffdd973f,0xff769952,0xff568445,0xff383032,0xffe4e0da};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[x*colors.length/w];if(mode==1)c=0xffbbbbbb;if(mode==2)c=0xff6aa4db;p[y*w+x]=c;}return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealAutumnWashCoverage.accepts(IdealSamples.read(p,w,h)),"warm green source gate");
   require(!IdealAutumnWashCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"neutral exclusion");
   require(!IdealAutumnWashCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"blue exclusion");
   byte[]raw=IdealDaylightCoverage.renderAutumnWash(p);
   require(Arrays.equals(raw,IdealDaylightCoverage.renderAutumnWash(p.clone())),"paper coverage deterministic");
   for(int i=0;i<p.length;i++){
    int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,k=Vision.ink(raw,i);
    if(l<64)require(k!=1,"deep white guard");
    if(l>=125&&l<236&&r-g>=7&&r-g<=50&&g-b>=0&&g-b<=38)require(k!=4&&k!=5,"warm hue guard");
   }
   byte[]parent=new byte[raw.length];Arrays.fill(parent,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   byte[]bad=parent.clone();Arrays.fill(bad,(byte)((Photo.codes[2]<<4)|Photo.codes[2]));
   int[]cool=fixture(w,2);require(Arrays.equals(parent,IdealAutumnWashCoverage.protect(cool,parent,bad)),"incompatible cool pigment retained from parent");
   int[]darkCool=new int[p.length];Arrays.fill(darkCool,0xff253b56);
   Arrays.fill(bad,(byte)((Photo.codes[3]<<4)|Photo.codes[3]));
   require(Arrays.equals(parent,IdealAutumnWashCoverage.protect(darkCool,parent,bad)),"red speck guard in cool shadows");
   int[]render=p.clone();byte[]selected=IdealAutumnWashCoverage.select(render,a->{Arrays.fill(a,Photo.palette[0]);return parent;});
   require(Arrays.equals(parent,selected),"zero artifact parent unchanged");
   for(int i=0;i<p.length;i++)require(render[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Autumn wash source gate, warm pigment coverage, bright-paper budget, artifact guard and proof fallback passed.");
 }
}
