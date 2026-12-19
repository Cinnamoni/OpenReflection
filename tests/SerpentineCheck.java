// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;

class SerpentineCheck {
 static int[] render(int[] src,Panel[] bank,int mode,int strength,boolean mono){
  Look v=new Look();Look.frameDefault(v,true);v.auto=false;v.mode=mode;v.strength=strength;
  if(mono)v.profile=Profile.MANGA;
  v.selectTable(6);
  int[] p=src.clone();
  byte[] wire=v.renderColor(p,bank,Studio.PAPER);
  for(int i=0;i<p.length;i++){
   int id=Vision.ink(wire,i);
   assert p[i]==Photo.palette[id]&&(!mono||id<2);
  }
  return p;
 }
 static void washCheck(Panel[] bank){
  int w=1200;
  int[] src=new int[w*1600];
  Random noise=new Random(42);
  for(int i=0;i<src.length;i++){
   int x=i%w,y=i/w,n=noise.nextInt(21)-10;
   src[i]=y<800?Ultra.rgb(220+n,175+n,170+n):Ultra.rgb(x/5,90,115);
   if(x==420)src[i]=0xff241630;
  }
  src[300*w+420]=0xffffffff;
  int[] out=src.clone();
  InkWash.filter(out,65);
  long before=0,after=0;
  for(int y=5;y<790;y++){
   assert src[y*w+420]==out[y*w+420];
   for(int x=10;x<400;x++){
    before+=Math.abs((src[y*w+x]&255)-170);
    after+=Math.abs((out[y*w+x]&255)-170);
   }
  }
  assert after<before*.85;
  for(int x=10;x<1180;x++)assert Math.abs((out[1100*w+x]>>16&255)-(src[1100*w+x]>>16&255))<=1;
  Look v=new Look();Look.frameDefault(v,true);v.auto=false;v.mode=Serpentine.WASH;
  v.profile=Profile.KUWAHARA;
  assert v.preparationProfile()==Profile.STANDARD;
  v.profile=Profile.ANIME;
  v.smoothing=0;
  byte[] plain=v.renderColor(src.clone(),bank,Studio.PAPER);
  v.mode=Serpentine.FIRST;
  assert Arrays.equals(plain,v.renderColor(src.clone(),bank,Studio.PAPER));
  v.mode=Serpentine.WASH;v.smoothing=65;
  byte[] packed=v.renderColor(src.clone(),bank,Studio.PAPER);
  assert packed.length==960000&&!Arrays.equals(plain,packed);
  v.mode=Serpentine.FIRST;
  assert Arrays.equals(packed,v.renderColor(out,bank,Studio.PAPER));
  System.out.printf("Kuwahara + Jarvis: synthetic fill deviation reduced %.1f%%, strokes and glints intact%n",100.-100.*after/before);
 }
 public static void main(String[] args){
  Panel[] bank=OpenInk.tables(null);
  washCheck(bank);
  int[] src=new int[300*400];
  for(int i=0;i<src.length;i++)src[i]=Ultra.rgb(i%300*255/299,i/300*255/399,(i%300+i/300)%256);
  int[] baseline=render(src,bank,5,100,false);
  Set<Integer> hashes=new HashSet<>();
  for(int[] ids:new int[][]{ExtraDither.colour,ExtraDither.mono}){
   assert Serpentine.fromPicker(ids,ids.length)==Look.REGIONAL;
   assert Serpentine.fromPicker(ids,ids.length+1)==Look.ORDERED;
   assert Serpentine.fromPicker(ids,ids.length+2)==-1;
   for(int n=0;n<4;n++)assert Serpentine.fromPicker(ids,ids.length+3+n)==39+n;
  }
  for(int m=39;m<=41;m++){
   int[] full=render(src,bank,m,100,false);
   assert hashes.add(Arrays.hashCode(full));
   assert Arrays.equals(full,render(src,bank,m,100,false));
   assert Arrays.equals(baseline,render(src,bank,m,0,false));
   int[] half=render(src,bank,m,50,false);
   assert !Arrays.equals(full,half)&&!Arrays.equals(half,baseline);
   render(src,bank,m,100,true);
   int[] solids=new int[19200];
   for(int i=0;i<solids.length;i++)solids[i]=Photo.palette[i%6];
   int[] exact=solids.clone();
   assert Serpentine.raster(exact,m,100,80,false).length==9600;
   assert Arrays.equals(solids,exact);
  }
  int[] frame=new int[1200*1600];
  for(int i=0;i<frame.length;i++)frame[i]=src[i%src.length];
  for(int m=39;m<=42;m++){
   Look v=new Look();v.selectTable(6);v.mode=m;v.auto=false;v.strength=67;v.smoothing=38;
   Look restored=new Look();Look.restore(restored,Look.encodeLook(v),bank);
   assert restored.mode==m&&restored.calibration==6&&restored.strength==67&&restored.smoothing==38;
   int[] image=frame.clone();
   byte[] packed=restored.renderColor(image,bank,Studio.PAPER);
   assert packed.length==960000;
   for(int i=0;i<image.length;i++)assert image[i]==Photo.palette[Vision.ink(packed,i)];
  }
  int[] a=new int[19200],b=a.clone();
  Arrays.fill(a,0xff905544);Arrays.fill(b,0xffc07960);
  b[9000]=a[9000];
  Look.applyTable(a,bank[6]);Look.applyTable(b,bank[6]);
  assert a[9000]!=b[9000]:"local context must influence the blend";
  System.out.println("Adaptive blend, three kernels, stable IDs, wire and strength passed");
 }
}
