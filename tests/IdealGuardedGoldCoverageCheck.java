// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealGuardedGoldCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2],d=b.clone();
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x,k=x*100/w,t=(x+y)%5;
   p[i]=k<15?Ultra.rgb(41+t,31+t,26+t):k<25?Ultra.rgb(35+t,65+t,120+t):k<45?Ultra.rgb(194+t,160+t,148+t):k<55?Ultra.rgb(204+t,178+t,106+t):k<65?Ultra.rgb(210+t,150+t,140+t):Ultra.rgb(214+t,213+t,212+t);
   IdealMoonlitCoverage.put(b,i,k<15?0:k<25?4:k<65?3:1);
   IdealMoonlitCoverage.put(d,i,2);
  }
  check(IdealGuardedGoldCoverage.accepts(IdealSamples.read(p,w,h)),"guarded gold source gate");
  byte[]s=IdealGuardedGoldCoverage.shadowHold(p,b,d),a=IdealGuardedGoldCoverage.blueHold(p,b,s);
  for(int y=4;y<h-4;y++)for(int x=4;x<w*15/100-4;x++)check(Vision.ink(s,y*w+x)==0,"shadow retained");
  for(int y=4;y<h-4;y++)for(int x=w*15/100+4;x<w*25/100-4;x++)check(Vision.ink(a,y*w+x)==4,"blue retained");
  int[]before=p.clone();byte[]packed=b.clone(),cand=IdealGuardedGoldCoverage.render(p,b);
  check(Arrays.equals(before,p)&&Arrays.equals(packed,b),"inputs immutable");
  check(Arrays.equals(cand,IdealGuardedGoldCoverage.render(p,b)),"deterministic");
  check(!IdealGuardedGoldCoverage.improved(p,b,b.clone()),"identity rejected");
  byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealGuardedGoldCoverage.improved(p,b,white),"all white rejected");
  int[]pix=p.clone();byte[]selected=IdealGuardedGoldCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview invariant");
  Arrays.fill(p,0xff30416f);check(!IdealGuardedGoldCoverage.accepts(IdealSamples.read(p,w,h)),"pure blue excluded");
 }System.out.println("Guarded gold: gate, dark and blue hold, deterministic coverage, immutable inputs, fallback verified.");}
}
