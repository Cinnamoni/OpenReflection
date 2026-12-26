// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class IdealMixedInkCheck {
 static void require(boolean ok,String message){if(!ok)throw new AssertionError(message);}
 static int[] fixture(int w,boolean warm,boolean dark){
  int[] colors={0xfff6d67b,0xfff4c87e,0xffeab06d,0xffdb7044,0xffd66044,0xffd1574b,
   0xffe4c5b1,0xffe6d0c3,0xffc2b4d5,0xffb5a0cd,0xffdcafcf,0xffe8deea,0xfff7f5f5,
   0xff666062,0xff424345,0xffd5d9e0};
  int h=w*4/3;int[] p=new int[w*h];for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=warm?0xffe4bd73:colors[x*colors.length/w];
   if(dark)c=Ultra.rgb((c>>16&255)/4,(c>>8&255)/4,(c&255)/4);p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  for(int c:new int[]{0xffeab06d,0xffc2b4d5,0xff812046,0xffe4c5b1,0xff303040,0xfffafafa,0xffd1574b}){
   float[] q=new float[6];IdealMixedInk.weights(c,4,.75f,.35f,72,16,q,0,new float[6]);
   float sum=0,rr=0,gg=0,bb=0;for(int i=0;i<6;i++){require(Float.isFinite(q[i])&&q[i]>=-.00001f,"physical nonnegative fraction");sum+=q[i];int ink=Studio.PAPER[i];rr+=q[i]*(ink>>16&255);gg+=q[i]*(ink>>8&255);bb+=q[i]*(ink&255);}
   require(Math.abs(sum-1)<.0001,"conserve six pigment fractions");
   if(Quality.luma(c)<=72)require(q[1]<.00001f,"deep dark white eliminated");
   if(c==0xffeab06d||c==0xffc2b4d5){
    double source=Math.atan2((c&255)-(c>>8&255),(c>>16&255)-(c>>8&255)),actual=Math.atan2(bb-gg,rr-gg);
    double d=Math.abs(source-actual);require(Math.min(d,2*Math.PI-d)<.03,"source hue in physical projection");
   }
  }
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]src=fixture(w,false,false);
   require(IdealMixedInk.accepts(IdealSamples.read(src,w,h)),"mixed hue gate");
   require(!IdealMixedInk.accepts(IdealSamples.read(fixture(w,true,false),w,h)),"gold monochrome excluded");
   require(!IdealMixedInk.accepts(IdealSamples.read(fixture(w,false,true),w,h)),"dark scene excluded");
   int[]a=src.clone();byte[]raw=IdealMixedInk.raster(a);
   require(Arrays.equals(raw,IdealMixedInk.raster(src.clone())),"deterministic");
   for(int i=0;i<a.length;i++)require(a[i]==Photo.palette[Vision.ink(raw,i)],"packed preview matches emitted pigments");
   int[]p=src.clone();Arrays.fill(p,0xfffafafa);byte[]white=IdealMixedInk.raster(p);
   for(int i=0;i<p.length;i++)require(Vision.ink(white,i)==1,"white glint unchanged");
   require(IdealMixedInkProof.rejection(src,raw,white)!=null,"reject erased colour/details");
  }
  System.out.println("Mixed ink: bounded four-anchor mixture, conserved fractions, source hue, dark white guard, deterministic six-ink packing and fallback passed");
 }
}
