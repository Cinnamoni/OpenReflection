// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCreamAmberCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%5;
   p[i]=k<15?Ultra.rgb(40+t,32+t,28+t):k<25?Ultra.rgb(48+t,89+t,94+t):k<50?Ultra.rgb(195+t,170+t,145+t):k<60?Ultra.rgb(208+t,163+t,130+t):Ultra.rgb(219+t,209+t,194+t);
   IdealMoonlitCoverage.put(b,i,k<15?0:k<25?4:k<60?3:1);
  }
  check(IdealCreamAmberCoverage.accepts(IdealSamples.read(p,w,h)),"warm cream gate");
  int[]original=p.clone();byte[]packed=b.clone(),a=IdealCreamAmberCoverage.render(p,b);
  check(Arrays.equals(original,p)&&Arrays.equals(packed,b),"immutable inputs");
  check(Arrays.equals(a,IdealCreamAmberCoverage.render(p,b)),"deterministic");
  for(int y=0;y<h;y++)for(int x=0;x<w*15/100-2;x++)check(Vision.ink(a,y*w+x)==Vision.ink(b,y*w+x),"deep shadows retained");
  check(!IdealCreamAmberCoverage.improved(p,b,b.clone()),"identity rejected");
  byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealCreamAmberCoverage.improved(p,b,white),"white rejected");
  int[]pix=p.clone();byte[]selected=IdealCreamAmberCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview invariant");
  Arrays.fill(p,0xff2860af);check(!IdealCreamAmberCoverage.accepts(IdealSamples.read(p,w,h)),"blue excluded");
 }System.out.println("Cream amber: warm gate, retained shadow details, deterministic immutable rendering and packed fallback verified.");}
}
