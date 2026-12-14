package org.openreflection.handoff;
import java.util.*;
class GeometryCheck {
 public static void main(String[] args)throws Exception{
  Set<Integer> hashes=new HashSet<>();
  Panel[] maps={OnceCheck.sentinel()};
  for(int mode=35;mode<=37;mode++){
   Look v=new Look();v.auto=false;v.mode=mode;
   for(int size=4;size<=32;size++){
    Geometry g=new Geometry(mode,size);
    for(int q=0;q<=256;q+=16){
     int count=0;
     for(int a:g.tile)if(a<q)count++;
     assert Math.abs(count-q*g.tile.length/256.)<=.51;
    }
    v.patternSize=size;v.texture=size%2;
    Look saved=new Look();Look.restore(saved,Look.encodeLook(v),maps);
    assert saved.patternSize==size&&saved.texture==v.texture&&saved.mode==mode;
   }
   v.patternSize=20;
   int[] p=new int[19200];Arrays.fill(p,0xff888888);
   assert hashes.add(Arrays.hashCode(v.renderColor(p,maps,Studio.PAPER)));
   v.selectTable(0);
   for(byte n:OnceCheck.run(v,maps,false))assert n==0;
   v.profile=Profile.MANGA;
   Arrays.fill(p,0xffbb7744);
   for(byte n:v.renderColor(p,maps,Studio.PAPER))assert (n&0xee)==0;
   System.out.println(Geometry.names[mode-35]+" coverage, presets, calibration and monochrome passed");
  }
 }
}
