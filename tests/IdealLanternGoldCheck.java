// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealLanternGoldCheck {
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 static int[] fixture(int w,boolean horizontal,boolean negative){
 int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[] colors={0xff17191e,0xff1c1b28,0xff352744,0xff382942,0xff3a304d,0xff30384f,0xff324060,0xff4a395d,0xff65506b,0xff766a80,0xff92505c,0xffaf655f,0xffcd7c68,0xffde9c98,0xffc19358,0xfff9d781,0xfff5e2c0,0xfff0c3c0,0xffb19f9b,0xff8c8385};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=(x/s+y/s)%2==0?2:-2;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
 }return p;}
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
 int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealLanternGold.accepts(p,w,h),"lantern source "+w+" "+horizontal);require(!IdealLanternGold.accepts(fixture(w,horizontal,true),w,h),"neutral negative");
 byte[]a=IdealLanternGold.raster(p.clone(),ideal.prepareForRaster(p.length));Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
 require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");require(Arrays.equals(a,IdealLanternGold.raster(p.clone(),ideal.prepareForRaster(p.length))),"determinism");
 int gold=0,blue=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");if(k==2)gold++;if(k==4)blue++;if(k==1&&Quality.luma(p[i])<68)throw new AssertionError("shadow white");}require(gold>0&&blue>0,"preserve gold and blue");
 }System.out.println("Complementary lantern palette, neutral rejection, deterministic six inks and deep white guard passed.");
 }
}
