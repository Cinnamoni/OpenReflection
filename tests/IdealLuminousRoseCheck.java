// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class IdealLuminousRoseCheck {
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,boolean neutral,boolean dark){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xffe38fad,0xffd66ca0,0xffca659e,0xffe7a0c8,0xffdc8cbb,0xffb18ec7,0xffbdaddc,0xffe3c5c0,0xffe8d2c6,0xfff3eeef,0xff919fc9,0xff70647c};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=neutral?0xffdddddd:colors[x*colors.length/w];if(dark)c=Ultra.rgb((c>>16&255)/4,(c>>8&255)/4,(c&255)/4);p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,false,false);
   require(IdealMixedInk.acceptsRose(IdealSamples.read(p,w,h)),"source rose gate");
   require(!IdealMixedInk.acceptsRose(IdealSamples.read(fixture(w,true,false),w,h)),"neutral negative");
   require(!IdealMixedInk.acceptsRose(IdealSamples.read(fixture(w,false,true),w,h)),"dark negative");
   for(int mode=1;mode<=3;mode++){
    int[]a=p.clone();byte[]raw=IdealMixedInk.rasterRose(a,mode);
    require(Arrays.equals(raw,IdealMixedInk.rasterRose(p.clone(),mode)),"deterministic rose mixture");
    for(int i=0;i<a.length;i++)require(a[i]==Photo.palette[Vision.ink(raw,i)],"packed preview exact");
    int[]white=p.clone();Arrays.fill(white,0xfffafafa);byte[]glint=IdealMixedInk.rasterRose(white,mode);
    for(int i=0;i<white.length;i++)require(Vision.ink(glint,i)==1,"white glint");
    int[]black=p.clone();Arrays.fill(black,0xff303030);byte[]shadow=IdealMixedInk.rasterRose(black,mode);
    for(int i=0;i<black.length;i++)require(Vision.ink(shadow,i)==0,"no deep white");
    require(IdealMixedInkProof.rejection(p,raw,glint,true)!=null,"proof rejects washed output");
   }
  }
  System.out.println("Luminous rose source gate, three bounded pigment budgets, deterministic packed raster, deep shadow/glint and proof fallback passed.");
 }
}
