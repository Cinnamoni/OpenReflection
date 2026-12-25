// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealNocturneCheck {
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 static int[] fixture(int w,boolean horizontal,boolean negative){int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[] colors={0xff121616,0xff191c20,0xff1b1d20,0xff17171b,0xff202222,0xff222326,0xff071a27,0xff0a1b2b,0xff0c1d2b,0xff0c1d2f,0xff183951,0xff12465a,0xff1a4658,0xff1c5268,0xff244d75,0xff1e466d,0xff141e2d,0xff101c27,0xff151d27,0xff96374b};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){
 int c=colors[horizontal?y*colors.length/h:x*colors.length/w];
 int d=(horizontal?x<w*8/10:y<h*8/10)?0:(x/s+y/s)%2==0?26:-26;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
 }return p;}
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
  int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealNocturne.accepts(p,w,h),"nocturne source "+w+" "+horizontal);require(!IdealNocturne.accepts(fixture(w,horizontal,true),w,h),"neutral negative");
  byte[]a=IdealNocturne.raster(p.clone(),ideal.prepareForRaster(p.length));Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
  require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");require(Arrays.equals(a,IdealNocturne.raster(p.clone(),ideal.prepareForRaster(p.length))),"determinism");
  int red=0,blue=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");if(k==3)red++;if(k==4)blue++;if(k==1&&Quality.luma(p[i])<68)throw new AssertionError("deep shadow white");}require(red>0&&blue>0,"warm and cool");
 }System.out.println("Low-key complementary palette, deterministic six-ink rendering, neutral rejection and dark-white guard passed.");
 }
}
