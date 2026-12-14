package org.openreflection.handoff;
import java.util.*;
class FullCheck {
 public static void main(String[] args)throws Exception{
  assert Math.abs(FullPalette.lab[9][0]-53.24)<.01;
  Set<Integer> hashes=new HashSet<>();
  for(Profile s:Profile.values())if(s.full()){
   Look view=new Look();view.profile=s;view.auto=true;view.strength=85;
   int[] p=new int[19200];
   for(int i=0;i<p.length;i++)p[i]=i%12<6?FullPalette.reference[i%6]:Photo.palette[i%6];
   byte[] raw=view.renderColor(p,new Panel[0],Studio.PAPER);
   for(int i=0;i<p.length;i++){
    assert p[i]==Photo.palette[i%6];
    assert ((raw[i/2]>>((1-i%2)*4))&15)==Photo.codes[i%6];
   }
   for(int i=0;i<p.length;i++)p[i]=0xff000000|(i*76321&0xffffff);
   int[] copy=p.clone();
   raw=view.renderColor(p,new Panel[0],Studio.PAPER);
   assert hashes.add(Arrays.hashCode(raw));
   assert Arrays.equals(raw,view.renderColor(copy,new Panel[0],Studio.PAPER));
   view.selectTable(0);
   for(byte v:OnceCheck.run(view,new Panel[]{OnceCheck.sentinel()},false))assert v==0;
   System.out.println(s.title+" palette, repeatability, packing and single calibration passed");
  }
  assert hashes.size()==3;
 }
}
