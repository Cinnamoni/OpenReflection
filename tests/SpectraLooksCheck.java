package org.openreflection.handoff;
import java.util.*;
class SpectraLooksCheck {
 static void warmReference(){
  // Standard+ and Official pigment means, measured in normalized panel RGB.
  int[][] pairs={{42,31,24,41,22,12},{60,42,28,55,29,16},
      {193,143,131,207,147,134},{216,162,147,227,166,145},
      {244,216,171,246,213,156}};
  for(int[] v:pairs){
   int c=Ultra.rgb(v[0],v[1],v[2]),fixed=Prism.warmBalance(c);
   int before=0,after=0;
   for(int k=0;k<3;k++){
    before+=Math.abs(v[k]-v[k+3]);
    after+=Math.abs((fixed>>(16-8*k)&255)-v[k+3]);
   }
   assert after<before:Arrays.toString(v);
  }
  for(int c:new int[]{-1,0xff000000,0xff999999,0xff479eef,0xffb469ba,0xfff8d940,0xffed2036})
   assert Prism.warmBalance(c)==c;
 }
 static void standardPlus(Panel[] slots){
  warmReference();
  assert SpectraLooks.slot(32)==SpectraLooks.STANDARD_PLUS;
  Panel grid=slots[SpectraLooks.STANDARD_PLUS];
  Panel plus=grid.brightness(-5),base=Prism.base().brightness(-5);
  int last=-1,levels=0,original=0,prev=-1;
  for(int i=0;i<256;i++){
   int c=Ultra.rgb(i,i,i),a=plus.mapped(c),b=base.mapped(c)&255;
   int y=a&255;
   assert y>=last:"grey reversal at "+i;
   assert Math.abs((a>>16&255)-y)<=1&&Math.abs((a>>8&255)-y)<=1;
   if(i<96){
    if(y!=last)levels++;
    if(b!=prev)original++;
   }
   if(i>=16&&i<=80)assert y>b;
   last=y;prev=b;
  }
  assert levels>=original*2;
  for(int c:new int[]{0xff182448,0xff362046,0xff18391e,0xff482e18,0xff493530}){
   int a=plus.mapped(c),b=base.mapped(c);
   assert Cartoon.spread(a>>16&255,a>>8&255,a&255)>Cartoon.spread(b>>16&255,b>>8&255,b&255);
  }
  // Check the uneven grid intervals, including the final cell at white.
  for(int i=0;i<64;i++){
   int r=i*255/63,g=(63-i)*255/63,b=(i*13%64)*255/63;
   int c=Ultra.rgb(r,g,b);
   assert grid.mapped(c)==Prism.target(r,g,b,true);
   for(int k=0;k<3;k++)assert grid.target(c,k)==(grid.mapped(c)>>(16-8*k)&255);
  }
 }
 public static void main(String[] args)throws Exception{
  Panel[] slots=OpenInk.tables(null);
  standardPlus(slots);
  assert SpectraLooks.slot(24)==7&&SpectraLooks.slot(23)==6;
  assert SpectraLooks.slot(16)==slots.length;
  for(int ink:Photo.palette)assert Balanced.map(ink)==ink;
  for(int i=0;i<256;i++){
   int grey=Ultra.rgb(i,i,i);
   assert Balanced.map(grey)==grey;
  }
  for(int rgb:new int[]{0x00ffff,0xff00ff,0x8000ff,0x20e0cf,0xceadff,0xff69b4,
      0xff8800,0x99ff00,0x8b4513,0xffdad0,0xffc396,0x808080}){
   int source=0xff000000|rgb,base=slots[0].mapped(source),mapped=slots[7].mapped(source);
   int r=(rgb>>16&255)*63/255,g=(rgb>>8&255)*63/255,b=(rgb&255)*63/255;
   int node=Ultra.rgb(r*255/63,g*255/63,b*255/63);
   assert slots[7].mapped(node)==Balanced.measured(slots[0].mapped(node));
   // DKE blue has nonzero green, so the ideal RGB pigment hull is
   // inapplicable. Reprojection should move a mapped colour very little.
   int projected=Balanced.measured(mapped);
   for(int shift=0;shift<=16;shift+=8)
    assert Math.abs((mapped>>shift&255)-(projected>>shift&255))<=5:Integer.toHexString(rgb);
   if(rgb==0x00ffff||rgb==0xff00ff)assert mapped!=base;
  }
  Set<Integer> fingerprints=new HashSet<>();
  int[] input=new int[19200];
  for(int i=0;i<input.length;i++)input[i]=0xff000000|(i*10667&0xffffff);
  int runs=0;
  for(int i=0;i<slots.length;i++){
   Panel p=slots[i];
   assert p.mapped(-1)==slots[3].mapped(-1)&&p.mapped(0xff000000)==slots[3].mapped(0xff000000);
   int hash=0;
   for(int n=0;n<262144;n++){
    int c=Ultra.rgb((n>>12)*255/63,(n>>6&63)*255/63,(n&63)*255/63);
    assert p.choose(n)==(i==SpectraLooks.STANDARD_PLUS?Prism.base():Dke133.TABLE).choose(n);
    hash=31*hash+p.mapped(c);
   }
   assert fingerprints.add(hash);
   Look v=new Look();Look.frameDefault(v,false);v.selectTable(i);
   Look restored=new Look();Look.restore(restored,Look.encodeLook(v),slots);
   assert restored.selectedTable(slots)==p;
   for(boolean mono:new boolean[]{false,true})for(int mode:Serpentine.withModes(mono?ExtraDither.mono:ExtraDither.colour)){
    if(mode<0)continue;
    v.auto=false;v.profile=mono?Profile.MANGA:Profile.STANDARD;v.mode=mode;
    v.selectTable(i);
    byte[] on=v.renderColor(input.clone(),slots,Studio.PAPER);
    int[] once=input.clone();
    if(v.wash()){
     InkWash.filter(once,v.smoothing);
     v.mode=Serpentine.FIRST;
    }
    Look.applyTable(once,p);
    v.selectTable(-1);
    // Reuse the same palette while bypassing only the RGB mapping.
    Panel[] identity={p.mappedInks()};
    v.selectTable(0);
    assert Arrays.equals(on,v.renderColor(once,identity,Studio.PAPER)):i+" "+mode;
    runs++;
   }
  }
  System.out.println(fingerprints.size()+" different LUTs and "+runs+" manual single-pass comparisons passed");
 }
}
