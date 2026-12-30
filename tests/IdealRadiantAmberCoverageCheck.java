// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealRadiantAmberCoverageCheck{
 static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){
  int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2],d=b.clone();
  int step=Math.max(4,Math.round(w*9/1200f));
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x,t=(x+y)%3;
   p[i]=x<step&&y<step?Ultra.rgb(30+t,80+t,120+t):Ultra.rgb(226+t,140+t,64+t);
   IdealMoonlitCoverage.put(b,i,t);IdealMoonlitCoverage.put(d,i,(t+3)%6);
  }
  check(IdealRadiantAmberCoverage.accepts(IdealSamples.read(p,w,h)),"saturated warm amber gate");
  int[]src=p.clone();byte[]old=b.clone(),donor=d.clone(),a=IdealRadiantAmberCoverage.preserveBlue(p,b,d);
  check(Arrays.equals(src,p)&&Arrays.equals(old,b)&&Arrays.equals(donor,d),"immutable inputs");
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x;
   check(Vision.ink(a,i)==Vision.ink(x<step&&y<step?b:d,i),"complete source-referred blue block preserved");
  }
  check(Arrays.equals(a,IdealRadiantAmberCoverage.preserveBlue(p,b,d)),"deterministic protection");
  check(!IdealRadiantAmberCoverage.improved(p,b,b.clone()),"identity rejected");
  Arrays.fill(p,0xffc0c0c0);check(!IdealRadiantAmberCoverage.accepts(IdealSamples.read(p,w,h)),"neutral gate excluded");
  Arrays.fill(p,0xff204070);check(!IdealRadiantAmberCoverage.accepts(IdealSamples.read(p,w,h)),"cool dark gate excluded");
 }System.out.println("Radiant amber source gate, blue structure blocks and immutable exact parent proof verified.");}
}
