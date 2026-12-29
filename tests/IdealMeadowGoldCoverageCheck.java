// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMeadowGoldCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%5;
    p[i]=k<30?Ultra.rgb(216+t,171+t,108+t):k<50?Ultra.rgb(111+t,172+t,117+t):k<85?Ultra.rgb(218+t,219+t,216+t):Ultra.rgb(155+t,157+t,151+t);
    IdealMoonlitCoverage.put(b,i,k<30?2:k<50?5:k<85?1:0);
   }
   check(IdealMeadowGoldCoverage.accepts(IdealSamples.read(p,w,h)),"bright gold green route");
   int[]src=p.clone();byte[]old=b.clone(),a=IdealMeadowGoldCoverage.render(p,b);
   check(Arrays.equals(p,src)&&Arrays.equals(b,old),"inputs immutable");
   check(Arrays.equals(a,IdealMeadowGoldCoverage.render(p,b)),"deterministic");
   check(!IdealMeadowGoldCoverage.improved(p,b,b.clone()),"identity rejected");
   byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealMeadowGoldCoverage.improved(p,b,white),"flat white rejected");
   int[]pixels=p.clone();byte[]selected=IdealMeadowGoldCoverage.select(pixels,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
   for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(selected,i)],"preview packed parity");
   Arrays.fill(p,0xff383b55);check(!IdealMeadowGoldCoverage.accepts(IdealSamples.read(p,w,h)),"cool shadows excluded");
  }
  System.out.println("Meadow gold: source gate, deterministic coverage, immutable inputs, fallback and packed preview verified.");
 }
}
