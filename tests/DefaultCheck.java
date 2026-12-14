package org.openreflection.handoff;
import java.util.*;
class DefaultCheck {
 public static void main(String[] args)throws Exception{
  int[] pixels=new int[19200];
  for(int i=0;i<pixels.length;i++)pixels[i]=0xff000000|(i*76171&0xffffff);
  for(boolean found:new boolean[]{false,true}){
   Panel[] tables={found?CalibrationCheck.fixture(3):null,null,null};
   Look v=new Look();Look.frameDefault(v,found);
   assert v.baselineMode()&&v.calibration==(found?0:-1);
   assert v.sharp==0&&v.clarity==0&&v.edge==0&&v.strength==100&&v.sat==100&&v.contrast==100;
   Look t=new Look();Look.restore(t,Look.encodeLook(v),tables);
   assert Look.encodeLook(t).equals(Look.encodeLook(v));
   t.filter=1;t.pc=true;t.bands[0]=23;
   Look.restore(t,Look.encodeLook(v),tables);
   assert Look.encodeLook(t).equals(Look.encodeLook(v));
   int[] test=pixels.clone();
   for(int i=0;i<test.length;i++)test[i]=Colour.tune(Render.adjust(Pixel.filter(test[i],t.filter),t.sat,t.contrast,t.bright),t.bands);
   t.profile.prepare(test,0,0,120,160,t.sharp,t.clarity);
   assert Arrays.equals(test,pixels);
   byte[] raw=t.renderColor(test,tables,Studio.PAPER);
   byte[] expected=found?tables[0].raster(pixels.clone(),100,0):Render.raster(pixels.clone(),0,100,0);
   assert Arrays.equals(raw,expected);
  }
  System.out.println("Neutral default, direct panel raster, preset persistence and fallback passed");
 }
}
