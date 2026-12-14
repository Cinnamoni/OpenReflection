package org.openreflection.handoff;
import java.util.*;
public class PhotoCheck{
 public static void main(String[] args)throws Exception{
  int[] p=new int[1920000];for(int i=0;i<p.length;i++)p[i]=Photo.palette[i%1200/200];
  byte[] r=Photo.raster(p);
  for(int i=0;i<r.length;i++)assert (r[i]&255)==Photo.codes[i%600/100]*17;
  assert Photo.crc("123456789".getBytes())==0x2189;
  for(int t=0;t<2;t++){
   if(t==1)new Random(64).nextBytes(r);
   byte[] e=new Photo().encode(r);
   if(args.length>0){java.nio.file.Files.write(java.nio.file.Paths.get(args[0]+t+".raw"),r);java.nio.file.Files.write(java.nio.file.Paths.get(args[0]+t+".enc"),e);}
   for(int i=0;i<Photo.count(e);i++){
    byte[] m=Photo.message(e,i);
    if(i==0)assert m.length==60010&&m[7]==(byte)130&&m[8]==(byte)234&&m[9]==96;
    int pos=0;
    for(int j=0;pos<m.length;j++){
     byte[] a=Photo.fragment(m,j,509);assert a.length<=509&&(a[0]&7)==(j&7);
     for(int k=1;k<a.length;k++)assert a[k]==m[pos++];
     assert (a[0]&32)==(pos==m.length?0:32);
    }
   }
   assert Photo.message(e,Photo.count(e))[5]==10;
  }
  System.out.println("Photo checks passed");
 }
}
