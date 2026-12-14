package org.openreflection.handoff;
import java.util.*;
class ExtraCheck {
 public static void main(String[] args)throws Exception{
  Panel[] tables={OnceCheck.sentinel(),null,null,null,null,null};
  HashSet<Integer> distinct=new HashSet<>();
  for(int mode=20;mode<=24;mode++){
   Look v=new Look();v.mode=mode;v.auto=false;v.selectTable(0);
   assert !OptionGuide.description(4,ExtraDither.names[mode-20]).isEmpty();
   Look t=new Look();Look.restore(t,Look.encodeLook(v),tables);t.basic();
   assert t.mode==mode&&!t.auto;
   int[] small=new int[19200];Arrays.fill(small,0xffaaaaaa);
   byte[] probe=t.renderColor(small,tables,Studio.PAPER);
   for(byte b:probe)assert b==0:mode;
   assert t.selectedTable(tables)==tables[0];
   t.selectTable(-1);
   int[] p=new int[1920000];
   for(int i=0;i<p.length;i++)p[i]=Ultra.rgb(i%1200*255/1199,i/1200*255/1599,128);
   byte[] raw=t.renderColor(p,tables,Studio.PAPER);
   assert Arrays.equals(p,Studio.preview(raw,Photo.palette));
   assert distinct.add(Arrays.hashCode(raw));
   if(mode==21){
    for(byte b:raw)assert (b&0xee)==0;
    for(int i=0;i<p.length;i++)assert p[i]==p[i-i%3-(i/1200%3)*1200];
   }
   t.profile=Profile.MANGA;
   for(int i=0;i<small.length;i++)small[i]=0xff000000|((i*333333)&0xffffff);
   for(byte b:t.renderColor(small,tables,Studio.PAPER))assert (b&0xee)==0;
  }
  for(int m=11;m<=13;m++){
   final int id=m;
   assert Arrays.stream(ExtraDither.colour).anyMatch(n->n==id);
  }
  for(int[] rank:new int[][]{ExtraDither.rose,ExtraDither.arc})assert Arrays.stream(rank).distinct().count()==256;
  System.out.println("Five dither modes, monochrome, preview packing, presets, calibration and Sierra menu passed");
 }
}
