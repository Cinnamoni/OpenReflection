// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealPrismaticMaterialCheck{
 private static void require(boolean c,String message){if(!c)throw new AssertionError(message);}
 private static final int[] COLORS={0xff1c2335,0xff333b4d,0xff30313a,0xff4b3149,0xff162e6c,0xfff8f4ed,0xffe7e3e8,0xfff5dfd8,0xfff5d8ee,0xfff5e4a6,0xffd4e8f9,0xff987bb8,0xff8a73b8,0xffa077cf,0xff9979b3,0xffc4657c,0xffd67986,0xffb95b72,0xffbfa45d,0xffd0ab65,0xff476e9d,0xff518da5,0xffa6a8b1,0xff787c89};
 private static int[] fixture(int w,int mode){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=mode==1?x*COLORS.length/w:(y<h/3?x*COLORS.length/w:(x/s+5*(y/s))%COLORS.length),c=COLORS[k];
   if(mode==2)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));
   if(mode==3)c=Ultra.rgb((c>>16&255)/3,(c>>8&255)/3,(c&255)/3);
   if(mode==4&&(k==9||k==18||k==19))c=0xffd6dbdf;
   if(mode==5&&(k>=11&&k<=14))c=0xffb9b7b5;
   p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200}){
   int h=w*4/3;int[]p=fixture(w,0);require(IdealPrismaticMaterial.accepts(p,w,h),"mixed prismatic "+w);
   for(int t=1;t<=5;t++)require(!IdealPrismaticMaterial.accepts(fixture(w,t),w,h),"unrelated family "+t);
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   byte[]a=IdealPrismaticMaterial.raster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");
   require(Arrays.equals(a,IdealPrismaticMaterial.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic");
   int[]ink=new int[6];int darkWhite=0;
   for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six-ink pack");ink[k]++;if(k==1&&Quality.luma(p[i])<64)darkWhite++;}
   require(ink[0]>0&&ink[1]>0&&ink[2]>0&&ink[3]>0&&ink[4]>0&&darkWhite==0,"keep neutral, gold, rose and blue while protecting shadow");
  }
  System.out.println("Prismatic palette family, negative controls, deterministic six-ink rendering and shadow protection verified.");
 }
}
