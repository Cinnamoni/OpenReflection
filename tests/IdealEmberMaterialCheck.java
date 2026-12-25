// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealEmberMaterialCheck{
 private static void require(boolean x,String detail){if(!x)throw new AssertionError(detail);}
 private static final int[] COLORS={0xffa6342b,0xffa6342b,0xffa6342b,0xffa6342b,0xffce6442,0xffce6442,
  0xffd4a85c,0xffd4a85c,0xffd4a85c,0xffd4a85c,0xffc38a51,0xffc38a51,0xffd7c4b7,0xffd7c4b7,0xffd7c4b7,0xffd7c4b7,0xfff4e6d1,0xffb8a79d,0xff543020,0xff543020};
 private static int[]fixture(int w,boolean horizontal,int mode){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=horizontal?y*COLORS.length/h:x*COLORS.length/w,c=COLORS[k],d=mode==1?0:(x/s+y/s)%2==0?17:-17;
   int r=Render.clip((c>>16&255)+d),g=Render.clip((c>>8&255)+d),b=Render.clip((c&255)+d);
   if(mode==2){int tmp=r;r=b;b=tmp;}if(mode==3){r=Render.clip(r+100);g=Render.clip(g+100);b=Render.clip(b+100);}
   c=Ultra.rgb(r,g,b);if(mode==4)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[]p=fixture(w,horizontal,0);require(IdealEmberMaterial.accepts(p,w,h),"textured warm family "+w);
   for(int t=1;t<=4;t++)require(!IdealEmberMaterial.accepts(fixture(w,horizontal,t),w,h),"negative "+t);
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   byte[]a=IdealEmberMaterial.raster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");
   require(Arrays.equals(a,IdealEmberMaterial.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic");
   boolean[]inks=new boolean[6];int whites=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");inks[k]=true;if(k==1&&Quality.luma(p[i])<=68)whites++;}
   require(inks[0]&&inks[1]&&inks[2]&&inks[3]&&whites==0,"gold, red, white and warm shadow anchors preserved");
  }
  System.out.println("Warm red-gold material family, independent negatives, deterministic dispatch and shadow pigment protection passed.");
 }
}
