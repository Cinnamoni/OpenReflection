package org.openreflection.handoff;
import java.util.Random;
class InfoCheck{
 public static void main(String[] args){
  byte[] raw={8,1,18,3,65,66,67,26,6,8,2,16,3,24,5,34,6,8,1,16,0,24,9,58,2,16,85,82,3,88,89,90,114,4,10,2,77,77,120,1};
  byte[] p=new byte[66];
  p[0]=3;p[1]=2;p[4]=4;p[5]=60;p[6]=10;p[7]=58;
  System.arraycopy(raw,0,p,8,raw.length);p[8+raw.length]=90;p[9+raw.length]=(byte)(56-raw.length);
  Reply r=new Reply();String report=null;
  for(int n=0;n<4;n++){
   byte[] part=new byte[n==3?10:20];part[0]=(byte)(n==3?3:32+n);
   System.arraycopy(p,n*19,part,1,part.length-1);report=r.add(part);
  }
  assert report.contains("SUCCESS")&&report.contains("2.3.5")&&report.contains("1.0.9")&&report.contains("85%")&&report.contains("Panel code: 1");
  assert !report.contains("ABC")&&!report.contains("XYZ");
  assert Info.describe(new byte[]{10,123},0,2).contains("unrecognized");
  Random rand=new Random(8);
  for(int i=0;i<10000;i++){byte[] a=new byte[rand.nextInt(200)];rand.nextBytes(a);Info.describe(a,0,a.length);}
  System.out.println("Device info checks passed");
 }
}
