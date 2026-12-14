package org.openreflection.handoff;
import java.util.Arrays;
class InitCheck{
 public static void main(String[] args){
  Init i=new Init();byte[] id={1,2,3,4,5,6};
  assert Arrays.equals(i.begin(id,null),new byte[]{0,5,12,1,2,0,1,2,6,1,2,3,4,5,6});
  byte[] ext=new Init().begin(id,java.time.LocalDateTime.of(2026,12,13,0,0,59));
  assert Arrays.equals(ext,new byte[]{0,5,33,1,2,0,1,2,27,1,2,3,4,5,6,10,17,10,15,8,0,16,0,24,59,32,13,40,0,48,12,56,(byte)234,15,16,1});
  try{i.begin(id,null);throw new AssertionError();}catch(IllegalStateException expected){}
  for(int n=0;n<8;n++)assert i.accept((byte)(32+n),3)==null;
  assert i.accept((byte)0,4).contains("19 payload");
  Init other=new Init();other.begin(id,null);
  assert other.accept((byte)1,5).contains("sequence");
  assert other.accept((byte)0,1).contains("empty");
  assert other.accept((byte)0,2).contains("Final");
  System.out.println("Session framing checks passed");
 }
}
