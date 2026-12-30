// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCobaltTwilightCoverageCheck{
 static void check(boolean ok,String label){if(!ok)throw new AssertionError(label);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,t=(x+y)%20,k=x*100/w;
    p[i]=k<50?Ultra.rgb(8+t/2,7+t/3,80+t):k<80?Ultra.rgb(22+t/2,15+t/3,105+t):Ultra.rgb(48+t/2,40+t/3,145+t);
    IdealMoonlitCoverage.put(b,i,(x+y)%3==0?4:0);
   }
   check(IdealCobaltTwilightCoverage.accepts(IdealSamples.read(p,w,h)),"dark cobalt gate");
   int[]source=p.clone();byte[]base=b.clone();
   byte[]a=IdealCobaltTwilightCoverage.render(p,b);
   check(Arrays.equals(p,source)&&Arrays.equals(b,base),"immutable donor input");
   check(Arrays.equals(a,IdealCobaltTwilightCoverage.render(p,b)),"deterministic output");
   check(!IdealCobaltTwilightCoverage.improved(p,b,b.clone()),"identity rejected");
   Arrays.fill(p,0xff606060);check(!IdealCobaltTwilightCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
   Arrays.fill(p,0xffc49854);check(!IdealCobaltTwilightCoverage.accepts(IdealSamples.read(p,w,h)),"warm scene excluded");
   Arrays.fill(p,0xffdae9ff);check(!IdealCobaltTwilightCoverage.accepts(IdealSamples.read(p,w,h)),"bright sky excluded");
  }
  System.out.println("Cobalt twilight source gate, immutable input, deterministic and negative controls verified.");
 }
}
