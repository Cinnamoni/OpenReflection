// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoralPortraitCheck{
 private static void require(boolean b,String message){if(!b)throw new AssertionError(message);}
 private static final int[] COLORS={0xffeb6772,0xffeb6772,0xffeb6772,0xffeb6772,0xffeb6772,0xffe96370,0xffe96370,
  0xfffcdfcb,0xfff8d9bf,0xfff2bea8,0xfff4d0b6,0xfff6d8bf,0xfff6f3ed,0xfff5f4eb,0xffedf1f3,0xffeeeeeb,0xfff8f5ed,0xffe9ecf6,0xfff4f3f0,0xff2e2c32};
 private static int[] fixture(int w,boolean horizontal,int mode){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=horizontal?y*COLORS.length/h:x*COLORS.length/w,c=COLORS[k];
   if(mode==1&&k<7)c=(x/s+y/s)%2==0?0xffdd5571:0xfffc988f;
   if(mode==2&&k<7)c=0xffc8d1ea;
   if(mode==3)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));
   if(mode==4&&k>=7)c=0xff40362d;
   p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[] p=fixture(w,horizontal,0);require(IdealCoralPortrait.accepts(p,w,h),"coral portrait family "+w);
   for(int t=1;t<=4;t++)require(!IdealCoralPortrait.accepts(fixture(w,horizontal,t),w,h),"negative "+t);
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   byte[] a=IdealCoralPortrait.raster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");
   require(Arrays.equals(a,IdealCoralPortrait.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic threshold");
   int white=0,black=0,red=0,darkWhite=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"physical ink");if(k==0)black++;if(k==3)red++;if(k==1){white++;if(Quality.luma(p[i])<64)darkWhite++;}}
   require(white>0&&black>0&&red>0&&darkWhite==0,"paper, coral and dark pigment retained");
  }
  System.out.println("Coral cel portrait family, texture negatives, deterministic fine-grain dispatch and shadow-white protection verified.");
 }
}
