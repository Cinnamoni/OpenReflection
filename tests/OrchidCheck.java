package org.openreflection.handoff;
class OrchidCheck {
 static int[] counts(int c){
  int[] n=new int[6];
  for(int y=0;y<16;y++)for(int x=0;x<16;x++){
   int k=Orchid.ink(c,ScreenTone.rank(x,y),100);
   if(c==0xffff00ff)assert k==(((x+y)&1)==0?3:4);
   n[k]++;
  }
  System.out.println(Integer.toHexString(c)+" "+java.util.Arrays.toString(n));
  return n;
 }
 public static void main(String[] args){
  int[] n=counts(0xffff00ff);assert n[3]==128&&n[4]==128;
  n=counts(0xffff99bb);assert n[1]>140&&n[3]>n[4]&&n[4]>0&&n[0]==0;
  n=counts(0xff440088);assert n[0]>40&&n[4]>n[3]&&n[3]>0;
  n=counts(0xffccaaff);assert n[1]>150&&n[4]>n[3]&&n[3]>0;
  for(int i=0;i<6;i++)assert counts(Photo.palette[i])[i]==256;
 }
}
