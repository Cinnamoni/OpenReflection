package org.openreflection.handoff;
import java.util.Arrays;
class RenderCheck{
 public static void main(String[] args){
  int[] p=new int[Photo.W*Photo.H];
  for(int i=0;i<p.length;i++){
   int g=(i%1200)*255/1199;
   p[i]=0xff000000|g<<16|((i/1200)*255/1599)<<8|g;
  }
  byte[] base=Photo.raster(p.clone());
  java.util.Set<Integer> hashes=new java.util.HashSet<>();
  for(int m=0;m<Render.modes.length;m++){
   int[] a=p.clone();byte[] raw=Render.raster(a,m,100);
   if(m==0)assert Arrays.equals(base,raw);
   hashes.add(Arrays.hashCode(raw));
   for(int i=0;i<a.length;i++){
    int code=(raw[i/2]>>((i%2==0)?4:0))&15;
    int j=0;while(j<6&&code!=Photo.codes[j])j++;
    assert j<6&&a[i]==Photo.palette[j];
   }
   int[] bars=new int[p.length];
   for(int i=0;i<p.length;i++)bars[i]=Photo.palette[(i%1200)/200];
   int[] test=bars.clone();Render.raster(test,m,100);
   assert Arrays.equals(test,bars);
   assert Render.small(test)[0]==Photo.palette[0];
  }
  assert hashes.size()==6;
  assert Arrays.equals(Render.raster(p.clone(),1,0),Render.raster(p.clone(),5,100));
  assert Render.adjust(0xffa08080,115,100,0)!=0xffa08080;
  assert Render.adjust(0xffa08080,100,100,0)==0xffa08080;
  int gray=Render.adjust(0xffa08080,0,100,0);assert (gray&255)==((gray>>8)&255);
  System.out.println("Six rendering modes, packing, solid primaries and adjustments passed");
 }
}
