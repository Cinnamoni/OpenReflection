package org.openreflection.handoff;
import java.io.*;
class PanelCheck{
 public static void main(String[] args)throws Exception{
  assert Panel.index(0xffff0000)==63*4096;
  assert Panel.index(0xff00ff00)==63*64;
  assert Panel.index(0xff0000ff)==63;
  Panel[] tables=OpenInk.tables(null);
  int[] p=new int[1920000];
  java.util.Random random=new java.util.Random(6);
  for(int i=0;i<p.length;i++)p[i]=random.nextInt()|0xff000000;
  byte[] raw=tables[0].raster(p,100,70);
  assert raw.length==960000;
  for(int i=0;i<p.length;i++){
   int code=(raw[i/2]>>((i&1)==0?4:0))&15;
   int j=0;while(Photo.palette[j]!=p[i])j++;
   assert code==Photo.codes[j];
  }
  int[] chart=java.util.Arrays.copyOf(Studio.PAPER,51);
  for(int i=6;i<51;i++){
   int a=chart[LabSheet.left[i]],b=chart[LabSheet.right[i]],t=LabSheet.amount[i];
   for(int s=0;s<=16;s+=8)chart[i]|=(((a>>>s&255)*(4-t)+(b>>>s&255)*t+2)/4)<<s;
  }
  int probe=0xff805069;
  int old=OpenInk.tables(chart)[0].mapped(probe);
  for(int j=6;j<51;j++)chart[j]+=15<<16;
  assert (OpenInk.tables(chart)[0].mapped(probe)>>16&255)<(old>>16&255);
  int[] solids=Studio.PAPER.clone();
  solids[3]-=20<<16;
  assert OpenInk.tables(solids)[0].mapped(0xffdf2010)!=tables[0].mapped(0xffdf2010);
  assert OpenInk.tables(null)[0].mapped(probe)==tables[0].mapped(probe);
  for(Panel table:tables){
   assert table.mapped(-1)==-1;
   assert table.mapped(0xff000000)==0xff000000;
  }
  System.out.println("Full raster, wire codes, endpoints, six inks, mixture response and reset passed");
 }
}
