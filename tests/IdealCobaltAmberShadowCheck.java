// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCobaltAmberShadowCheck{
 static void check(boolean v,String why){if(!v)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,band=x*100/w;p[i]=band<55?0xff202d75:band<80?0xff5064b8:band<92?0xffe99a2b:0xffffda70;
    IdealMoonlitCoverage.put(base,i,band<55?0:band<80?4:band<92?3:2);
   }
   IdealSamples mixed=IdealSamples.read(p,w,h);
   check(IdealCobaltAmberShadow.accepts(mixed),"mixed amber and cobalt source included");
   check(!IdealBlueShadowGradient.accepts(mixed),"old blue-only gate unchanged");
   int[]s=p.clone();byte[]a=IdealCobaltAmberShadow.select(s,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<p.length;i++){
    check(s[i]==Photo.palette[Vision.ink(a,i)],"packed and preview parity");
    if(Quality.luma(p[i])>=95)check(Vision.ink(a,i)==Vision.ink(base,i),"warm bright material unchanged");
   }
   Arrays.fill(p,0xffa36324);check(!IdealCobaltAmberShadow.accepts(IdealSamples.read(p,w,h)),"warm-only excluded");
   Arrays.fill(p,0xffc8e5ef);check(!IdealCobaltAmberShadow.accepts(IdealSamples.read(p,w,h)),"bright cyan excluded");
   Arrays.fill(p,0xff202d75);check(!IdealCobaltAmberShadow.accepts(IdealSamples.read(p,w,h)),"blue-only excluded");
  }
  System.out.println("Cobalt amber shadow: isolated source gate, prior blue-only gate, highlights and parity passed.");
 }
}
