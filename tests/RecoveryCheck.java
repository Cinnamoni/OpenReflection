package org.openreflection.handoff;
import java.util.*;
class RecoveryCheck {
 public static void main(String[] a){
  int[] p=FinderCheck.chart.clone();
  Finder.Result ok=Finder.find(p,1200,1600);
  assert ok!=null&&ok.colors.length==51:ok==null?"no markers":ok.message;
  for(int y=280;y<360;y++)Arrays.fill(p,y*1200+90,y*1200+210,-1);
  Finder.Result fallback=Finder.find(p,1200,1600);
  assert fallback!=null&&fallback.colors.length==6&&fallback.message.contains("row 2"):fallback.message;
  int[] inks=new int[6];
  for(int i=0;i<6;i++){
   int x=150+180*i;p[160*1200+x]=0xffededed;
   inks[i]=Recovery.spot(p,1200,1600,x,160);
  }
  assert Arrays.equals(inks,Studio.PAPER);
  assert Recovery.solids(inks)==null;
  inks[4]=inks[1];assert Recovery.solids(inks).contains("blue");
  assert Recovery.solids(new int[6])!=null;
  int[] warm={0xff372922,0xffecd8a6,0xffd9ae36,0xffab4231,0xff595e5b,0xff647643};
  assert Recovery.solids(warm)==null:Recovery.solids(warm);
  int[] mirrored=new int[p.length];
  for(int i=0;i<p.length;i++)mirrored[i]=FinderCheck.chart[i/1200*1200+1199-i%1200];
  assert Finder.find(mirrored,1200,1600).colors.length==51;
  System.out.println("Six-ink recovery, glare spot, warm cast, invalid chart and mirrored orientation passed");
 }
}
