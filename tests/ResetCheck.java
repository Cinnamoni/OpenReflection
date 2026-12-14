package org.openreflection.handoff;
class ResetCheck {
 public static void main(String[] args)throws Exception{
  Panel[] tables={CalibrationCheck.fixture(0),null,null,Panel.dawn()};
  for(boolean off:new boolean[]{true,false}){
   Look base=new Look();base.tablesOff=off;Look.frameDefault(base,true);
   for(int old:new int[]{10,14,16}){
    Look source=new Look();source.mode=old;source.auto=old==16;source.profile=Profile.ANIME;
    source.calibration=3;source.filter=1;source.ev=3;source.wr=20;source.clarity=77;
    String data=Look.encodeLook(source)+"100,100,90,95,95,";
    Look result=new Look();result.tablesOff=off;Look.restore(result,data,tables);
    if(old!=16){
     assert result.auto&&result.mode==0&&result.profile==Profile.ANIME;
     assert result.calibration==(off?-1:3)&&result.ev==3;
     Look.frameDefault(result,true);
    }
    assert Look.encodeLook(result).equals(Look.encodeLook(base));
   }
  }
  System.out.println("Default, OFF and retired preset migration passed");
 }
}
