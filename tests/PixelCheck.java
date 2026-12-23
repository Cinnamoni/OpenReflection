package org.openreflection.handoff;
import java.util.*;
class PixelCheck{
 public static void main(String[] args){
  assert Pixel.center(-1,1600,1200)==400;
  assert Pixel.center(1500,1600,1200)==800;
  assert Pixel.center(0,900,1200)==450;
  assert Pixel.center(600,1200,1200)==600;
  int[] grad=new int[1920000];
  for(int i=0;i<grad.length;i++)grad[i]=0xff000000|((i%1200)*255/1199<<16)|(i/1200*255/1599<<8)|110;
  Set<Integer> seen=new HashSet<>();
  for(int b:new int[]{2,4,5,8}){
   int[] a=grad.clone();Pixel.pc(a,b,100);
   for(int c:a){boolean ok=false;for(int ink:Photo.palette)if(c==ink)ok=true;assert ok;}
   int[] q=a.clone();byte[] packed=Render.raster(q,5,100);assert Arrays.equals(q,a);
   seen.add(Arrays.hashCode(packed));
  }
  assert seen.size()==4;
  int gallery=Arrays.asList(Pixel.filters).indexOf("Gallery");
  assert gallery==10;
  int previous=0;
  for(int i=0;i<256;i++){
   int source=0xff000000|i*0x010101;
   int c=Pixel.filter(source,gallery);
   int r=c>>16&255,g=c>>8&255,b=c&255;
   assert r>g&&g>b;
   assert Pixel.lum(c)>=previous;
   previous=Pixel.lum(c);
   assert Pixel.filter(source,0)==source;
  }
  assert Pixel.filter(0xffffffff,gallery)==0xfffef6e5;
  assert Pixel.filter(0xff000000,gallery)==0xff060504;
  assert (Pixel.filter(0xff2040c0,gallery)&255)>140;
  Set<Integer> filterHashes=new HashSet<>();
  for(int n=0;n<Pixel.filters.length;n++){
   int hash=0;
   for(int i=0;i<grad.length;i+=131){int v=Pixel.filter(grad[i],n);assert v>>>24==255;hash=31*hash+v;}
   filterHashes.add(hash);
  }
  assert filterHashes.size()==Pixel.filters.length;
  System.out.println("PC-98, palette, filters and framing limits passed");
 }
}
