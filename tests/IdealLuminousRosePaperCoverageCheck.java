// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealLuminousRosePaperCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%5;
   p[i]=k<5?Ultra.rgb(30+t,30+t,34+t):k<18?Ultra.rgb(152+t,91+t,119+t):k<30?Ultra.rgb(224+t,182+t,171+t):k<50?Ultra.rgb(205+t,192+t,225+t):k<70?Ultra.rgb(215+t,215+t,223+t):Ultra.rgb(244+t,244+t,246+t);
   IdealMoonlitCoverage.put(b,i,k<5?0:k<18?3:1);
  }
  check(IdealLuminousRosePaperCoverage.accepts(IdealSamples.read(p,w,h)),"high-key rose gate");
  int[]source=p.clone();byte[]packed=b.clone(),a=IdealLuminousRosePaperCoverage.render(p,b);
  check(Arrays.equals(source,p)&&Arrays.equals(packed,b),"immutable inputs");
  check(Arrays.equals(a,IdealLuminousRosePaperCoverage.render(p,b)),"deterministic");
  check(!IdealLuminousRosePaperCoverage.improved(p,b,b.clone()),"identity rejected");
  byte[]black=new byte[b.length];check(!IdealLuminousRosePaperCoverage.improved(p,b,black),"flat black rejected");
  int[]pix=p.clone();byte[]selected=IdealLuminousRosePaperCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview invariant");
  Arrays.fill(p,0xff606060);check(!IdealLuminousRosePaperCoverage.accepts(IdealSamples.read(p,w,h)),"dark neutral excluded");
  Arrays.fill(p,0xfffafafa);check(!IdealLuminousRosePaperCoverage.accepts(IdealSamples.read(p,w,h)),"plain white excluded");
 }System.out.println("Luminous rose paper: gate, deterministic immutable rendering and packed fallback verified.");}
}
