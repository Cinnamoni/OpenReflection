// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealNightGoldCoverageCheck{
 static void check(boolean ok,String what){if(!ok)throw new AssertionError(what);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2],d=b.clone();
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%3;
   p[i]=k<40?Ultra.rgb(65+t,48+t,30+t):k<60?Ultra.rgb(42+t,45+t,50+t):k<75?Ultra.rgb(160+t,135+t,65+t):k<90?Ultra.rgb(150+t,95+t,40+t):Ultra.rgb(95+t,95+t,95+t);
   IdealMoonlitCoverage.put(b,i,t);IdealMoonlitCoverage.put(d,i,(t+3)%6);
  }
  check(IdealNightGoldCoverage.accepts(IdealSamples.read(p,w,h)),"general dark amber gate");
  int[]src=p.clone();byte[]old=b.clone(),donor=d.clone();byte[]a=IdealNightGoldCoverage.preserve(p,b,d);
  check(Arrays.equals(src,p)&&Arrays.equals(old,b)&&Arrays.equals(donor,d),"immutable inputs");
  for(int i=0;i<p.length;i++){int c=p[i],r=c>>16&255,g=c>>8&255,k=c&255;check(Vision.ink(a,i)==Vision.ink(Cartoon.spread(r,g,k)>22?d:b,i),"chroma mask and exact neutral phase");}
  check(Arrays.equals(IdealNightGoldCoverage.render(p,b),IdealNightGoldCoverage.render(p,b)),"deterministic donor");
  check(!IdealNightGoldCoverage.improved(p,b,b.clone()),"identity rejected");
  Arrays.fill(p,0xff606060);check(!IdealNightGoldCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
  Arrays.fill(p,0xff4050c0);check(!IdealNightGoldCoverage.accepts(IdealSamples.read(p,w,h)),"blue excluded");
  Arrays.fill(p,0xffe0ba60);check(!IdealNightGoldCoverage.accepts(IdealSamples.read(p,w,h)),"bright daylight excluded");
 }System.out.println("Night gold gate, exact neutral grain retention, deterministic independent donor verified.");}
}
