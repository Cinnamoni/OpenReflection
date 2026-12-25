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
 private static final int[] ROSE_SKY={0xffc87885,0xffd8899b,0xffe49ba8,0xffe1a3b4,0xffd8949f,0xff937ba6,0xff8b739d,0xffa486b5,0xffa48ab8,0xff9c769f,0xffe58e85,0xffd7867f,0xffcd7770,0xffe08a81,0xffb9706b,0xfff1d5dc,0xffd7baca,0xff2c2835,0xff4a3942,0xffcfa5b2};
 private static int[] sky(int w,boolean horizontal,boolean negative){
  int h=w*4/3;int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=ROSE_SKY[(horizontal?y*ROSE_SKY.length/h:x*ROSE_SKY.length/w)];
   if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));
   p[y*w+x]=c;
  }return p;
 }
 private static final int[] MOON={0xff29314c,0xff29314c,0xff29314c,0xff29314c,0xff29314c,0xff29314c,0xff566082,0xff566082,0xff566082,0xff566082,0xff604970,0xff604970,0xff756b89,0xff756b89,0xffe9e8ec,0xffe9e8ec,0xffe9e8ec,0xffe9e8ec,0xff3d4262,0xff6c749b};
 private static int[] moon(int w,boolean horizontal,boolean negative){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=MOON[(horizontal?y*MOON.length/h:x*MOON.length/w)],d=(x/s+y/s)%2==0?17:-17;
   c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));
   if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
  }return p;
 }
 private static final int[] REFLECTIVE={0xff30313a,0xff292e3b,0xff22334e,0xffe7e6e6,0xffdddde0,0xffe8e8ec,0xffeae7e6,0xffc9d7e9,0xffd7e1f2,0xff68748a,0xff6b7892,0xff7285a2,0xff647393,0xff8a749d,0xff9784ad,0xff857496,0xff9e8ab5,0xff989ba0,0xff8d9093,0xffbcad91};
 private static int[] reflective(int w,boolean horizontal,boolean negative){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=REFLECTIVE[horizontal?y*REFLECTIVE.length/h:x*REFLECTIVE.length/w],d=(horizontal?x<w/2:y<h/2)?0:(x/s+y/s)%2==0?16:-16;
   c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));
   if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
  }return p;
 }
 private static final int[] COMPLEMENTARY={0xff25252c,0xff30313a,0xff353034,0xff2b324c,0xff283149,0xff2a334b,0xff785d91,0xff785f84,0xff8969a4,0xff655078,0xff53608b,0xff5f668e,0xffb99c66,0xffb89a80,0xffd1ac7e,0xffd9bba5,0xffe0d8ca,0xff99958e,0xff79777e,0xff987f78};
 private static int[] complementary(int w,boolean horizontal,boolean negative){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=COMPLEMENTARY[horizontal?y*COMPLEMENTARY.length/h:x*COMPLEMENTARY.length/w],d=(horizontal?x<w*3/5:y<h*3/5)?0:(x/s+y/s)%2==0?16:-16;
   c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));
   if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
  }return p;
 }
 private static final int[] LANTERN={0xff253763,0xff202a66,0xff17234c,0xff223f88,0xff253666,0xff33323a,0xff412d61,0xff4b73bd,0xff4b59b2,0xff5169b7,0xff5b6fad,0xff6f82cb,0xff7454ac,0xff7858b1,0xff805cab,0xffac648a,0xffb75c8f,0xffb84f44,0xffdedce6,0xffe7e9f2};
 private static int[] lantern(int w,boolean horizontal,boolean negative){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=LANTERN[horizontal?y*LANTERN.length/h:x*LANTERN.length/w],d=(horizontal?x<w*3/4:y<h*3/4)?0:(x/s+y/s)%2==0?17:-17;
   c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));
   if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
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
   for(boolean horizontal:new boolean[]{false,true}){
    int[] cloud=sky(w,horizontal,false);require(IdealPrismaticMaterial.accepts(cloud,w,h),"rose and violet atmosphere");
    require(!IdealPrismaticMaterial.accepts(sky(w,horizontal,true),w,h),"gray sky control");
    byte[]skyPacked=IdealPrismaticMaterial.raster(cloud.clone(),ideal.prepareForRaster(cloud.length));
    require(Arrays.equals(skyPacked,l.renderColor(cloud.clone(),tables,Studio.PAPER)),"sky dispatch");
    require(Arrays.equals(skyPacked,IdealPrismaticMaterial.raster(cloud.clone(),ideal.prepareForRaster(cloud.length))),"cache determinism");
    int[] lunar=moon(w,horizontal,false);require(IdealPrismaticMaterial.route(lunar,w,h)==2,"moonlit blue material");
    require(IdealPrismaticMaterial.route(moon(w,horizontal,true),w,h)==0,"neutral negative");
    byte[] lm=IdealPrismaticMaterial.raster(lunar.clone(),ideal.prepareForRaster(lunar.length),true);
    require(Arrays.equals(lm,l.renderColor(lunar.clone(),tables,Studio.PAPER)),"moonlit dispatch");
    require(Arrays.equals(lm,IdealPrismaticMaterial.raster(lunar.clone(),ideal.prepareForRaster(lunar.length),true)),"moonlit deterministic");
    int whites=0,blue=0,moonWhite=0;for(int i=0;i<lunar.length;i++){int k=Vision.ink(lm,i);require(k>=0&&k<6,"six inks");if(k==1&&Quality.luma(lunar[i])<=68)whites++;if(k==1&&Quality.luma(lunar[i])>185)moonWhite++;if(k==4)blue++;}
    require(whites==0&&blue>0&&moonWhite>0,"shadow guard and true blue/paper glints");
    int[] room=reflective(w,horizontal,false);
    require(IdealPrismaticMaterial.route(room,w,h)==3,"muted reflective blue/violet material "+w);
    require(IdealPrismaticMaterial.route(reflective(w,horizontal,true),w,h)==0,"gray reflective control");
    byte[] rm=IdealPrismaticMaterial.raster(room.clone(),ideal.prepareForRaster(room.length),3);
    require(Arrays.equals(rm,l.renderColor(room.clone(),tables,Studio.PAPER)),"reflective dispatch");
    require(Arrays.equals(rm,IdealPrismaticMaterial.raster(room.clone(),ideal.prepareForRaster(room.length),3)),"reflective determinism");
    int blueRoom=0,paperRoom=0;for(int i=0;i<room.length;i++){int inkRoom=Vision.ink(rm,i);require(inkRoom>=0&&inkRoom<6,"six inks");if(inkRoom==4)blueRoom++;if(inkRoom==1&&Quality.luma(room[i])>185)paperRoom++;if(inkRoom==1&&Quality.luma(room[i])<=68)throw new AssertionError("reflective shadow white");}
    require(blueRoom>0&&paperRoom>0,"reflective blue and real glints");

    int[] clash=complementary(w,horizontal,false);
    require(IdealPrismaticMaterial.route(clash,w,h)==4,"complementary warm/cool illumination "+w);
    require(IdealPrismaticMaterial.route(complementary(w,horizontal,true),w,h)==0,"gray light control");
    byte[] cm=IdealPrismaticMaterial.raster(clash.clone(),ideal.prepareForRaster(clash.length),4);
    require(Arrays.equals(cm,l.renderColor(clash.clone(),tables,Studio.PAPER)),"complementary dispatch");
    require(Arrays.equals(cm,IdealPrismaticMaterial.raster(clash.clone(),ideal.prepareForRaster(clash.length),4)),"complementary determinism");
    int goldClash=0,blueClash=0;for(int i=0;i<clash.length;i++){int k=Vision.ink(cm,i);require(k>=0&&k<6,"six inks");if(k==2)goldClash++;if(k==4)blueClash++;if(k==1&&Quality.luma(clash[i])<=68)throw new AssertionError("complementary shadow white");}
    require(goldClash>0&&blueClash>0,"retain warm gold and blue");

    int[] lamp=lantern(w,horizontal,false);
    require(IdealPrismaticMaterial.route(lamp,w,h)==5,"saturated cool atmosphere "+w);
    require(IdealPrismaticMaterial.route(lantern(w,horizontal,true),w,h)==0,"grayscale atmosphere negative");
    byte[] lm2=IdealPrismaticMaterial.raster(lamp.clone(),ideal.prepareForRaster(lamp.length),5);
    require(Arrays.equals(lm2,l.renderColor(lamp.clone(),tables,Studio.PAPER)),"lantern dispatch");
    require(Arrays.equals(lm2,IdealPrismaticMaterial.raster(lamp.clone(),ideal.prepareForRaster(lamp.length),5)),"lantern determinism");
    int bLamp=0,rLamp=0;for(int i=0;i<lamp.length;i++){int k=Vision.ink(lm2,i);require(k>=0&&k<6,"six inks");if(k==4)bLamp++;if(k==3)rLamp++;if(k==1&&Quality.luma(lamp[i])<=68)throw new AssertionError("lantern shadow white");}
    require(bLamp>0&&rLamp>0,"retain cool tones and real red accents");

   }

  }
  System.out.println("Prismatic palette family, negative controls, deterministic six-ink rendering and shadow protection verified.");
 }
}
