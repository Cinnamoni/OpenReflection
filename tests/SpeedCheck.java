package org.openreflection.handoff;
import java.util.*;
public class SpeedCheck{
 public static void main(String[] args){
  for(int limit:new int[]{20,244,509,512}){
   byte[] image=new byte[512789];new Random(15).nextBytes(image);
   for(int part=0;part<=Photo.count(image);part++){
    byte[] msg=Photo.message(image,part);int streak=0,pos=0;
    for(int i=0;pos<msg.length;i++){
     byte[] p=Photo.fragment(msg,i,limit);
     boolean q=Speed.quick(true,i,msg.length,limit);
     assert !Speed.quick(false,i,msg.length,limit);
     if(i==0||part==Photo.count(image))assert !q;
     streak=q?streak+1:0;assert streak<=7;
     for(int n=1;n<p.length;n++)assert msg[pos++]==p[n];
    }
    assert streak==0;
   }
  }
  int n=0;for(int i=0;i<119;i++)if(Speed.quick(true,i,60010,509))n++;
  System.out.println("Fast writes per full E13 part: "+n+" of 119");
  assert n==103;
  assert Speed.stats(102400,2000,10,2).contains("50.0 KiB/s");
 }
}
