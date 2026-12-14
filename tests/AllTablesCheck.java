package org.openreflection.handoff;
import java.util.*;
class AllTablesCheck {
 static int checks;
 static void check(Look s,Panel[] tables,int index,int color){
  int[] p=new int[19200];Arrays.fill(p,color);
  s.selectTable(index);
  byte[] on=s.renderColor(p.clone(),tables,Studio.PAPER);
  String label=s.profile+" "+s.mode+" "+index+" pc="+s.pc;
  for(byte v:on)assert v==0:label;
  s.selectTable(-1);
  byte[] off=s.renderColor(p.clone(),tables,Studio.PAPER);
  assert !Arrays.equals(on,off):label;
  assert Arrays.equals(off,s.renderColor(p.clone(),new Panel[SpectraLooks.labels().length],Studio.PAPER)):label;
  checks++;
 }
 public static void main(String[] args)throws Exception{
  Panel sentinel=OnceCheck.sentinel(),other=CalibrationCheck.fixture(1);
  for(int index=0;index<SpectraLooks.labels().length;index++){
   Panel[] tables=new Panel[SpectraLooks.labels().length];Arrays.fill(tables,other);tables[index]=sentinel;
   for(boolean mono:new boolean[]{false,true})for(int m:mono?ExtraDither.mono:ExtraDither.colour){
    Look s=new Look();Look.frameDefault(s,false);s.profile=mono?Profile.MANGA:Profile.STANDARD;
    s.mode=Math.max(0,m);s.auto=m<0;
    check(s,tables,index,0xffaaaaaa);
    s.selectTable(index);s.resetDither();
    assert s.selectedTable(tables)==sentinel&&s.baselineMode();
    s.selectTable(-1);s.resetDither();assert s.selectedTable(tables)==null;
   }
   for(Profile style:Profile.values()){
    Look s=new Look();Look.frameDefault(s,false);s.profile=style;
    check(s,tables,index,0xffaaaaaa);
    if(style==Profile.ANIME)check(s,tables,index,0xffff0000);
   }
   Look pc=new Look();pc.pc=true;check(pc,tables,index,0xffaaaaaa);
   pc.selectTable(index);int[] thumb=new int[19200];Arrays.fill(thumb,0xffaaaaaa);
   pc.preparePC(thumb,tables);for(int pixel:thumb)assert pixel==Photo.palette[0];
  }
  Panel[] actual={null,null,null,Panel.dawn()};
  for(int mode:ExtraDither.mono){
   Look v=new Look();v.profile=Profile.MANGA;v.auto=mode<0;v.mode=Math.max(mode,0);v.selectTable(3);
   int[] p=new int[19200];for(int i=0;i<p.length;i++)p[i]=0xff000000|(i*16763&0xffffff);
   int[] mapped=p.clone();for(int i=0;i<p.length;i++)mapped[i]=actual[3].mapped(mapped[i]);
   byte[] raw=v.renderColor(p,actual,Studio.PAPER);v.selectTable(-1);
   assert Arrays.equals(raw,v.renderColor(mapped,actual,Studio.PAPER)):mode;
   for(byte b:raw)assert (b&0xee)==0;
  }
  System.out.println(checks+" table routing checks plus Dawn 6 Manga equivalence passed");
 }
}
