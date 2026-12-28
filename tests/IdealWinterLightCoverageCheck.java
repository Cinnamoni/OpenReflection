// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWinterLightCoverageCheck {
 static void check(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],flat=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,v=y%24,k=x*100/w;
    if(k<22)p[i]=Ultra.rgb(30+v,37+v,54+v);
    else if(k<55)p[i]=Ultra.rgb(140+v,171+v,195+v);
    else if(k<82)p[i]=Ultra.rgb(181+v,183+v,185+v);
    else if(k<95)p[i]=Ultra.rgb(213+v/2,225+v/2,239+v/2);
    else p[i]=Ultra.rgb(251,250,249);
    int l=Quality.luma(p[i]),ink=l<70?0:l>235?1:((x+y)%6<Math.min(5,1+v/5)?1:4);
    IdealMoonlitCoverage.put(base,i,ink);IdealMoonlitCoverage.put(flat,i,1);
   }
   check(IdealWinterLightCoverage.accepts(IdealSamples.read(p,w,h)),"winter gate");
   int[]original=p.clone();byte[]old=base.clone(),a=IdealWinterLightCoverage.render(p,base);
   check(Arrays.equals(original,p)&&Arrays.equals(old,base),"immutable source/parent");
   check(Arrays.equals(a,IdealWinterLightCoverage.render(p,base)),"deterministic output");
   for(int i=0;i<p.length;i++){int l=Quality.luma(p[i]),k=Vision.ink(a,i),b=Vision.ink(base,i);check(k>=0&&k<6,"legal pigment");if(l<125||l>235&&Cartoon.spread(p[i]>>16&255,p[i]>>8&255,p[i]&255)<15&&b==1)check(k==b,"dark or highlight preserved");}
   check(!IdealWinterLightCoverage.improved(p,base,base.clone()),"identical rejected");
   check(!IdealWinterLightCoverage.structure(p,base,flat),"flat gradient rejected");
   int[]pixels=p.clone(),calls={0};byte[]z=IdealWinterLightCoverage.select(pixels,v->{calls[0]++;for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   check(calls[0]==1,"single parent call");for(int i=0;i<pixels.length;i++)check(pixels[i]==Photo.palette[Vision.ink(z,i)],"packed preview parity");
   Arrays.fill(p,Ultra.rgb(170,80,50));check(!IdealWinterLightCoverage.accepts(IdealSamples.read(p,w,h)),"warm negative control");
  }
  System.out.println("Winter light: source distribution, exact dark/white protections, deterministic grain, gradient plateau rejection and packed preview parity.");
 }
}
