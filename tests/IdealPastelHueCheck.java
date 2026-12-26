// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class IdealPastelHueCheck {
 static void require(boolean ok,String message){if(!ok)throw new AssertionError(message);}
 static int[] fixture(int w,boolean warm,boolean dark){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xffb9daff,0xffbccfff,0xffc5d8ff,0xffd6e9fe,0xffe5d0f0,0xffefddf2,0xfff7f6f8,0xffe8f1fb};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=colors[x*colors.length/w];
   if(warm)c=0xffefcea0;
   if(dark)c=Ultra.rgb((c>>16&255)/4,(c>>8&255)/4,(c&255)/4);
   p[y*w+x]=c;
  }
  return p;
 }
 public static void main(String[] args){
  for(int c:new int[]{0xffb9daff,0xffe5d0f0,0xffe9c6e9,0xffe5dfae,0xfffafafa,0xff303040}){
   float[] q=new float[6];IdealPastelHue.weights(c,8,.75f,.35f,q,0);
   float sum=0,dr=0,dg=0,db=0;
   for(int k=0;k<6;k++){require(Float.isFinite(q[k])&&q[k]>=-.00001f,"nonnegative fraction");sum+=q[k];int ink=Studio.PAPER[k];dr+=q[k]*(ink>>16&255);dg+=q[k]*(ink>>8&255);db+=q[k]*(ink&255);}
   require(Math.abs(sum-1)<.0001,"conserved pigment mass");
   int u=(c>>16&255)-(c>>8&255),v=(c&255)-(c>>8&255);
   if(Math.abs(u)+Math.abs(v)>0&&Math.hypot(dr-dg,db-dg)>.1)
    require(Math.abs(u*(db-dg)-v*(dr-dg))<.02,"source hue ray");
  }
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[] p=fixture(w,false,false);
   require(IdealPastelHue.accepts(IdealSamples.read(p,w,h)),"cool high-key gate");
   require(!IdealPastelHue.accepts(IdealSamples.read(fixture(w,true,false),w,h)),"warm control");
   require(!IdealPastelHue.accepts(IdealSamples.read(fixture(w,false,true),w,h)),"dark control");
   int[] a=p.clone();byte[]raw=IdealPastelHue.raster(a);
   require(Arrays.equals(raw,IdealPastelHue.raster(p.clone())),"deterministic mixture");
   for(int i=0;i<a.length;i++)require(a[i]==Photo.palette[Vision.ink(raw,i)],"packed display exact");
   int[]white=p.clone();Arrays.fill(white,0xfffafafa);byte[]pure=IdealPastelHue.raster(white);
   for(int i=0;i<white.length;i++)require(Vision.ink(pure,i)==1,"pure glints preserve white");
   // A bad alternative must return the exact prior packed result.
   require(IdealPastelHueProof.rejection(p,raw,pure)!=null,"proof rejects erased hue");
  }
  System.out.println("Pastel hue rays, conservation, negative controls, deterministic packing, white glints and proof fallback passed");
 }
}
