package org.openreflection.handoff;
import java.util.*;
class OnceCheck {
 // A neutral grey maps to black once and white twice. Make the ink selector
 // independent of the target transform so it cannot conceal a second pass.
 static Panel sentinel()throws Exception{
  byte[] data=new byte[18+4*262144];
  for(int i=0;i<262144;i++){
   if(i==0)Arrays.fill(data,18+i*3,21+i*3,(byte)255);
   data[18+3*262144+i]=(byte)((i&~4161)==0?0:1);
  }
  var ctor=Panel.class.getDeclaredConstructor(byte[].class);
  ctor.setAccessible(true);return ctor.newInstance((Object)data);
 }
 static byte[] run(Look v,Panel[] tables,boolean high){
  int[] p=new int[19200];Arrays.fill(p,v.profile==Profile.ANIME?0xffaa8877:0xffaaaaaa);
  return v.renderColor(p,tables,Studio.PAPER);
 }
 public static void main(String[] args)throws Exception{
  Panel[] tables={sentinel(),sentinel(),sentinel()};
  for(int index=0;index<3;index++){
   Look v=new Look();Look.frameDefault(v,true);v.selectTable(index);
   String saved=Look.encodeLook(v);v.selectTable(-1);
   Look.restore(v,saved,tables);assert v.calibration==-1;
   Look.frameDefault(v,true);assert v.calibration==-1;
   Look other=new Look();Look.restore(other,Look.encodeLook(v),tables);assert other.calibration==-1;
   for(int mode:new int[]{15,0,1,2,3,4,5,9,11,12,13}){
    v.mode=mode;v.auto=mode>=15;
    for(Profile profile:Profile.values()){
     if(mode!=15&&profile!=Profile.STANDARD)continue;
     v.profile=profile;v.selectTable(index);
     byte[] once=run(v,tables,mode==15);
     v.selectTable(-1);
     byte[] off=run(v,tables,mode==15);
     assert Arrays.equals(off,run(v,new Panel[3],mode==15));
     int black=0;for(byte b:once)if(b==0)black++;
     assert black>once.length*.90&& !Arrays.equals(once,off):mode+" "+profile+" "+black;
    }
   }
  }
  System.out.println("Non-idempotent table and OFF checks passed");
 }
}
