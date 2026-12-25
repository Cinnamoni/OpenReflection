// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealFestiveRedGreenCheck {
 private static final int[] COLORS={0xffe9e6e8,0xfff8f4ef,0xffc7d0d7,0xffd9d3df,0xffc63f50,0xffa9324b,0xffd16575,0xffb94c65,0xff72a252,0xffdfc165};
 private static void require(boolean p,String message){if(!p)throw new AssertionError(message);}
 private static int[] fixture(int w,boolean horizontal,int type){
  int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=(y<h/2||type==1)?(horizontal?y*10/h:x*10/w):((x/step+3*(y/step))%10),c=COLORS[k];
   if(type==2&&k==8)c=0xffd48866;
   if(type==3)c=Ultra.rgb((c>>16&255)/2,(c>>8&255)/2,(c&255)/2);
   if(type==4&&(k>=4&&k<=7))c=0xffc9d2d0;
   p[y*w+x]=c;
  }
  return p;
 }
 public static void main(String[] args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[] p=fixture(w,horizontal,0);
   require(IdealLight.acceptsFestiveRedGreen(p,w,h),"textured red-green rose palette");
   require(!IdealLight.acceptsFestiveRedGreen(fixture(w,horizontal,1),w,h),"flat source control");
   require(!IdealLight.acceptsFestiveRedGreen(fixture(w,horizontal,2),w,h),"warm-only control");
   require(!IdealLight.acceptsFestiveRedGreen(fixture(w,horizontal,3),w,h),"dark control");
   require(!IdealLight.acceptsFestiveRedGreen(fixture(w,horizontal,4),w,h),"green-only control");
   byte[] direct=IdealLight.festiveRedGreenRaster(p.clone(),ideal.prepareForRaster(p.length));
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   require(Arrays.equals(direct,l.renderColor(p.clone(),tables,Studio.PAPER)),"Ideal dispatch");
   int gold=0,green=0,white=0,red=0;
   for(int i=0;i<p.length;i++){int ink=Vision.ink(direct,i);require(ink>=0&&ink<6,"physical ink");if(p[i]==COLORS[9]&&ink==2)gold++;if(p[i]==COLORS[8]&&ink==5)green++;if(p[i]==COLORS[1]&&ink==1)white++;if(p[i]==COLORS[4]&&ink==3)red++;}
   require(gold>0&&green>0&&white>0&&red>0,"retain true pigment anchors");
  }
  System.out.println("Festive red-green palette, texture, controls, anchors and dispatch verified.");
 }
}
