package org.openreflection.handoff;
import java.util.*;
class LabCheck {
 public static void main(String[] args){
  int[] inks=Studio.PAPER;
  byte[] chart=LabSheet.chart();
  int[] pixels=Studio.preview(chart,inks),patch=new int[54];
  for(int i=0;i<54;i++){
   int ox=60+180*(i%6),oy=80+160*(i/6),a=LabSheet.left[i],b=LabSheet.right[i];
   int r=0,g=0,blue=0,count=0;
   for(int y=oy+16;y<oy+144;y++)for(int x=ox+26;x<ox+154;x++){
    int c=pixels[y*1200+x];assert c==inks[a]||c==inks[b];
    if(c==inks[b]&&a!=b)count++;
    r+=Ultra.ch(c,16);g+=Ultra.ch(c,8);blue+=c&255;
   }
   assert count==4096*LabSheet.amount[i];
   patch[i]=Ultra.rgb(r/16384,g/16384,blue/16384);
  }
  int[] measured=LabSheet.check(patch);
  assert measured.length==51;
  for(int i=6;i<51;i++){
   int k=LabSheet.amount[i]*2;
   for(int s=0;s<=16;s+=8)
    assert LabSheet.mix(measured,LabSheet.left[i],LabSheet.right[i],LabSheet.right[i],8-k,k,0,s)==Ultra.ch(measured[i],s);
  }
  int[] bad=patch.clone();bad[51]=0xffffffff;
  try{LabSheet.check(bad);throw new AssertionError();}catch(IllegalArgumentException expected){}
  int[] previous=Ultra.table(measured).cells.clone();
  measured[7]=0xffa0a0a0;
  assert !Arrays.equals(previous,Ultra.table(measured).cells);
  byte[] out=new byte[Studio.SIZE];Arrays.fill(out,(byte)17);
  for(int i=0;i<6;i++){
   int x=i%2*608,y=i/2*560;
   LabSheet.place(out,chart,i,x,y);
   for(int j=0;j<480;j++)for(int k=0;k<296;k++)
    assert out[(LabSheet.top(i)+j)*600+LabSheet.start(i)/2+k]==chart[(y+j)*600+x/2+k];
  }
  assert Studio.preview(out,measured).length==1920000;
  assert Photo.count(new Photo().encode(out))>0;
  assert Photo.count(new Photo().encode(chart))>0;
  System.out.println("51 patches, all 45 mixture ratios, lighting guard, measured Ultra, tile placement and packing passed");
 }
}
