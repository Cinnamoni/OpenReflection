// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealIllustratedGoldCheck {
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xfff8e0aa,0xffeac36f,0xffeaa35a,0xffd56a50,0xffd8aa91,0xffc6a497,0xffe7b2d1,0xffad87cb,0xff527ac7,0xff628ee0,0xffa8c5f0,0xffe7e2dd,0xfffafafa,0xffcab5ad,0xff7a6b86,0xff7486bd};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[x*colors.length/w];if(mode==1)c=0xffdddddd;if(mode==2)c=Ultra.rgb((c>>16&255)/4,(c>>8&255)/4,(c&255)/4);p[y*w+x]=c;}
  return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealMixedInk.acceptsIllustratedGold(IdealSamples.read(p,w,h)),"gold and blue source gate");
   require(!IdealMixedInk.acceptsIllustratedGold(IdealSamples.read(fixture(w,1),w,h)),"neutral exclusion");
   require(!IdealMixedInk.acceptsIllustratedGold(IdealSamples.read(fixture(w,2),w,h)),"dark exclusion");
   int[]render=p.clone();byte[]raw=IdealMixedInk.rasterIllustratedGold(render);
   require(Arrays.equals(raw,IdealMixedInk.rasterIllustratedGold(p.clone())),"deterministic");
   for(int i=0;i<p.length;i++)require(render[i]==Photo.palette[Vision.ink(raw,i)],"packed preview");
   int[]black=p.clone();Arrays.fill(black,0xff303030);byte[]b=IdealMixedInk.rasterIllustratedGold(black);
   for(int i=0;i<black.length;i++)require(Vision.ink(b,i)==0,"deep shadow anchor");
   int[]white=p.clone();Arrays.fill(white,0xfffafafa);byte[]a=IdealMixedInk.rasterIllustratedGold(white);
   for(int i=0;i<white.length;i++)require(Vision.ink(a,i)==1,"white highlight");
   require(IdealMixedInkProof.rejection(p,raw,a,false)!=null,"washed output rejected");
  }
  System.out.println("Illustrated gold gate, bounded blue/gold coverage, deterministic packed output, deep shadow/white highlight and proof fallback passed.");
 }
}
