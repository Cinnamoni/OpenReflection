package org.openreflection.handoff;
import java.util.*;
class SpectraLooksCheck {
 public static void main(String[] args)throws Exception{
  Panel[] slots=OpenInk.tables(null);
  assert SpectraLooks.slot(24)==7&&SpectraLooks.slot(23)==6;
  for(int id:new int[]{1,16,32,33,34,36,37,38})assert SpectraLooks.slot(id)==SpectraLooks.slot(Skipper.ID);
  assert SpectraLooks.slot(39)==slots.length+7;
  for(int ink:Photo.palette)assert Balanced.map(ink)==ink;
  for(int i=0;i<256;i++){
   int grey=Ultra.rgb(i,i,i);
   assert Balanced.map(grey)==grey;
  }
  for(int rgb:new int[]{0x00ffff,0xff00ff,0x8000ff,0x20e0cf,0xceadff,0xff69b4,
      0xff8800,0x99ff00,0x8b4513,0xffdad0,0xffc396,0x808080}){
   int source=0xff000000|rgb,base=slots[0].mapped(source),mapped=slots[7].mapped(source);
   // Exact parent-node mapping is checked in DerivativeTableCheck.
   assert (mapped>>>24)==255;
   if(rgb==0x00ffff||rgb==0xff00ff)assert mapped!=base;
  }
  Set<Integer> fingerprints=new HashSet<>();
  int[] input=new int[19200];
  for(int i=0;i<input.length;i++)input[i]=0xff000000|(i*10667&0xffffff);
  int runs=0;
  for(int i=0;i<slots.length;i++){
   Panel p=slots[i];
   if(p==null)continue;
   assert p.mapped(-1)==slots[3].mapped(-1)&&p.mapped(0xff000000)==slots[3].mapped(0xff000000);
   int hash=0;
   for(int n=0;n<262144;n++){
    int c=Ultra.rgb((n>>12)*255/63,(n>>6&63)*255/63,(n&63)*255/63);
    assert p.choose(n)==slots[3].choose(n);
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
    if(ExperimentalDither.valid(mode)){
     assert Arrays.equals(on,ExperimentalDither.raster(input.clone(),p,mode,v.strength,v.edges(),mono,v.smartStrength)):i+" experimental "+mode;
     runs++;continue;
    }
    Look.applyTable(once,p);
    v.selectTable(-1);
    assert Arrays.equals(on,v.renderColor(once,slots,Studio.PAPER)):i+" "+mode;
    runs++;
   }
  }
  System.out.println(fingerprints.size()+" different LUTs and "+runs+" manual single-pass comparisons passed");
 }
}
