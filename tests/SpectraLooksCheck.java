package org.openreflection.handoff;
import java.util.*;
class SpectraLooksCheck {
 private static void metadataChecks(Panel[] slots){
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
  }
  System.out.println(fingerprints.size()+" different LUTs passed");
 }
 private static void renderChecks(Panel[] slots,int part)throws Exception{
  int[] input=new int[19200];
  for(int i=0;i<input.length;i++)input[i]=0xff000000|(i*10667&0xffffff);
  int runs=0;
  for(int i=0;i<slots.length;i++){
   if(part>=0&&i%4!=part)continue;
   Panel p=slots[i];
   if(p==null)continue;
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
  System.out.println(runs+" manual single-pass comparisons passed");
 }
 public static void main(String[] args)throws Exception{
  if(args.length==1&&args[0].equals("--list")){
   System.out.println("metadataChecks render0 render1 render2 render3");return;
  }
  Panel[] slots=OpenInk.tables(null);
  if(args.length==0){metadataChecks(slots);renderChecks(slots,-1);return;}
  if(args.length!=1)throw new IllegalArgumentException("Expected one test group");
  if(args[0].equals("metadataChecks"))metadataChecks(slots);
  else if(args[0].matches("render[0-3]"))renderChecks(slots,args[0].charAt(6)-'0');
  else throw new IllegalArgumentException("Unknown test group "+args[0]);
 }
}
