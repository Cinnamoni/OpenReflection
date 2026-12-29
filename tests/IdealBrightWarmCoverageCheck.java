// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBrightWarmCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%3;
   p[i]=k<15?Ultra.rgb(40+t,22+t,8+t):k<45?Ultra.rgb(245+t,200+t,130+t):k<65?Ultra.rgb(236+t,200+t,175+t):k<90?Ultra.rgb(245,244,243):Ultra.rgb(180+t,90+t,65+t);
   IdealMoonlitCoverage.put(b,i,k<15?0:k<45?2:k<90?1:3);
  }
  check(IdealBrightWarmCoverage.accepts(IdealSamples.read(p,w,h)),"bright warm gate");
  int[]src=p.clone();byte[]base=b.clone(),a=IdealBrightWarmCoverage.render(p,b);
  check(Arrays.equals(src,p)&&Arrays.equals(base,b),"immutable inputs");
  check(Arrays.equals(a,IdealBrightWarmCoverage.render(p,b)),"deterministic rendering");
  check(!IdealBrightWarmCoverage.improved(p,b,b.clone()),"identity rejected");
  int[]pix=p.clone();byte[]selected=IdealBrightWarmCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview invariant");
  Arrays.fill(p,0xff606060);check(!IdealBrightWarmCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
  Arrays.fill(p,0xff4050c0);check(!IdealBrightWarmCoverage.accepts(IdealSamples.read(p,w,h)),"blue excluded");
 }System.out.println("Bright warm material gate, deterministic rendering and fallback verified.");}
}
