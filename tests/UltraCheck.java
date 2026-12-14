package org.openreflection.handoff;
import java.util.*;
class UltraCheck {
 public static void main(String[] args){
  int[] chart=Studio.preview(Chart.make(),Studio.PAPER);
  int[] patches=new int[24];
  for(int i=0;i<24;i++)patches[i]=chart[(260+360*(i/6))*1200+150+180*(i%6)];
  assert Arrays.equals(Chart.estimate(patches),Studio.PAPER);
  patches[0]=0xff404040;
  assert Arrays.equals(Chart.estimate(patches),Studio.PAPER);
  Arrays.fill(patches,0xff303030);
  try{Chart.estimate(patches);throw new AssertionError();}catch(IllegalArgumentException ok){}
  int[] palette=Studio.PAPER.clone();palette[3]=0xffc74435;
  assert Chart.correct(0xffff0000,palette)!=0xffff0000;
  assert Chart.correct(0xffff0000,Studio.PAPER)==0xffff0000;
 }}
