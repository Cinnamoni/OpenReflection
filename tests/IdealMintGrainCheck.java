// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMintGrainCheck {
 private static void require(boolean condition,String message){if(!condition)throw new AssertionError(message);}
 private static int[] fixture(int w,int type){
  int h=w*4/3;int[] p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int shade=(x*35/w+y*30/h);
   int r=140+shade,g=220+shade/2,b=193+shade/2;
   if(type==1){r=37+shade;g=96+shade;b=90+shade;}
   if(type==2){r=135+shade;g=175+shade;b=210+shade/2;}
   if(type==3){r=155+shade;g=220+shade/2;b=80+shade;}
   if(type==4){r=190+shade;g=163+shade;b=140+shade;}
   if(type==5){if(y<h/8){r=51;g=64;b=78;}else if(x<w/7){r=239;g=235;b=228;}}
   p[y*w+x]=Ultra.rgb(r,g,b);
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[] tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200}){
   int h=w*4/3;int[] p=fixture(w,0);int mode=IdealMintGrain.route(p,w,h);
   require(mode==2,"flat luminous mint "+w);
   for(int t=1;t<=5;t++)require(IdealMintGrain.route(fixture(w,t),w,h)==0,"unrelated family "+t);
   Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;look.mode=SkipperHybrid.BALANCED;look.selectTable(slot);look.finishControls(0,false);
   byte[] expected=IdealMintGrain.raster(p.clone(),ideal.prepareForRaster(p.length),mode);
   require(Arrays.equals(expected,look.renderColor(p.clone(),tables,Studio.PAPER)),"Ideal dispatch");
   require(Arrays.equals(expected,IdealMintGrain.raster(p.clone(),ideal.prepareForRaster(p.length),mode)),"deterministic threshold");
   int white=0,green=0,blue=0;
   for(int i=0;i<p.length;i++){int ink=Vision.ink(expected,i);require(ink>=0&&ink<6,"six inks");if(ink==1)white++;if(ink==5)green++;if(ink==4)blue++;}
   require(white>0&&green>0&&blue>0,"luminous cyan mixture");
  }
  System.out.println("Luminous mint classification, negatives, deterministic grain and six-ink dispatch verified.");
 }
}
