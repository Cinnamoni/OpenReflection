package org.openreflection.handoff;
import java.util.*;
class SpectraLooksCheck {
 public static void main(String[] args)throws Exception{
  Panel[] slots=OpenInk.tables(null);
  Set<Integer> fingerprints=new HashSet<>();
  int[] input=new int[19200];
  for(int i=0;i<input.length;i++)input[i]=0xff000000|(i*10667&0xffffff);
  int runs=0;
  for(int i=6;i<slots.length;i++){
   Panel p=slots[i];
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
   for(boolean mono:new boolean[]{false,true})for(int mode:mono?ExtraDither.mono:ExtraDither.colour){
    if(mode<0)continue;
    v.auto=false;v.profile=mono?Profile.MANGA:Profile.STANDARD;v.mode=mode;
    v.selectTable(i);
    byte[] on=v.renderColor(input.clone(),slots,Studio.PAPER);
    int[] once=input.clone();Look.applyTable(once,p);
    v.selectTable(-1);
    assert Arrays.equals(on,v.renderColor(once,slots,Studio.PAPER)):i+" "+mode;
    runs++;
   }
  }
  Panel base=slots[3];slots[0]=base;slots[1]=CalibrationCheck.fixture(3);slots[2]=CalibrationCheck.fixture(4);
  for(int i=6;i<6+SpectraLooks.names.length;i++)slots[i]=base.derive(i-6,slots[1],slots[2]);
  for(int i=6;i<6+SpectraLooks.names.length;i++){
   assert slots[i].mapped(0xff9944dd)!=base.derive(i-6,null,null).mapped(0xff9944dd);
   Look v=new Look();Look.frameDefault(v,true);
   assert v.selectedTable(slots)==base;
   v.selectTable(i);v.selectTable(-1);assert v.selectedTable(slots)==null;
  }
  System.out.println(fingerprints.size()+" different LUTs and "+runs+" manual single-pass comparisons passed");
 }
}
