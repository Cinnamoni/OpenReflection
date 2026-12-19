package org.openreflection.handoff;
import java.util.*;
class VividCheck {
 static double chroma(int c){double[] q=Colour.lab(c);return Math.hypot(q[1],q[2]);}
 static double hue(int c){double[] q=Colour.lab(c);return Math.atan2(q[2],q[1]);}
 public static void main(String[] args)throws Exception{
  for(int ink:Photo.palette)assert Vivid.tune(ink,ink)==ink;
  for(int c:new int[]{0xff000000,-1,0xffaaaaaa,0xffefd4b4,0xffa46a44,0xfffff6ee})
   assert Vivid.tune(c,0xff805577)==0xff805577;
  for(int c:new int[]{0xffbc3939,0xff4569bf,0xff48a84b,0xffcfcf44}){
   int out=Vivid.tune(c,c);
   assert chroma(out)>chroma(c):Integer.toHexString(c);
   assert Math.abs(hue(out)-hue(c))<.035;
  }
  Panel el=OnceCheck.sentinel(),vivid=el.style(3,null);
  assert vivid!=el;
  Panel[] panels={Panel.dawn(),null,el,null,null,vivid};
  Look v=new Look();v.selectTable(5);
  for(int mode:new int[]{0,1,2,3,4,5,9,11,12,13,15,17,18}){
   v.mode=mode;v.auto=mode==15;
   Look t=new Look();Look.restore(t,Look.encodeLook(v),panels);
   assert t.selectedTable(panels)==vivid;
   int[] p=new int[19200];Arrays.fill(p,0xffaaaaaa);
   byte[] raw=t.renderColor(p,panels,Studio.PAPER);
   for(byte b:raw)assert b==0:"double or missing transform "+mode;
   t.selectTable(-1);Look.restore(t,Look.encodeLook(v),panels);
   assert t.selectedTable(panels)==null;
  }
  v.profile=Profile.MANGA;assert v.selectedTable(panels)==vivid;
  Look.frameDefault(v,true);assert v.selectedTable(panels)==panels[0];
  Panel base=Panel.dawn();int before=base.mapped(0xffbc3939);
  Panel derived=base.style(3,null);assert base.mapped(0xffbc3939)==before;
  assert derived.mapped(0xffbc3939)!=before;
  System.out.println("Vivid 6 protection, gamut, presets and single-pass routing passed");
 }
}
