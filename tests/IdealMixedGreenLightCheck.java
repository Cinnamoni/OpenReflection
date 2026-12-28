// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMixedGreenLightCheck {
 static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],flat=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,q=x*100/w;
    if(q<30)p[i]=Ultra.rgb(45+y%25,95+y%35,130+y%35);
    else if(q<55)p[i]=Ultra.rgb(55+y%18,125+y%25,35+y%18);
    else if(q<75)p[i]=Ultra.rgb(180,154,85);
    else p[i]=Ultra.rgb(32+y%50,58+y%50,100+y%50);
    int l=Quality.luma(p[i]),k=l<65?0:l>170?1:q<30?4:q<55?5:q<75?2:4;IdealMoonlitCoverage.put(base,i,k);IdealMoonlitCoverage.put(flat,i,4);
   }
   IdealSamples s=IdealSamples.read(p,w,h);
   check(IdealMixedGreenLight.accepts(s),"mixed green/cyan source gate");
   check(!IdealGreenWashCoverage.accepts(s),"original bright green gate disjoint");
   byte[]a=IdealGreenWashCoverage.raster(p,base);check(Arrays.equals(a,IdealGreenWashCoverage.raster(p,base)),"deterministic packed output");
   check(!IdealMixedGreenLight.improved(p,base,base.clone()),"identical output rejected");
   check(!IdealMixedGreenLight.improved(p,base,flat),"flat blue gradient rejected");
   int[]pixels=p.clone();int[]n={0};byte[]z=IdealMixedGreenLight.select(pixels,v->{n[0]++;for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   check(n[0]==1,"one parent render");for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(z,i)],"packed preview parity");
   Arrays.fill(p,0xffd8bf84);check(!IdealMixedGreenLight.accepts(IdealSamples.read(p,w,h)),"warm colors excluded");
   Arrays.fill(p,0xff457b9c);check(!IdealMixedGreenLight.accepts(IdealSamples.read(p,w,h)),"pure blue excluded");
  }
  System.out.println("Mixed green illumination: disjoint gate, deterministic coverage, structure/quality rejection, and preview parity passed.");
 }
}
