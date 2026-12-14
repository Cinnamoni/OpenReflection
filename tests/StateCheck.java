package org.openreflection.handoff;
class StateCheck{
 static String report(int state,int flag){
  byte[] bytes={10,9,40,(byte)flag,72,(byte)state,82,3,88,89,90};
  return Info.describe(bytes,0,bytes.length);
 }
 public static void main(String[] args){
  for(int state=0;state<5;state++)for(int flag=0;flag<3;flag++){
   String s=report(state,flag);
   assert s.contains("Frame state: "+new String[]{"unknown","undefined","locked","unlocked","unknown"}[state]);
   assert s.contains("Personalized: "+new String[]{"no","yes","unknown"}[flag]);
   assert !s.contains("XYZ");
  }
  String s=Info.describe(new byte[]{10,0},0,2);
  assert s.contains("Frame state: not supplied")&&s.contains("Personalized: not supplied");
  System.out.println("State tests passed");
 }
}
