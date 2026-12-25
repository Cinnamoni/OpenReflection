// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealDiffuseWarmCheck{
 private static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 private static final int[] COLORS={0xff4c382d,0xff45392f,0xff3b332c,0xff403b37,0xff333a41,0xff72533c,0xff725744,0xffa77e58,0xffb58b66,0xff8d6756,0xff815d51,0xffb18d6d,0xff927d6b,0xff777268,0xff91867a,0xff7d7771,0xff8e8581,0xffa4a29d,0xff566e77,0xffb96245};
 private static int[] fixture(int w,boolean horizontal,boolean neutral){int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=COLORS[horizontal?y*COLORS.length/h:x*COLORS.length/w],d=(horizontal?x<w*87/100:y<h*9/10)?0:(x/s+y/s)%2==0?16:-16;
   c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(neutral)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
 }return p;}
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
  int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealDiffuseWarm.accepts(p,w,h),"warm diffuse illumination "+w);require(!IdealDiffuseWarm.accepts(fixture(w,horizontal,true),w,h),"neutral negative");
  byte[]a=IdealDiffuseWarm.raster(p.clone(),ideal.prepareForRaster(p.length));Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
  require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");require(Arrays.equals(a,IdealDiffuseWarm.raster(p.clone(),ideal.prepareForRaster(p.length))),"determinism");
  int yellow=0,blue=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");if(k==2)yellow++;if(k==4)blue++;if(k==1&&Quality.luma(p[i])<=68)throw new AssertionError("deep shadow white");}require(yellow>0&&blue>0,"preserve warm and cool");
 }
 System.out.println("Warm diffuse material, negative palette, deterministic six-ink rendering and shadow guard verified.");
 }
}
