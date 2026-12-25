// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCyanMaterialCheck {
 private static void require(boolean p,String message){if(!p)throw new AssertionError(message);}
 private static final int[] COLORS={0xff168cab,0xff18a0c0,0xff1680a0,0xff2884b5,0xff10436c,0xff58c9e7,0xff276e36,0xff70b44b,0xfff59b30,0xfff4f5ee};
 private static int[] fixture(int w,boolean horizontal,int type){
  int h=w*4/3;int[] p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=horizontal?y*10/h:x*10/w,c=COLORS[k];
   if(type==1)c=Ultra.rgb(c&255,c>>8&255,c>>16&255);
   if(type==2)c=Ultra.rgb((c>>16&255)/3,(c>>8&255)/3,(c&255)/3);
   if(type==3&&k>=6)c=0xff2363d7;
   p[y*w+x]=c;
  }
  return p;
 }
 public static void main(String[] args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[] tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[] p=fixture(w,horizontal,0);
   require(IdealCyanMaterial.accepts(p,w,h),"cyan and green palette");
   require(!IdealCyanMaterial.accepts(fixture(w,horizontal,1),w,h),"warm control");
   require(!IdealCyanMaterial.accepts(fixture(w,horizontal,2),w,h),"dark control");
   require(!IdealCyanMaterial.accepts(fixture(w,horizontal,3),w,h),"blue-only control");
   byte[] direct=IdealCyanMaterial.raster(p.clone(),ideal.prepareForRaster(p.length));
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   require(Arrays.equals(direct,l.renderColor(p.clone(),tables,Studio.PAPER)),"Ideal dispatch");
   int dark=0,white=0,green=0,gold=0;
   for(int i=0;i<p.length;i++){
    int k=Vision.ink(direct,i),c=p[i];require(k>=0&&k<6,"physical ink");
    if(Quality.luma(c)<64){dark++;if(k==1)white++;}
    if((c>>8&255)>(c>>16&255)+8&&(c>>8&255)>(c&255)+12&&k==5)green++;
    if((c>>16&255)>(c>>8&255)+32&&k==2)gold++;
   }
   require(white==0&&green>0&&gold>0,"retain true pigments, protect shadow white");
  }
  System.out.println("Cyan-rich mixed green materials, controls, scale and Ideal dispatch verified.");
 }
}
