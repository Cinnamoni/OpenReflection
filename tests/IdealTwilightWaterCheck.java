// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealTwilightWaterCheck {
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 static int[] fixture(int w,boolean vertical,boolean grey){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xff152833,0xff1a3544,0xff263e5b,0xff1e3843,0xff223b32,0xff233b25,0xff293a30,0xff3d4b2a,0xff2b422f,0xff3b5237,0xff536d3e,0xff354d40,0xff172c37,0xff372518,0xff4c2f22,0xff895137,0xffae5c35,0xffcfa04c,0xffd9b35b,0xffd7a058,0xff564a36,0xff284e61,0xff3e7592,0xff7a9c92};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[vertical?y*colors.length/h:x*colors.length/w];if(grey)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean vertical:new boolean[]{false,true}){
   int h=w*4/3;int[]p=fixture(w,vertical,false);require(IdealTwilightWater.accepts(p,w,h),"mixed blue green amber fixture "+w+" "+vertical);require(!IdealTwilightWater.accepts(fixture(w,vertical,true),w,h),"neutral negative");
   int[]q=p.clone();byte[]a=IdealTwilightWater.raster(q,ideal.prepareForRaster(p.length));
   require(Arrays.equals(a,IdealTwilightWater.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic exact source memo");
   int[]count=new int[6];for(int i=0;i<p.length;i++){int ink=Vision.ink(a,i);require(ink>=0&&ink<6,"packed pigment");count[ink]++;require(ink!=1||Quality.luma(p[i])>=64,"deep white protection");require(q[i]==Photo.palette[ink],"packed display alignment");}
   require(count[0]>0&&count[2]>0&&count[4]>0&&count[5]>0,"black, gold, blue and green retained");
   int[]green=p.clone(),blue=p.clone();Arrays.fill(green,0xff205038);Arrays.fill(blue,0xff203850);
   byte[]greenInk=new byte[p.length/2];Arrays.fill(greenInk,(byte)(Photo.codes[5]*17));
   require(IdealTwilightWater.falseGreen(green,greenInk)==0&&IdealTwilightWater.falseGreen(blue,greenInk)==p.length,"genuine green is not a false-green spot");
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   q=p.clone();byte[]chosen=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(chosen,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded dispatch deterministic");
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(chosen,i)],"guarded packed display");
  }
  System.out.println("Twilight water gates, exact source memo, six inks, true-green discrimination and deterministic output passed.");
 }
}
