// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealGoldenStoneCheck {
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 static int[] fixture(int w,boolean horizontal,boolean negative){int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[] colors={0xff684c36,0xff705337,0xff78583d,0xff75563e,0xff886344,0xff856646,0xff85613f,0xff706b64,0xff74706a,0xff8b8175,0xff9a7950,0xffbf7c36,0xffc78738,0xffd59a43,0xffeca841,0xfff6ca55,0xfffce483,0xffffedaa,0xfff8e9c8,0xffaa886b};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=(horizontal?x<w*65/100:y<h*65/100)?0:(x/s+y/s)%2==0?18:-18;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}return p;}
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
 int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealGoldenStone.accepts(p,w,h),"gold stone source "+w+" "+horizontal);require(!IdealGoldenStone.accepts(fixture(w,horizontal,true),w,h),"neutral negative");
 byte[]a=IdealGoldenStone.raster(p.clone(),ideal.prepareForRaster(p.length));Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
 require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");require(Arrays.equals(a,IdealGoldenStone.raster(p.clone(),ideal.prepareForRaster(p.length))),"determinism");
 int gold=0,red=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");if(k==2)gold++;if(k==3)red++;if(k==1&&Quality.luma(p[i])<68)throw new AssertionError("deep shadow white");}require(gold>0&&red>0,"preserve warm pigments");
 }System.out.println("Sunlit stone palette, neutral rejection, deterministic six inks and shadow guard passed.");
 }
}
