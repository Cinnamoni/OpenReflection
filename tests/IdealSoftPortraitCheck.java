// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSoftPortraitCheck{
 private static void require(boolean b,String message){if(!b)throw new AssertionError(message);}
 private static final int[] COLORS={0xfff5f1ef,0xffe9e7e5,0xffe4dbd9,0xfff4e9e5,0xffefded7,0xffe4d9ce,
    0xffdbc2bb,0xffd6b7ae,0xffd6bcb4,0xffc7b0a9,0xffe7c3ba,0xffc19885,
    0xffca9081,0xffbb8878,0xffd7b58c,0xff9bafce,0xff8eafd0,0xff759bb8,0xff8096b9,0xffaeb6c5,
    0xff858187,0xff786a66,0xfff0e0d4,0xffe7d9d2};
 private static int[] fixture(int w,int negative){return fixture(w,negative,false);}
 private static int[] fixture(int w,int negative,boolean muted){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=negative==1?x*COLORS.length/w:(y<h/2?x*COLORS.length/w:(x/s+5*(y/s))%COLORS.length),c=COLORS[k];
   if(muted){
    if(k==7)c=0xffd5bdb2;if(k==10)c=0xffe4c9c0;if(k==15)c=0xffa3b1c5;
    if(k==16)c=0xff9caac1;if(k==17)c=0xff91a3b4;if(k==18)c=0xff98a0ba;
   }
   if(negative==2&&(k>=15&&k<=20))c=0xffd8b49f;
   if(negative==3)c=Ultra.rgb((c>>16&255)/3,(c>>8&255)/3,(c&255)/3);
   if(negative==4&&(k>=6&&k<=14))c=0xffd9dcdb;
   p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealCoolKnit.acceptsSoftPortrait(p,w,h),"muted mixed portrait "+w);
   for(int neg=1;neg<=4;neg++)require(!IdealCoolKnit.acceptsSoftPortrait(fixture(w,neg),w,h),"negative "+neg);
   byte[]direct=IdealCoolKnit.softPortraitRaster(p.clone(),ideal.prepareForRaster(p.length));
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   require(Arrays.equals(direct,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");
   int white=0,blue=0,red=0;
   for(int i=0;i<p.length;i++){int a=Vision.ink(direct,i);require(a>=0&&a<6,"physical ink");if(p[i]==COLORS[0]&&a==1)white++;if(p[i]==COLORS[17]&&a==4)blue++;if(p[i]==COLORS[12]&&a==3)red++;}
   require(white>0&&blue>0&&red>0,"retain paper, blue and warm pigment");
   int[] calm=fixture(w,0,true);
   require(IdealCoolKnit.softPortraitRoute(calm,w,h)==2,"near-neutral dominant grain route");
   byte[] a=IdealCoolKnit.softPortraitRaster(calm.clone(),ideal.prepareForRaster(calm.length),2);
   require(Arrays.equals(a,l.renderColor(calm.clone(),tables,Studio.PAPER)),"grain dispatch");
   require(Arrays.equals(a,IdealCoolKnit.softPortraitRaster(calm.clone(),ideal.prepareForRaster(calm.length),2)),"deterministic grain");
  }
  System.out.println("Muted mixed portrait family, negative controls, physical ink and dispatch verified.");
 }
}
