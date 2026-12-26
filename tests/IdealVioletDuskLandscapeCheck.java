// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealVioletDuskLandscapeCheck {
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 static int[] fixture(int w,boolean vertical,boolean grey){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xff17112d,0xff1d2252,0xff262052,0xff41245c,0xff56316a,0xff503d7e,0xff684d92,0xff905fb9,0xff9277c2,0xffa17dc5,0xffb781c5,0xff94659d,0xffb85682,0xffc96b98,0xffe38274,0xffe69350,0xff9b794e,0xff496044,0xff787a93,0xffddd3c4};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[vertical?y*colors.length/h:x*colors.length/w];if(grey)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean vertical:new boolean[]{false,true}){
   int h=w*4/3;int[]p=fixture(w,vertical,false);require(IdealVioletDuskLandscape.accepts(p,w,h),"violet dusk fixture "+w+" "+vertical);require(!IdealVioletDuskLandscape.accepts(fixture(w,vertical,true),w,h),"neutral negative");require(!IdealRainShadows.accepts(p,w,h),"outer route disjoint");
   int[]q=p.clone();byte[]a=IdealVioletDuskLandscape.raster(q,ideal.prepareForRaster(p.length));require(Arrays.equals(a,IdealVioletDuskLandscape.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic cached target");
   int[]count=new int[6];for(int i=0;i<p.length;i++){int ink=Vision.ink(a,i);require(ink>=0&&ink<6,"packed pigment");count[ink]++;require(ink!=1||Quality.luma(p[i])>=64,"deep white protection");require(q[i]==Photo.palette[ink],"packed display alignment");}require(count[0]>0&&count[3]>0&&count[4]>0&&count[1]>0,"black red blue white");
   byte[]red=new byte[p.length/2],black=new byte[p.length/2];Arrays.fill(red,(byte)(Photo.codes[3]*17));Arrays.fill(black,(byte)(Photo.codes[0]*17));int[]warm=p.clone();Arrays.fill(warm,0xffb04040);require(IdealVioletDuskLandscape.material(warm,red,w,h)[0][4]<IdealVioletDuskLandscape.material(warm,black,w,h)[0][4],"material metric");
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   q=p.clone();byte[]chosen=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(chosen,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded dispatch deterministic");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(chosen,i)],"guarded packed display");
  }
  System.out.println("Violet dusk gates, hue/material proof, six inks and deterministic packed display passed.");
 }
}
