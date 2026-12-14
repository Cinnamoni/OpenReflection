package org.openreflection.handoff;
import java.util.*;
class CalibrationCheck {
 // Constant synthetic lookup tables make it easy to check routing independently
 // of vendor files. Only tests instantiate Panel directly.
 static Panel fixture(int ink)throws Exception{
  byte[] data=new byte[50+4*262144];
  int color=Photo.palette[ink];
  for(int i=0;i<262144;i++){
   for(int k=0;k<3;k++)data[50+i*3+k]=(byte)(color>>(16-8*k));
   data[50+3*262144+i]=(byte)ink;
  }
  var ctor=Panel.class.getDeclaredConstructor(byte[].class);
  ctor.setAccessible(true);return ctor.newInstance((Object)data);
 }
 public static void main(String[] args)throws Exception{
  Panel[] panels={fixture(0),fixture(1),fixture(3)};
  for(int i=0;i<3;i++){
   Look v=new Look();v.calibration=i;v.mode=6+i;v.auto=false;
   String old=Look.encodeLook(v);old=old.substring(0,old.length()-2);
   Look.restore(v,old,panels);assert v.auto&&v.mode==0&&v.calibration==i;
   for(int mode:new int[]{-1,0,1,2,3,4,5,9}){
    v.auto=mode<0;v.mode=Math.max(0,mode);
    Look saved=new Look();Look.restore(saved,Look.encodeLook(v),panels);
    assert saved.calibration==i&&saved.mode==v.mode&&saved.auto==v.auto;
    int[] p=new int[19200];Arrays.fill(p,0xff888888);
    saved.renderColor(p,panels,Studio.PAPER);
    assert p[0]==Photo.palette[i==2?3:i]:i+" "+mode;
   }
   int[] p=new int[19200];Arrays.fill(p,0xff888888);
   v.auto=true;v.mode=0;
   v.renderColor(p,panels,Studio.PAPER);
   if(i<2)assert p[0]==Photo.palette[i];
   v.profile=Profile.MANGA;
   for(byte b:v.renderColor(p,panels,Studio.PAPER))assert (b&0xee)==0;
  }
  System.out.println("Calibration routing, manual dither, Ultra, Manga and legacy preset checks passed");
 }
}
