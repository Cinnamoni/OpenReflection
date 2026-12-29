// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealLuminousBlueGradientCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%5;
   p[i]=k<25?Ultra.rgb(18+t,41+t,132+t):k<55?Ultra.rgb(31+t,90+t,194+t):k<75?Ultra.rgb(124+t,84+t,185+t):Ultra.rgb(185+t,201+t,248+t);
   IdealMoonlitCoverage.put(b,i,k<25?0:k<75?4:1);
  }
  check(IdealLuminousBlueGradient.accepts(IdealSamples.read(p,w,h)),"luminous blue gate");
  int[]before=p.clone();byte[]packed=b.clone(),a=IdealLuminousBlueGradient.render(p,b);
  check(Arrays.equals(before,p)&&Arrays.equals(packed,b),"input immutable");
  check(Arrays.equals(a,IdealLuminousBlueGradient.render(p,b)),"deterministic");
  check(!IdealLuminousBlueGradient.improved(p,b,b.clone()),"identity rejected");
  byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealLuminousBlueGradient.improved(p,b,white),"white rejected");
  int[]pix=p.clone();byte[]selected=IdealLuminousBlueGradient.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  Arrays.fill(p,0xff6e869b);check(!IdealLuminousBlueGradient.accepts(IdealSamples.read(p,w,h)),"muted control excluded");
 }System.out.println("Luminous blue: source-gated, deterministic, immutable inputs, fallback and packed preview verified.");}
}
