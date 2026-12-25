// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMixedHighlightCheck {
 private static final int[] COLORS={0xff303640,0xffe8e7e0,0xffcfcfc9,0xffded7d6,0xffba3335,0xffe06a44,0xffa85848,0xff9b9b99,0xff357c43,0xff2b9eb0};
 private static void require(boolean p,String message){if(!p)throw new AssertionError(message);}
 private static int[] fixture(int w,boolean horizontal,int type){
  int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[] p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=type==1?(horizontal?y*10/h:x*10/w):((x/step+3*(y/step))%10),c=COLORS[k];
   if(type==2&&k>=8)c=0xffdc9653;
   if(type==3&&k>=4&&k<=6)c=0xff2b9eb0;
   p[y*w+x]=c;
  }
  return p;
 }
 public static void main(String[] args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[] tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[] p=fixture(w,horizontal,0);
   require(IdealLight.acceptsMixedHighlight(p,w,h),"mixed warm/cool palette");
   require(!IdealLight.acceptsMixedHighlight(fixture(w,horizontal,1),w,h),"flat fill control");
   require(!IdealLight.acceptsMixedHighlight(fixture(w,horizontal,2),w,h),"warm-only control");
   require(!IdealLight.acceptsMixedHighlight(fixture(w,horizontal,3),w,h),"cyan dominant control");
   byte[] direct=IdealLight.mixedHighlightRaster(p.clone(),ideal.prepareForRaster(p.length));
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   require(Arrays.equals(direct,l.renderColor(p.clone(),tables,Studio.PAPER)),"Ideal dispatch");
   int dark=0,white=0,gold=0,green=0;
   for(int i=0;i<p.length;i++){
    int ink=Vision.ink(direct,i),c=p[i];require(ink>=0&&ink<6,"physical ink");
    if(Quality.luma(c)<64){dark++;if(ink==1)white++;}
    if(c==COLORS[5]&&ink==2)gold++;if(c==COLORS[8]&&ink==5)green++;
   }
   require(dark>0&&white==0&&gold>0&&green>0,"retain warm and green anchors, protect dark white");
  }
  System.out.println("Mixed-highlight palette, four scales, negative controls, ink anchors and dispatch verified.");
 }
}
