package org.openreflection.handoff;
import java.util.*;
class PaperCheck {
 public static void main(String[] args){
  int[] inks=Studio.PAPER;
  Look v=new Look();double[] q=new double[3];
  for(int c:inks){
   Paper.lab(c,q);assert c==Paper.rgb(q[0],q[1],q[2]);
  }
  int[] gradient=new int[1920000];
  for(int i=0;i<gradient.length;i++)gradient[i]=Ultra.rgb(i%1200*255/1199,i/1200*255/1599,i%256);
  int[] neutral=gradient.clone();Paper.tone(neutral,v,inks);assert Arrays.equals(neutral,gradient);
  int[] extremes={0xff000000,0xffffffff};v.range=100;Paper.tone(extremes,v,inks);
  for(int i=0;i<2;i++){
   Paper.lab(extremes[i],q);double measured=q[0];Paper.lab(inks[i],q);assert Math.abs(q[0]-measured)<.4;
  }
  v.ev=2;v.curve=25;v.range=35;v.auto=false;v.protect=true;
  Paper.tone(gradient,v,inks);
  assert !Arrays.equals(neutral,gradient);
  Set<Integer> seen=new HashSet<>();
  for(int mode=11;mode<=13;mode++){
   v.mode=mode;
   Look restored=new Look();Look.restore(restored,Look.encodeLook(v),new Panel[3]);
   assert Look.encodeLook(restored).equals(Look.encodeLook(v));
   int[] p=gradient.clone();
   byte[] raw=restored.renderColor(p,new Panel[3],inks);
   assert Arrays.equals(p,Studio.preview(raw,Photo.palette));
   assert seen.add(Arrays.hashCode(raw));
   restored.basic();assert !restored.auto&&restored.mode==mode&&!restored.protect&&restored.range==0;
  }
  int[] shape=new int[19200];Arrays.fill(shape,0xffffffff);
  for(int i=0;i<160;i++)shape[i*120+60]=0xff000000;
  boolean[] mask=Paper.protect(shape,120);
  assert mask[60]&&mask[59]&&!mask[58];
  for(int i=0;i<32768;i++)assert Paper.key(Paper.center(i))==i;
  System.out.println("Paper tone, Lab range, presets, edge mask and full-size Sierra-3 tests passed");
 }
}
