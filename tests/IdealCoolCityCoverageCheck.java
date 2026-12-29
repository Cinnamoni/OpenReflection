// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolCityCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2],d=b.clone();
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%4;
   p[i]=k<25?Ultra.rgb(16+t,23+t,31+t):k<50?Ultra.rgb(33+t,52+t,75+t):k<65?Ultra.rgb(53+t,92+t,132+t):k<85?Ultra.rgb(53+t,112+t,120+t):Ultra.rgb(154+t,223+t,245+t);
   IdealMoonlitCoverage.put(b,i,k<25?0:k<50?4:k<85?4:1);IdealMoonlitCoverage.put(d,i,1);
  }
  check(IdealCoolCityCoverage.accepts(IdealSamples.read(p,w,h)),"cyan shadow gate");
  byte[]a=IdealCoolCityCoverage.hold(p,b,d);int[]source=p.clone();byte[]packed=b.clone(),donor=d.clone();
  int step=Math.max(4,Math.round(w*9/1200f));
  for(int y=0;y<h;y++)for(int x=0;x<w*25/100-step;x++)check(Vision.ink(a,y*w+x)==Vision.ink(b,y*w+x),"deep shadow held");
  check(Arrays.equals(source,p)&&Arrays.equals(packed,b)&&Arrays.equals(donor,d),"immutable inputs");
  check(Arrays.equals(a,IdealCoolCityCoverage.hold(p,b,d)),"deterministic");
  check(!IdealCoolCityCoverage.improved(p,b,b.clone()),"identity rejected");
  int[]pix=p.clone();byte[]selected=IdealCoolCityCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview invariant");
  Arrays.fill(p,0xff606060);check(!IdealCoolCityCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
  Arrays.fill(p,0xfffafafa);check(!IdealCoolCityCoverage.accepts(IdealSamples.read(p,w,h)),"white excluded");
 }System.out.println("Cool city: gate, deep shadow anchoring, immutable deterministic render and packed fallback verified.");}
}
