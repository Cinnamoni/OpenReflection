package org.openreflection.handoff;
import java.nio.charset.StandardCharsets;
class Check {
 public static void main(String[] args) {
  byte[] ad={0,17,34,51,(byte)170,(byte)255,77};
  for(String s:new String[]{"00112233AAFF","\002en00112233aaff","\002no00112233aAfF\0"}){
   byte[] id=Identity.read(s.getBytes(StandardCharsets.UTF_8));
   if(!Identity.matches(id,ad)||Identity.matches(id,new byte[12])||Identity.matches(id,new byte[5]))throw new Error(s);
  }
  for(String s:new String[]{"","000","\002en00112233aafZ","00112233ffffe","\005en"}){
   if(Identity.read(s.getBytes(StandardCharsets.UTF_8))!=null)throw new Error(s);
  }
  if(Identity.matches(null,ad)||Identity.matches(new byte[6],null))throw new Error();
  System.out.println("Identity checks passed");
 }
}
