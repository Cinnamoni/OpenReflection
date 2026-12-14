package org.openreflection.handoff;
import java.util.Arrays;
class OpenCheck{
 static boolean allowed(int type,int personalized,int lock,int status){
  Reply r=new Reply();
  r.add(new byte[]{0,3,2,0,(byte)status,4,8,10,6,8,(byte)type,40,(byte)personalized,72,(byte)lock});
  return r.eligible;
 }
 public static void main(String[] args){
  Reply r=new Reply();r.add(new byte[]{0,3,2,0,0,4,6,10,4,8,3,40,0});assert r.eligible;
  assert allowed(3,0,3,0);
  assert !allowed(3,0,2,0)&&!allowed(3,1,3,0)&&!allowed(3,0,3,1)&&!allowed(4,0,3,0);
  r=new Reply();r.add(new byte[]{0,3,2,0,0,4,4,10,2,8,3});assert !r.eligible;
  Init i=new Init();assert Arrays.equals(i.openRequest(),new byte[]{0,5,7,1,2,0,2,2,1,2});
  try{i.openRequest();throw new AssertionError();}catch(IllegalStateException ok){}
  assert new Reply(true).add(new byte[]{0,3,2,0,0}).contains("Open authentication: SUCCESS");
  assert new Reply(true).add(new byte[]{0,3,2,0,5}).contains("PERMISSION_ERROR");
  System.out.println("Open mode tests passed");
 }
}
