package org.openreflection.handoff;
import java.util.*;
class DawnCheck {
 public static void main(String[] args){
  Panel d=Panel.dawn();Panel[] tables={null,null,null,d};
  assert d.mapped(0)==0xff000000&&d.mapped(-1)==-1;
  int last=-1;
  for(int k=0;k<256;k++){
   int mapped=d.mapped(k*65793);
   assert Cartoon.spread(mapped>>16&255,mapped>>8&255,mapped&255)==0;
   assert (mapped&255)>=last;last=mapped&255;
  }
  assert (d.mapped(0x808080)&255)==123;
  for(int k=0;k<64;k++){
   int input=k*255/63;
   int output=d.mapped(k*4*65793)&255;
   assert output<=input&&input-output<=6;
  }
  for(int j=0;j<6;j++){
   int c=d.component(j,0)<<16|d.component(j,1)<<8|d.component(j,2);
   assert d.choose(Panel.index(c))==j;
  }
  Look v=new Look();Look.frameDefault(v,false);v.selectTable(3);
  Look copy=new Look();Look.restore(copy,Look.encodeLook(v),tables);
  assert copy.selectedTable(tables)==d;
  int[] p=new int[19200];for(int i=0;i<p.length;i++)p[i]=Ultra.rgb(i%256,i/120,i%120);
  assert Arrays.equals(d.raster(p.clone(),100,0),copy.renderColor(p.clone(),tables,Studio.PAPER));
  copy.selectTable(-1);Look.restore(copy,Look.encodeLook(v),tables);assert copy.selectedTable(tables)==null;
  System.out.println("Dawn 6 palette, neutral ramp, direct rendering, presets and OFF passed");
 }
}
