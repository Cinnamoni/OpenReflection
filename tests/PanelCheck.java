package org.openreflection.handoff;
import java.io.*;
class PanelCheck{
 static void cachePreview(){
  Panel painter=Skipper.table(),esp32=Panel.dawn().derive(1);
  // The per-worker memo must survive growing the immutable bank, but never
  // reuse old content when a calibration is replaced, removed, or reinstalled.
  PanelBank initial=new PanelBank(new Panel[]{Panel.dawn(),null,null});
  RasterMemo memo=new RasterMemo(64);
  java.util.Map<String,Integer> standard=java.util.Collections.singletonMap("Color",1);
  java.util.Map<String,Integer> photo=java.util.Collections.singletonMap("Color",37);
  java.util.Map<String,Integer> e6=java.util.Collections.singletonMap("Color",38);
  byte[] a={1,2},b={3,4},c={5,6};
  assert memo.find(standard,initial.generation)==null;
  memo.save(standard,a);
  Panel[] next=initial.panels.clone();next[1]=painter;
  PanelBank one=initial.withLazyTables(next);
  assert initial.panels[1]==null&&one.panels[1]==painter;
  assert memo.find(standard,one.generation)==a;
  assert memo.find(photo,one.generation)==null;memo.save(photo,b);
  next=one.panels.clone();next[2]=esp32;
  PanelBank two=one.withLazyTables(next);
  assert one.panels[2]==null&&two.panels[2]==esp32;
  assert memo.find(standard,two.generation)==a&&memo.find(photo,two.generation)==b;
  assert memo.find(e6,two.generation)==null;memo.save(e6,c);
  assert memo.find(e6,two.generation)==c;
  assert memo.find(standard,new PanelBank(two.panels).generation)==null;
  memo.save(standard,a);
  PanelBank replaced=two.withLazyTables(new Panel[]{painter,painter,esp32});
  assert replaced.generation!=two.generation;
  assert memo.find(standard,replaced.generation)==null;
  assert two.withLazyTables(new Panel[]{two.panels[0],null,esp32}).generation!=two.generation;
  System.out.println("Independent calibration lazy cache checks passed");
 }
 public static void main(String[] args)throws Exception{
  cachePreview();
  assert Panel.index(0xffff0000)==63*4096;
  assert Panel.index(0xff00ff00)==63*64;
  assert Panel.index(0xff0000ff)==63;
  Panel[] tables=OpenInk.tables(null);
  int[] p=new int[1920000];
  java.util.Random random=new java.util.Random(6);
  for(int i=0;i<p.length;i++)p[i]=random.nextInt()|0xff000000;
  byte[] raw=tables[1].raster(p,100,70);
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
  int old=OpenInk.tables(chart)[1].mapped(probe);
  for(int j=6;j<51;j++)chart[j]+=15<<16;
  assert (OpenInk.tables(chart)[1].mapped(probe)>>16&255)<(old>>16&255);
  int[] solids=Studio.PAPER.clone();
  solids[3]-=20<<16;
  assert OpenInk.tables(solids)[1].mapped(0xffdf2010)!=tables[1].mapped(0xffdf2010);
  assert OpenInk.tables(null)[1].mapped(probe)==tables[1].mapped(probe);
  for(Panel table:tables){
   if(table==null)continue;
   assert table.mapped(-1)==-1;
   assert table.mapped(0xff000000)==0xff000000;
  }
  System.out.println("Full raster, wire codes, endpoints, six inks, mixture response and reset passed");
 }
}
