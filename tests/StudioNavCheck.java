package org.openreflection.handoff;
class StudioNavCheck {
 public static void main(String[] args){
  boolean[] seen=new boolean[10];
  assert java.util.Arrays.equals(StudioNav.initial(),new int[]{0,3,1,4,5,8});
  assert StudioNav.group(5)==4&&StudioNav.group(4)==3&&StudioNav.group(6)==5;
  assert StudioNav.labels[4].equals("Calibration")&&StudioNav.tools[4].length==1;
  assert StudioNav.tools.length==6&&StudioNav.icons.length==6&&StudioNav.labels.length==6;
  for(int g=0;g<6;g++)for(int tab:StudioNav.tools[g]){
   assert !seen[tab]&&StudioNav.group(tab)==g;
   seen[tab]=true;
  }
  for(int t=0;t<9;t++)assert seen[t];
  assert !seen[9]&&StudioNav.group(9)==1;
  assert StudioNav.columns(360,1)==3&&StudioNav.columns(360,1.3f)==2&&StudioNav.columns(320,1.5f)==1;
  Look s=new Look();Look.frameDefault(s,true);
  for(int t=0;t<10;t++)assert !StudioNav.changed(s,t);
  s.profile=Profile.ANIME;assert StudioNav.changed(s,1)&&!StudioNav.changed(s,7);
  s.setEdges(23);assert StudioNav.changed(s,7);
  s.setEdges(StudioNav.neutral(s,7,2,false));assert !StudioNav.changed(s,7);
  s.bands[7]=8;assert StudioNav.changed(s,3);
  s.texture=1;assert StudioNav.changed(s,8);
  s.strength=50;assert StudioNav.changed(s,4);
  assert StudioNav.neutral(s,4,0,true)==16&&StudioNav.neutral(s,4,0,false)==100;
  System.out.println("Navigation coverage, browser breakpoints, edit markers and resets passed");
 }
}
