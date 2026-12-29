// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSpringLightCoverageCheck{
 static void check(boolean v,String message){if(!v)throw new AssertionError(message);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,k=x*100/w,t=(x+y)%7;
    p[i]=k<10?Ultra.rgb(37+t,43+t,54+t):k<35?Ultra.rgb(74+t,90+t,153+t):k<55?Ultra.rgb(225+t,197+t,239+t):k<75?Ultra.rgb(247+t,186+t,210+t):k<85?Ultra.rgb(175+t,209+t,237+t):Ultra.rgb(232+t,190+t,160+t);
    IdealMoonlitCoverage.put(b,i,k<10?0:k<30?4:(x+y)%2==0?1:3);
   }
   check(IdealSpringLightCoverage.accepts(IdealSamples.read(p,w,h)),"high-key warm/blue/rose gate");
   int[]src=p.clone();byte[]saved=b.clone(),a=IdealSpringLightCoverage.candidate(p,b);
   check(Arrays.equals(src,p)&&Arrays.equals(saved,b),"immutable source and parent");
   check(Arrays.equals(a,IdealSpringLightCoverage.candidate(p,b)),"deterministic packed six inks");
   for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);check(k>=0&&k<6,"valid packed ink");if(Quality.luma(p[i])<64)check(k!=1,"deep white guard");}
   check(!IdealSpringLightCoverage.improved(p,b,b.clone()),"identity not accepted");
   byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealSpringLightCoverage.improved(p,b,white),"flat paper loss rejected");
   int[]pixels=p.clone();byte[]selected=IdealSpringLightCoverage.select(pixels,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
   for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(selected,i)],"preview / packed parity");
   Arrays.fill(p,0xffe8d5b2);check(!IdealSpringLightCoverage.accepts(IdealSamples.read(p,w,h)),"warm-only source excluded");
   Arrays.fill(p,0xff173449);check(!IdealSpringLightCoverage.accepts(IdealSamples.read(p,w,h)),"deep-blue-only source excluded");
   Arrays.fill(p,0xff82a855);check(!IdealSpringLightCoverage.accepts(IdealSamples.read(p,w,h)),"foliage-only source excluded");
  }
  System.out.println("Spring light coverage: source gate, six pigments, deterministic repair, fallback and preview parity passed.");
 }
}
