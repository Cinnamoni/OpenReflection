package org.openreflection.handoff;
class OrchidVioletCheck {
 static int[] counts(int source){
   int c=Subjects.tone(Profile.ORCHID,source);
   int[] n=new int[6];
   for(int i=0;i<256;i++)n[Orchid.ink(c,i,100)]++;
   return n;
 }
 public static void main(String[] args){
   for(int c:new int[]{0xff00ffff,0xff16bafe,0xff0c1229,0xff808080,0xffffffff,0xff000000,0xff0000ff})
     assert Orchid.tone(c)==c;
   int[] v=counts(0xff6458ca);
   assert v[3]>=36&&v[4]>v[3]&&v[0]<26&&v[2]+v[5]==0;
   int[] m=counts(0xfff72ef2);
   assert m[3]>m[4]&&m[4]>80&&m[0]==0;
   int[] pink=counts(0xfffeb6fb);
   assert pink[1]>140&&pink[0]==0;
   System.out.println("Orchid lavender, pink, cyan, shadow and magenta passed");
 }
}
