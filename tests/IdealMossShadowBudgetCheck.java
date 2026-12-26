// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMossShadowBudgetCheck{
 static void require(boolean ok,String why){if(!ok)throw new AssertionError(why);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xff0d3016,0xff254125,0xff16383c,0xff244148,0xff243b22,0xff495e35,0xff3c6557,0xff172c2c,0xff146035,0xff0c1620};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=colors[x*colors.length/w];
  require(IdealMossShadowBudget.accepts(IdealSamples.read(p,w,h)),"dark moss gate");
  int[]neg=p.clone();Arrays.fill(neg,0xffe0b080);require(!IdealMossShadowBudget.accepts(IdealSamples.read(neg,w,h)),"warm daylight excluded");
  Arrays.fill(neg,0xff09101b);require(!IdealMossShadowBudget.accepts(IdealSamples.read(neg,w,h)),"deep blue without moss excluded");
  byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[1]<<4)|Photo.codes[1]));
  byte[]a=IdealMossShadowBudget.render(p,base),b=IdealMossShadowBudget.render(p,base);require(Arrays.equals(a,b),"deterministic");
  for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)require(Vision.ink(a,i)!=1,"no deep white");
  Arrays.fill(base,(byte)((Photo.codes[5]<<4)|Photo.codes[5]));int[]q=p.clone();byte[]z=IdealMossShadowBudget.select(q,v->{Arrays.fill(v,Photo.palette[5]);return base;});require(Arrays.equals(base,z),"genuine green untouched");for(int c:q)require(c==Photo.palette[5],"preview packed");
 }System.out.println("Moss source gate, deep white suppression, genuine green stability, exact fallback verified.");}
}
