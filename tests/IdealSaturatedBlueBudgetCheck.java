// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSaturatedBlueBudgetCheck{
 static void require(boolean ok,String why){if(!ok)throw new AssertionError(why);}
 public static void main(String[]args){for(int w:new int[]{120,300}){
  int h=w*4/3;int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=x<w*.45?0xff91d5ff:x<w*.9?0xff2455cd:0xffe0e0e0;
  require(IdealSaturatedBlueBudget.accepts(IdealSamples.read(p,w,h)),"blue/cyan daylight gate");
  int[]neg=p.clone();Arrays.fill(neg,0xffe0b080);require(!IdealSaturatedBlueBudget.accepts(IdealSamples.read(neg,w,h)),"warm negative control");
  Arrays.fill(neg,0xff162a39);require(!IdealSaturatedBlueBudget.accepts(IdealSamples.read(neg,w,h)),"low light excluded");
  byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[3]<<4)|Photo.codes[3]));
  byte[]a=IdealSaturatedBlueBudget.render(p,base),b=IdealSaturatedBlueBudget.render(p,base);require(Arrays.equals(a,b),"deterministic");
  int changed=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k==3||k==4,"only opposing red becomes blue");if(p[i]==0xffe0e0e0)require(k==3,"neutral unchanged");if(k==4)changed++;}require(changed>0,"source blue selects blue");
  Arrays.fill(base,(byte)((Photo.codes[4]<<4)|Photo.codes[4]));int[]q=p.clone();byte[]z=IdealSaturatedBlueBudget.select(q,v->{Arrays.fill(v,Photo.palette[4]);return base;});require(Arrays.equals(base,z),"no change fallback");for(int c:q)require(c==Photo.palette[4],"preview packed");
 }System.out.println("Saturated blue gate, opposing pigment selectivity, deterministic output and exact fallback verified.");}
}
