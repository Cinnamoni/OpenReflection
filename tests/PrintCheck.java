package org.openreflection.handoff;
import java.util.*;
class PrintCheck {
 public static void main(String[] args)throws Exception{
  Set<Integer> profiles=new HashSet<>(),patterns=new HashSet<>();
  Panel[] tables={OnceCheck.sentinel(),null,null,null,null,null};
  int[] patch=new int[19200];
  for(int i=0;i<patch.length;i++)patch[i]=Ultra.rgb(i%120*2,i/160*2,i%256);
  for(Profile style:Profile.values())if(!style.full()&&style.ordinal()>=Profile.CITY.ordinal()){
   int[] p=patch.clone();style.prepare(p,0,0,120,160,0,0);
   assert profiles.add(Arrays.hashCode(p)):style.title;
  }
  assert profiles.size()==12;
  assert Profile.NIGHT.ordinal()==6;
  for(int n=25;n<=34;n++){
   Look look=new Look();look.auto=false;look.mode=n;
   assert !OptionGuide.description(4,PrintDither.names[n-25]).isEmpty();
   Look t=new Look();Look.restore(t,Look.encodeLook(look),tables);
   assert !t.auto&&t.mode==n;
   int[] p=new int[1920000];
   for(int i=0;i<p.length;i++)p[i]=Ultra.rgb(i%1200*255/1199,i/1200*255/1599,(i/1200+i%1200)%256);
   byte[] raw=t.renderColor(p,tables,Studio.PAPER);
   assert Arrays.equals(p,Studio.preview(raw,Photo.palette));
   assert patterns.add(Arrays.hashCode(raw)):n;
   int[] flat=new int[19200];Arrays.fill(flat,0xff9c635a);
   t.renderColor(flat,tables,Studio.PAPER);
   int[] counts=new int[6];for(int c:flat)for(int k=0;k<6;k++)if(c==Photo.palette[k])counts[k]++;
   if(n==27){assert flat[0]!=flat[1]&&flat[0]==flat[121];Arrays.sort(counts);assert counts[4]==9600&&counts[5]==9600;}
   if(n==28||n==29){
    assert counts[n==28?1:0]==1920;
    Arrays.sort(counts);assert counts[4]==3840&&counts[5]==13440;
   }
   Arrays.fill(flat,0xffaaaaaa);t.selectTable(0);
   for(byte b:t.renderColor(flat,tables,Studio.PAPER))assert b==0:n;
   t.profile=Profile.MANGA;
   for(byte b:t.renderColor(patch.clone(),tables,Studio.PAPER))assert (b&0xee)==0;
  }
  boolean[] rank=new boolean[16];
  for(int i=0;i<16;i++){
   int k=PrintDither.threshold(30,i%4,i/4)/16;
   assert !rank[k];rank[k]=true;
  }
  System.out.println("10 new profiles and 10 print patterns, exact ratios, full output, presets and single pass passed");
 }
}
