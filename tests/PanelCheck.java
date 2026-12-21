package org.openreflection.handoff;
import java.io.*;
class PanelCheck{
 // Match the old identity grid and quantizer without the new fast path.
 static Panel reference(int[] inks,boolean painter){
  int size=64*64*64;
  byte[] data=new byte[18+4*size];
  for(int n=0;n<6;n++)for(int k=0;k<3;k++)
   data[3*n+k]=(byte)(inks[n]>>(16-8*k));
  for(int i=0;i<size;i++){
   int r=i>>12,g=i>>6&63,b=i&63,pos=18+3*i;
   data[pos]=(byte)(r*255/63);
   data[pos+1]=(byte)(g*255/63);
   data[pos+2]=(byte)(b*255/63);
   int best=Integer.MAX_VALUE,pick=0;
   for(int j=0;j<6;j++){
    int ink=inks[j];
    int dr=8*r+3-2*(ink>>16),dg=8*g+3-2*(ink>>8&255),db=8*b+3-2*(ink&255);
    int luma=5*dr+7*dg+8*db;
    int score=painter?75*(5*dr*dr+7*dg*dg+8*db*db)+2*luma*luma:dr*dr+dg*dg+db*db;
    if(score<best){best=score;pick=j;}
   }
   data[18+3*size+i]=(byte)pick;
  }
  return Panel.interpolatedGrid(data).importedGrid();
 }
 static void communityTable(Panel fast,Panel old){
  assert fast.usesVerifiedGrid()==old.usesVerifiedGrid();
  for(int n=0;n<6;n++)for(int k=0;k<3;k++)assert fast.component(n,k)==old.component(n,k);
  for(int i=0;i<262144;i++)assert fast.choose(i)==old.choose(i);
  // Exhaust the whole 24-bit RGB space, including the uneven grid boundaries.
  for(int rgb=0;rgb<=0xffffff;rgb++)
   assert fast.mapped(rgb)==old.mapped(rgb):Integer.toHexString(rgb);
  int[] p=new int[19200];
  java.util.Random random=new java.util.Random(91);
  for(int i=0;i<p.length;i++)p[i]=random.nextInt()|0xff000000;
  for(int amount=-15;amount<=15;amount++){
   Panel a=fast.brightness(amount),b=old.brightness(amount);
   for(int rgb=0;rgb<=0xffffff;rgb+=2053){
    int c=rgb|0xff000000;
    assert a.mapped(c)==b.mapped(c);
    for(int k=0;k<3;k++)assert a.target(c,k)==b.target(c,k);
   }
   if(amount%5==0){
    assert java.util.Arrays.equals(a.raster(p.clone(),100,70),b.raster(p.clone(),100,70));
    assert java.util.Arrays.equals(a.monoFloyd(p.clone()),b.monoFloyd(p.clone()));
   }
  }
  for(int mode:new int[]{0,Look.REGIONAL,Look.ORDERED,Look.GRADIENTS,Look.OFFICIAL}){
   Look s=new Look();s.selectTable(0);s.auto=false;s.mode=mode;
   assert java.util.Arrays.equals(s.renderColor(p.clone(),new Panel[]{fast},Studio.PAPER),
       s.renderColor(p.clone(),new Panel[]{old},Studio.PAPER)):"mode "+mode;
  }
  for(Profile profile:Profile.values()){
   Look s=new Look();s.selectTable(0);s.auto=true;s.profile=profile;
   assert java.util.Arrays.equals(s.renderColor(p.clone(),new Panel[]{fast},Studio.PAPER),
       s.renderColor(p.clone(),new Panel[]{old},Studio.PAPER)):profile;
  }
 }
 static void communityPreview(){
  Panel painter=CommunityPalettes.painter(),esp32=CommunityPalettes.esp32();
  assert painter==CommunityPalettes.painter()&&esp32==CommunityPalettes.esp32();
  communityTable(painter,reference(new int[]{0,0xffffff,0xffff00,0xff0000,0x0000ff,0x00ff00},true));
  communityTable(esp32,reference(new int[]{0,0xffffff,0xe6e600,0xcc0000,0x0033cc,0x00cc00},false));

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
  System.out.println("Community RGB, brightness, selectors, render modes and lazy cache checks passed");
 }
 public static void main(String[] args)throws Exception{
  communityPreview();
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
   assert table.mapped(-1)==-1;
   assert table.mapped(0xff000000)==0xff000000;
  }
  System.out.println("Full raster, wire codes, endpoints, six inks, mixture response and reset passed");
 }
}
