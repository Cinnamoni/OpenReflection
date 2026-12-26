// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealFestivalBlueCheck {
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,int kind){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xff18346c,0xff192c50,0xff153b7f,0xff416cca,0xff598ee0,0xff3c66aa,0xff7faeee,0xff55add5,0xffa4d8ef,0xffedc16b,0xffb9a072,0xffc9a79a,0xffd18d77,0xffd05738,0xffeeeeee,0xff3a4979};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[x*colors.length/w];if(kind==1)c=0xffdddddd;if(kind==2)c=Ultra.rgb((c>>16&255)/4,(c>>8&255)/4,(c&255)/4);p[y*w+x]=c;}
  return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealMixedInk.acceptsFestivalBlue(IdealSamples.read(p,w,h)),"mixed blue/gold gate");
   require(!IdealMixedInk.acceptsFestivalBlue(IdealSamples.read(fixture(w,1),w,h)),"neutral exclusion");
   require(!IdealMixedInk.acceptsFestivalBlue(IdealSamples.read(fixture(w,2),w,h)),"deep dark exclusion");
   int[]render=p.clone();byte[]raw=IdealMixedInk.rasterFestivalBlue(render);
   require(Arrays.equals(raw,IdealMixedInk.rasterFestivalBlue(p.clone())),"deterministic");
   for(int i=0;i<p.length;i++){
    require(render[i]==Photo.palette[Vision.ink(raw,i)],"packed preview");
    if(Quality.luma(p[i])<64)require(Vision.ink(raw,i)!=1,"deep shadows");
   }
   int[]white=p.clone();Arrays.fill(white,0xfffafafa);
   byte[]glint=IdealMixedInk.rasterFestivalBlue(white);
   for(int i=0;i<white.length;i++)require(Vision.ink(glint,i)==1,"white glint");
   int[]black=p.clone();Arrays.fill(black,0xff303030);
   byte[]shadow=IdealMixedInk.rasterFestivalBlue(black);
   for(int i=0;i<black.length;i++)require(Vision.ink(shadow,i)==0,"black anchor");
   require(IdealMixedInkProof.rejection(p,raw,glint,false)!=null,"washed output rejected");
  }
  System.out.println("Festival blue source gate, six-ink deterministic coverage, light and dark anchors, proof fallback passed.");
 }
}
