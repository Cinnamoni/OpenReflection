// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealGoldenPaperCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%4;
   p[i]=k<25?Ultra.rgb(244+t,201+t,176+t):k<55?Ultra.rgb(247+t,204+t,155+t):k<75?Ultra.rgb(250,248,242):k<90?Ultra.rgb(176+t,112+t,87+t):Ultra.rgb(162+t,161+t,164+t);
   IdealMoonlitCoverage.put(b,i,k<25?1:k<55?2:k<75?1:k<90?3:4);
  }
  check(IdealGoldenPaperCoverage.accepts(IdealSamples.read(p,w,h)),"golden paper gate");
  int[]source=p.clone();byte[]packed=b.clone(),a=IdealGoldenPaperCoverage.render(p,b);
  check(Arrays.equals(p,source)&&Arrays.equals(b,packed),"immutable inputs");
  check(Arrays.equals(a,IdealGoldenPaperCoverage.render(p,b)),"deterministic");
  check(!IdealGoldenPaperCoverage.improved(p,b,b.clone()),"identity rejected");
  int[]pix=p.clone();byte[]selected=IdealGoldenPaperCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview invariant");
  Arrays.fill(p,0xff606060);check(!IdealGoldenPaperCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
  Arrays.fill(p,0xfffafafa);check(!IdealGoldenPaperCoverage.accepts(IdealSamples.read(p,w,h)),"white excluded");
 }System.out.println("Golden paper: gate, deterministic immutable rendering and packed fallback verified.");}
}
