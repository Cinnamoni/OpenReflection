// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBlueNightLightsCheck {
 private static final int[] COLORS={0xff20314a,0xff283842,0xff1e233c,0xff1e3154,0xff243b61,0xff263b59,0xff253449,0xff112848,0xff182849,0xff2e4156,0xff142340,0xff265985,0xff35678b,0xff5590bb,0xff6c7e91,0xff8391a1,0xff587ca7,0xff6985b0,0xff686b70,0xffdce6ef};
 private static void require(boolean p,String message){if(!p)throw new AssertionError(message);}
 private static int[] fixture(int w,boolean horizontal,int type){
  int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=horizontal?y*COLORS.length/h:x*COLORS.length/w,c=COLORS[k];
   if(type==1)c=Ultra.rgb(c&255,c>>8&255,c>>16&255);
   if(type==2)c=Ultra.rgb(c>>16&255,c>>8&255,c>>8&255);
   if(type==3)c=Ultra.rgb(Render.clip((c>>16&255)+100),Render.clip((c>>8&255)+100),Render.clip((c&255)+100));
   p[y*w+x]=c;
  }
  return p;
 }
 public static void main(String[] args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[] p=fixture(w,horizontal,0);
   require(IdealLight.acceptsBlueNightLights(p,w,h),"blue night palette "+w);
   require(!IdealLight.acceptsBlueNightLights(fixture(w,horizontal,1),w,h),"warm control");
   require(!IdealLight.acceptsBlueNightLights(fixture(w,horizontal,2),w,h),"cyan control");
   require(!IdealLight.acceptsBlueNightLights(fixture(w,horizontal,3),w,h),"high key control");
   byte[] direct=IdealLight.blueNightLightsRaster(p.clone(),ideal.prepareForRaster(p.length));
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   require(Arrays.equals(direct,l.renderColor(p.clone(),tables,Studio.PAPER)),"Ideal dispatch");
   int deep=0,white=0,blue=0,glint=0;
   for(int i=0;i<p.length;i++){int ink=Vision.ink(direct,i);require(ink>=0&&ink<6,"physical ink");if(Quality.luma(p[i])<64){deep++;if(ink==1)white++;if(ink==4)blue++;}if(Quality.luma(p[i])>210&&ink==1)glint++;}
   require(deep>0&&white==0&&blue>0&&glint>0,"shadow and luminous anchors");
  }
  System.out.println("Deep blue night palette, four scales, controls and pigment anchors verified.");
 }
}
