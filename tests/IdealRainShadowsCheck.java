// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealRainShadowsCheck {
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 static int[] fixture(int w,boolean rotate,boolean gray){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xff102635,0xff183043,0xff283744,0xff2d354c,0xff344154,0xff122031,0xff243848,0xff444d4a,0xff4b5250,0xff6f737b,0xff646071,0xff536b7f,0xff82969b,0xff8a8993,0xffb3babd,0xffd7d6d0,0xffedebe3,0xff5c5644,0xff303e51,0xff243343};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[rotate?y*colors.length/h:x*colors.length/w];if(gray)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean rotate:new boolean[]{false,true}){
   int h=w*4/3;int[]p=fixture(w,rotate,false);require(IdealRainShadows.accepts(p,w,h),"muted blue fixture "+w+" "+rotate);require(!IdealRainShadows.accepts(fixture(w,rotate,true),w,h),"neutral negative control");
   byte[]a=IdealRainShadows.raster(p.clone(),ideal.prepareForRaster(p.length));
   require(Arrays.equals(a,IdealRainShadows.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic cached transport");
   int[]counts=new int[6];for(int i=0;i<p.length;i++){int ink=Vision.ink(a,i);require(ink>=0&&ink<6,"six ink packing");counts[ink]++;require(ink!=1||Quality.luma(p[i])>=64,"no new deep whites");}
   require(counts[0]>0&&counts[1]>0&&counts[4]>0,"black blue white anchors");
   byte[]allBlack=new byte[p.length/2],allBlue=new byte[p.length/2];Arrays.fill(allBlack,(byte)(Photo.codes[0]*17));Arrays.fill(allBlue,(byte)(Photo.codes[4]*17));
   int[]warm=p.clone();Arrays.fill(warm,0xff554633);require(Arrays.equals(allBlack,IdealRainShadows.mix(warm,allBlack,allBlue)),"warm shadow parent preservation");
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   int[]q=p.clone();byte[]selected=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(selected,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded selection deterministic");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed pixels agree");
  }
  System.out.println("Rain shadow gate, pigment packing, parent preservation and deterministic selection passed.");
 }
}
