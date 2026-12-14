package org.openreflection.handoff;
import java.util.*;
class KuwaharaCheck {
 public static void main(String[] args)throws Exception{
  int[] p=new int[19200];
  for(int i=0;i<p.length;i++)p[i]=Photo.palette[i%120/20];
  int[] before=p.clone();
  Kuwahara.filter(p,0,0,120,160);
  assert Arrays.equals(p,before);
  byte[] raw=Kuwahara.render(p,null,100);
  assert Arrays.equals(p,before);
  for(int i=0;i<raw.length;i++)assert (raw[i]&255)==17*Photo.codes[i%60/10];
  for(int i=0;i<p.length;i++)p[i]=0xff000000|(i*87271&0xffffff);
  Kuwahara.filter(p,1,1,119,159);
  assert p[0]==0xff000000;
  raw=Kuwahara.render(p,null,100);
  for(int y=0;y<160;y+=2)for(int x=0;x<120;x+=2){
   int i=y*120+x;
   assert p[i]==p[i+1]&&p[i]==p[i+120]&&p[i]==p[i+121];
   assert raw[i/2]==raw[i/2+60]&&(raw[i/2]&15)==((raw[i/2]&255)>>4);
  }
  Look s=new Look();s.profile=Profile.KUWAHARA;s.auto=true;s.selectTable(0);
  for(byte n:OnceCheck.run(s,new Panel[]{OnceCheck.sentinel()},false))assert n==0;
  System.out.println("Kuwahara boundaries, native inks, pixel blocks and single calibration passed");
 }
}
