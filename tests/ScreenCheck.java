package org.openreflection.handoff;
import java.util.*;
class ScreenCheck {
 public static void main(String[] args)throws Exception{
  boolean[] seen=new boolean[256];
  for(int i=0;i<256;i++){int n=ScreenTone.rank(i%16,i/16);assert !seen[n];seen[n]=true;}
  Panel el=CalibrationCheck.fixture(3),soft=el.style(4,null);
  Panel[] tables={null,null,el,null,soft};
  assert soft.mapped(0xff202020)!=el.mapped(0xff202020);
  assert soft.mapped(0xffffdfdd)!=el.mapped(0xffffdfdd);
  for(int mode:new int[]{5,17,18}){
   Look v=new Look();v.mode=mode;v.auto=false;v.selectTable(4);
   Look t=new Look();Look.restore(t,Look.encodeLook(v),tables);
   assert t.mode==mode&&t.selectedTable(tables)==soft;
   int[] p=new int[1920000];Arrays.fill(p,0xff808080);t.selectTable(-1);
   byte[] raw=t.renderColor(p,tables,Studio.PAPER);
   assert Arrays.equals(p,Studio.preview(raw,Photo.palette));
   int white=0;for(int c:p)if(c==-1)white++;
   assert white==(mode==5?1920000:mode==18?967500:960000):white;
   if(mode==17)assert p[1201]==0xff000000&&p[0]==-1;
   if(mode==18)assert p[0]==-1&&p[1]==0xff000000;
   t.profile=Profile.MANGA;Arrays.fill(p,0xffddacee);
   for(byte b:t.renderColor(p,tables,Studio.PAPER))assert (b&0xee)==0;
  }
  System.out.println("Dot Tone, No Dithering, Bayer 16, Pastel Wash passed");
 }
}
