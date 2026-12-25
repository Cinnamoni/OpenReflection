// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealTexturedDuskCheck {
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 static int[] fixture(int w,boolean horizontal,boolean negative){
  int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  int[] colors={0xff161819,0xff202324,0xff282b2d,0xff303234,0xff37383c,0xff192e3e,0xff263c44,0xff34434b,0xff405560,0xff4b5c69,0xff58707b,0xff656b70,0xff74797d,0xff91999b,0xffa2aaad,0xffc6cbd0,0xffe2e5e6,0xfff3f4f2,0xff993f45,0xffb45b61};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=(horizontal?x<w*75/100:y<h*75/100)?0:(x/step+y/step)%2==0?12:-12;
   c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));
   if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
  }
  return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealTexturedDusk.accepts(p,w,h),"cool low-key source "+w+" "+horizontal);require(!IdealTexturedDusk.accepts(fixture(w,horizontal,true),w,h),"grayscale negative");
   byte[]a=IdealTexturedDusk.raster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,IdealTexturedDusk.raster(p.clone(),ideal.prepareForRaster(p.length))),"alternative determinism");
   int black=0,blue=0,red=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");if(k==0)black++;if(k==4)blue++;if(k==3)red++;if(k==1&&Quality.luma(p[i])<68)throw new AssertionError("dark white");}require(black>0&&blue>0&&red>0,"black, blue and red preserved");
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   int[]q=p.clone();byte[]selected=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(selected,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded dispatch determinism");
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed and display aligned");
  }
  System.out.println("Textured dusk source gates, deterministic guarded dispatch, six-ink packing and dark-white rejection passed.");
 }
}
