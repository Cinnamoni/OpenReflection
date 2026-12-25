// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealRoseGoldCheck{
 private static void require(boolean b,String message){if(!b)throw new AssertionError(message);}
 private static final int[] COLORS={0xffe8708f,0xffe8708f,0xffe8708f,0xffe8708f,0xffe8708f,0xffe8708f,
  0xffe9a347,0xffe9a347,0xffe9a347,0xffe9a347,0xffe9a347,0xfff7d5b9,0xfff7d5b9,0xfff7d5b9,
  0xfff1eeeb,0xfff1eeeb,0xfff1eeeb,0xfff1eeeb,0xfff1eeeb,0xffb6d5e6};
 private static int[] fixture(int w,boolean horizontal,int mode){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=horizontal?y*COLORS.length/h:x*COLORS.length/w,c=COLORS[k],d=mode==1?0:(x/s+y/s)%2==0?17:-17;
   int r=Render.clip((c>>16&255)+d),g=Render.clip((c>>8&255)+d),b=Render.clip((c&255)+d);
   c=Ultra.rgb(r,g,b);
   if(mode==2&&k<6)c=Ultra.rgb(b,g,r);
   if(mode==3)c=Ultra.rgb(Quality.luma(c)/3,Quality.luma(c)/3,Quality.luma(c)/3);
   p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[] p=fixture(w,horizontal,0);require(IdealFestive.acceptsRoseGold(p,w,h),"rose-gold material family "+w);
   for(int t=1;t<=3;t++)require(!IdealFestive.acceptsRoseGold(fixture(w,horizontal,t),w,h),"negative "+t);
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   byte[] a=IdealFestive.roseGoldRaster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");
   require(Arrays.equals(a,IdealFestive.roseGoldRaster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic diffusion");
   boolean[] inks=new boolean[6];for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"physical ink");inks[k]=true;}
   require(inks[1]&&inks[2]&&inks[3]&&inks[4],"paper, gold, red and blue retained");
  }
  System.out.println("Textured rose-gold family, flat/cool/dark negatives and deterministic dispatch verified.");
 }
}
