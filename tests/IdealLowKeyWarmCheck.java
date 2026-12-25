// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealLowKeyWarmCheck{
 private static void require(boolean p,String message){if(!p)throw new AssertionError(message);}
 private static int[] fixture(int w,boolean gentle,boolean flat,int negative){
  int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  int[] strong={0xff111c2f,0xff101d31,0xff132337,0xff132137,0xff0e2239,0xff151e34,
      0xff203550,0xff183649,0xff17334d,0xff21394f,0xff1e3854,0xff243d59,
      0xff263e58,0xff2c4869,0xff355677,0xff416785,0xff576398,0xff6973a1,
      0xffca6959,0xffd8c19a};
  int[] mild={0xff15181a,0xff171b1d,0xff1c1c1e,0xff1c1c1c,0xff1a2026,0xff1b2127,
      0xff243449,0xff23374b,0xff20354b,0xff26364a,0xff29333e,0xff353739,
      0xff2c3b4b,0xff3e4a5e,0xff405a78,0xff496b8b,0xff565c5e,0xff575b60,
      0xffc26b65,0xffd8c19a};
  int[] colors=gentle?mild:strong;
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=flat?x*20/w:(y<h/2?x*20/w:(x/step+5*(y/step))%20),c=colors[k];
   if(negative==1&&k>=18)c=0xff344760;
   if(negative==2)c=Ultra.rgb(Math.min(255,(c>>16&255)+90),Math.min(255,(c>>8&255)+90),Math.min(255,(c&255)+90));
   p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[] tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean gentle:new boolean[]{false,true}){
   int h=w*4/3;int[]p=fixture(w,gentle,false,0);int route=IdealLight.lowKeyWarmRoute(p,w,h);
   require(route==(gentle?2:1),"low-key family "+w+"/"+gentle+" got "+route);
   require(IdealLight.lowKeyWarmRoute(fixture(w,gentle,true,0),w,h)==0,"flat control");
   require(IdealLight.lowKeyWarmRoute(fixture(w,gentle,false,1),w,h)==0,"no warm light");
   require(IdealLight.lowKeyWarmRoute(fixture(w,gentle,false,2),w,h)==0,"daylight control");
   byte[] direct=IdealLight.lowKeyWarmRaster(p.clone(),ideal.prepareForRaster(p.length),route);
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   require(Arrays.equals(direct,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");
   int white=0,blue=0,warm=0;
   for(int i=0;i<p.length;i++){int ink=Vision.ink(direct,i),y=Quality.luma(p[i]);require(ink>=0&&ink<6,"physical ink");if(y<64&&ink==1)white++;if((p[i]&255)>(p[i]>>16&255)+20&&ink==4)blue++;if((p[i]>>16&255)>(p[i]&255)+45&&(ink==2||ink==3))warm++;}
   require(white==0&&blue>0&&warm>0,"white specks and pigment anchors");
  }
  System.out.println("Low-key warm/cool routes, scale, controls, dispatch and pigment anchors verified.");
 }
}
