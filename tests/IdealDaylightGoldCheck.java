// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealDaylightGoldCheck {
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 static int[] fixture(int w,boolean horizontal,boolean negative){int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[] colors={0xff161719,0xff253450,0xff234367,0xff32415b,0xffa84f4d,0xffb86854,0xffbd9b80,0xffe0ac86,0xffd7a07f,0xffd7a999,0xffe9b998,0xfff0c8a0,0xffe4bd82,0xfff0d6c6,0xfff5dfb9,0xfff3e2cc,0xfff8ede0,0xfff1e7d8,0xffd3d0cd,0xffc8c1b8};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=(horizontal?x<w*64/100:y<h*64/100)?0:(x/s+y/s)%2==0?21:-21;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}return p;}
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
 int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealLanternGold.route(p,w,h)==2,"daylight gold "+w+" "+horizontal);require(IdealLanternGold.route(fixture(w,horizontal,true),w,h)==0,"neutral negative");
 byte[]a=IdealLanternGold.raster(p.clone(),ideal.prepareForRaster(p.length),true);Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
 require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");require(Arrays.equals(a,IdealLanternGold.raster(p.clone(),ideal.prepareForRaster(p.length),true)),"determinism");
 int gold=0,blue=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");if(k==2)gold++;if(k==4)blue++;if(k==1&&Quality.luma(p[i])<68)throw new AssertionError("deep shadow white");}require(gold>0&&blue>0,"preserve gold and blue");
 }System.out.println("Warm daylight material route, neutral rejection, six-ink packing, determinism, and dark-white guard passed.");
 }
}
