package org.openreflection.handoff;
import java.util.Arrays;
class PreviewCheck {
 public static void main(String[] args){
  Panel[] tables=new Panel[6];tables[3]=Panel.dawn();
  int count=0;
  for(int width:new int[]{300,600}){
   int height=width*4/3;
   int[] p=new int[width*height];
   for(int i=0;i<p.length;i++)p[i]=0xff000000|((i*17773)&0xffffff);
   assert FrameTools.width(p)==width;
   for(boolean mono:new boolean[]{false,true})for(int mode:mono?ExtraDither.mono:ExtraDither.colour){
    Look s=new Look();Look.frameDefault(s,false);s.selectTable(3);
    s.profile=mono?Profile.MANGA:Profile.STANDARD;
    s.mode=Math.max(mode,0);s.auto=mode<0;
    byte[] draft=s.renderColor(p.clone(),tables,Studio.PAPER);
    assert draft.length==p.length/2;
    assert Studio.unpack(draft,Photo.palette).length==p.length;
    try{Studio.preview(draft,Photo.palette);throw new AssertionError();}catch(IllegalArgumentException expected){}
    count++;
   }
   for(Profile profile:Profile.values()){
    Look s=new Look();Look.frameDefault(s,false);s.profile=profile;s.mode=0;
    int[] input=p.clone();profile.prepare(input,0,0,width,height,10,10);
    assert Studio.unpack(s.renderColor(input,tables,Studio.PAPER),Studio.PAPER).length==p.length;
    count++;
   }
  }
  System.out.println("Preview checks "+count);
 }
}
