package org.openreflection.handoff;
import java.util.*;
class OrderedCheck {
 public static void main(String[] args){
  Random random=new Random(14);
  for(int test=0;test<1024;test++){
   int c=SpectraRange.map(random.nextInt()|0xff000000);
   int[] sum=new int[3];
   for(int y=0;y<16;y++)for(int x=0;x<16;x++){
    int n=Regional.screen(c,x,y,100,false);
    assert n==Regional.screen(c,x+16,y+16,100,false);
    assert Regional.screen(c,x,y,0,false)==Regional.screen(c,0,0,0,false);
    for(int k=0;k<3;k++)sum[k]+=Photo.palette[n]>>(8*k)&255;
   }
   for(int k=0;k<3;k++)assert Math.abs(sum[k]/256.-(c>>(8*k)&255))<1.1;
  }
  int[] p=new int[19200];Arrays.fill(p,0xff800080);
  int[] q=p.clone();
  Regional.ordered(q,100,90,false);
  for(int c:q)assert c==Photo.palette[3]||c==Photo.palette[4];
  int[] original=p.clone();original[127]=0xffffffff;
  Regional.ordered(original,100,90,false);
  for(int i=0;i<q.length;i++)if(Math.abs(i-127)>1&&Math.abs(i-127)!=120)assert original[i]==q[i];
  for(int i=0;i<p.length;i++)p[i]=random.nextInt()|0xff000000;
  Panel[] tables=OpenInk.tables(null);
  Look v=new Look();v.auto=false;v.mode=Look.ORDERED;v.strength=100;
  for(int k=0;k<tables.length;k++){
   v.selectTable(k);
   byte[] actual=v.renderColor(p.clone(),tables,Studio.PAPER);
   int[] mapped=p.clone();
   Look.applyTable(mapped,tables[k]);
   Panel[] identity=tables.clone();identity[k]=tables[k].mappedInks();
   assert Arrays.equals(actual,v.renderColor(mapped,identity,Studio.PAPER));
  }
  v.profile=Profile.MANGA;
  for(byte b:v.renderColor(p.clone(),tables,Studio.PAPER))assert (b&0xee)==0;
  int[] full=new int[1920000];
  for(int i=0;i<full.length;i++){
   int x=i%1200;
   full[i]=x==550?0xff000000:x<600?0xff000000|x*255/599*0x010101:random.nextInt()|0xff000000;
  }
  byte[] raw=Regional.ordered(full,100,90,false);
  for(int i=0;i<full.length;i++){
   int code=(raw[i/2]>>((i&1)==0?4:0))&15;
   assert code<=6&&code!=4;
   if(i%1200<600)assert code<=1;
   if(i%1200==550)assert code==0;
   assert full[i]==Photo.palette[code==6?5:code==5?4:code];
  }
  System.out.println("Ordered coverage, no carry, calibration, magenta, monochrome and full raster passed");
 }
}
