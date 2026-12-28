// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBlueRainCoverageCheck{
 static void check(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,v=y%10,zone=x*100/w;
    p[i]=zone<25?Ultra.rgb(24+v,46+v,85+v):zone<80?Ultra.rgb(40+v,90+v,136+v):Ultra.rgb(45+v,105+v,151+v);
    int l=Quality.luma(p[i]),k=l<65?0:((x+y)%4<2?4:5);IdealMoonlitCoverage.put(base,i,k);
   }
   check(IdealBlueRainCoverage.accepts(IdealSamples.read(p,w,h)),"blue rain gate");
   int[]old=p.clone();byte[]before=base.clone();
   for(boolean conservative:new boolean[]{false,true}){
    byte[]a=IdealBlueRainCoverage.render(p,base,conservative);
    check(Arrays.equals(old,p)&&Arrays.equals(before,base),"immutable inputs");
    check(Arrays.equals(a,IdealBlueRainCoverage.render(p,base,conservative)),"deterministic");
    for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);check(k>=0&&k<6,"valid pigment");}
   }
   check(!IdealBlueRainCoverage.improved(p,base,before),"identical rejected");
   int[]pixels=p.clone(),calls={0};byte[]z=IdealBlueRainCoverage.select(pixels,v->{calls[0]++;for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   check(calls[0]==1,"single parent");
   for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(z,i)],"packed preview parity");
   for(int i=0;i<p.length/4;i++)p[i]=Ultra.rgb(91,96,101);
   check(!IdealBlueRainCoverage.accepts(IdealSamples.read(p,w,h)),"substantial muted material negative");
   Arrays.fill(p,Ultra.rgb(250,230,175));check(!IdealBlueRainCoverage.accepts(IdealSamples.read(p,w,h)),"bright gold negative");
  }
  System.out.println("Blue rain coverage: gate, immutable deterministic six pigments and packed preview parity.");
 }
}
