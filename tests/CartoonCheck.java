package org.openreflection.handoff;
import java.io.*;
import java.util.Arrays;
class CartoonCheck {
 public static void main(String[] args)throws Exception{
  run(null);
  run(OpenInk.tables(null)[0]);
 }
 static void run(Panel panel){
  int[] p=new int[1200*1600];
  for(int i=0;i<p.length;i++){
   int x=i%1200,y=i/1200;
   p[i]=y<100?Photo.palette[x/200]:x==600?0xff484848:x<650?0xffffc8a4:0xff000000|(x-650)*255/549*65793;
  }
  Cartoon.prepare(p);
  Quality.enhance(p,0,0,1200,1600,32,6,true);
  int[] dup=p.clone();
  byte[] raw=Cartoon.raster(p,panel,100,90);
  assert Arrays.equals(raw,Cartoon.raster(dup,panel,100,90));
  int white=0,total=0;
  for(int i=0;i<p.length;i++){
   int x=i%1200,y=i/1200;
   int n=0;while(Photo.palette[n]!=p[i])n++;
   assert ((raw[i/2]>>((i%2==0)?4:0))&15)==Photo.codes[n];
   if(y<98)assert n==x/200;
   if(y>102&&y<1599){
    if(x==600)assert n==0;
    if(x>650){assert n<2;total++;white+=n;}
   }
  }
  assert Math.abs((double)white/total-.5)<.02;
  System.out.println("Cartoon inks, stroke, neutral gradient, repeatability and packing passed. Calibrated="+(panel!=null));
 }
}
