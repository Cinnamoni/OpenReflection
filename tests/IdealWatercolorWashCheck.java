// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWatercolorWashCheck {
 private static final int[] COLORS={0xffe8e4e0,0xffefd785,0xffd5f3b2,0xfff4f6ef,0xffe0e0e0,0xffc34831,0xffdf8146,0xff63a64f,0xff81bec9,0xff9f9b98};
 private static void require(boolean p,String message){if(!p)throw new AssertionError(message);}
 private static int[] fixture(int w,boolean horizontal,int type){
  int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=type==1?(horizontal?y*10/h:x*10/w):((x/step+3*(y/step))%10),c=COLORS[k];
   if(type==2&&(k==2||k==7||k==8))c=0xffdc9653;
   if(type==3)c=Ultra.rgb((c>>16&255)/2,(c>>8&255)/2,(c&255)/2);
   p[y*w+x]=c;
  }
  return p;
 }
 private static final int[] PALE={0xffe5e4dd,0xffe8e4e0,0xffe9e9e3,0xffd7d8d4,0xfff2efde,0xffe9e3cf,0xffe6dfc8,0xffd6c9ba,0xffcbbda7,0xffdbbd9e,0xffe1c7a6,0xffdcbe96,0xffc9b08e,0xffd7d5c2,0xffb9c4b9,0xffa5b6a9,0xffb6bdb2,0xffd0d5cc,0xffb5aba4,0xffa4a5a5};
 private static int[] muted(int w,boolean horizontal,boolean negative){
  int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=PALE[horizontal?y*PALE.length/h:x*PALE.length/w],d=(horizontal?x<w*4/5:y<h*4/5)?0:(x/step+y/step)%2==0?16:-16;
   c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));
   if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
  }return p;
 }
 public static void main(String[] args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[] p=fixture(w,horizontal,0);
   require(IdealWatercolorWash.accepts(p,w,h),"textured warm-green paper palette");
   require(!IdealWatercolorWash.accepts(fixture(w,horizontal,1),w,h),"flat source control");
   require(!IdealWatercolorWash.accepts(fixture(w,horizontal,2),w,h),"warm-only control");
   require(!IdealWatercolorWash.accepts(fixture(w,horizontal,3),w,h),"dark control");
   byte[] direct=IdealWatercolorWash.raster(p.clone(),ideal.prepareForRaster(p.length));
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   require(Arrays.equals(direct,l.renderColor(p.clone(),tables,Studio.PAPER)),"Ideal dispatch");
   int gold=0,green=0,white=0,red=0;
   for(int i=0;i<p.length;i++){int ink=Vision.ink(direct,i);require(ink>=0&&ink<6,"physical ink");if(p[i]==COLORS[1]&&ink==2)gold++;if(p[i]==COLORS[7]&&ink==5)green++;if(p[i]==COLORS[3]&&ink==1)white++;if(p[i]==COLORS[5]&&ink==3)red++;}
   require(gold>0&&green>0&&white>0&&red>0,"retain true pigment anchors");
   int[] m=muted(w,horizontal,false);require(IdealWatercolorWash.route(m,w,h)==2,"pale watercolor palette "+w);
   require(IdealWatercolorWash.route(muted(w,horizontal,true),w,h)==0,"neutral gray control");
   byte[] mutedPacked=IdealWatercolorWash.raster(m.clone(),ideal.prepareForRaster(m.length),2);
   require(Arrays.equals(mutedPacked,l.renderColor(m.clone(),tables,Studio.PAPER)),"muted watercolor dispatch");
   require(Arrays.equals(mutedPacked,IdealWatercolorWash.raster(m.clone(),ideal.prepareForRaster(m.length),2)),"muted watercolor deterministic");
   int paper=0,warm=0;for(int i=0;i<m.length;i++){int ink=Vision.ink(mutedPacked,i);require(ink>=0&&ink<6,"six inks");if(ink==1)paper++;if(ink==2)warm++;}
   require(paper>0&&warm>0,"preserve paper and real warm paint");

  }
  System.out.println("Watercolor palette, texture, negative controls, anchors and dispatch verified.");
 }
}
