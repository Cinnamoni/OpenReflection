// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMutedPaperCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%5;
   p[i]=k<20?Ultra.rgb(194+t,162+t,176+t):k<35?Ultra.rgb(204+t,150+t,125+t):k<50?Ultra.rgb(200+t,174+t,166+t):k<60?Ultra.rgb(35+t,60+t,116+t):Ultra.rgb(221+t,220+t,219+t);
   IdealMoonlitCoverage.put(b,i,k<50?3:k<60?4:1);
  }
  check(IdealMutedPaperCoverage.accepts(IdealSamples.read(p,w,h)),"muted paper gate");
  int[]before=p.clone();byte[]packed=b.clone(),a=IdealMutedPaperCoverage.render(p,b);
  check(Arrays.equals(before,p)&&Arrays.equals(packed,b),"input immutable");
  check(Arrays.equals(a,IdealMutedPaperCoverage.render(p,b)),"deterministic");
  check(!IdealMutedPaperCoverage.improved(p,b,b.clone()),"identity rejected");
  byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealMutedPaperCoverage.improved(p,b,white),"white rejected");
  int[]pix=p.clone();byte[]selected=IdealMutedPaperCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  Arrays.fill(p,0xff30416f);check(!IdealMutedPaperCoverage.accepts(IdealSamples.read(p,w,h)),"saturated blue excluded");
 }System.out.println("Muted paper: source gate, deterministic coverage, immutable inputs and packed fallback verified.");}
}
