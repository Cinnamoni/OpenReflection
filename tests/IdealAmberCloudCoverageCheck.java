// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealAmberCloudCoverageCheck{
 static void check(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,v=y%20,zone=x*100/w;
    p[i]=zone<18?Ultra.rgb(55+v,22+v,12+v):zone<78?Ultra.rgb(155+v,85+v,37+v):Ultra.rgb(234+v/2,185+v,100+v);
    int l=Quality.luma(p[i]),ink=l<65?0:l>185?1:((x+y)%4==0?2:3);IdealMoonlitCoverage.put(base,i,ink);
   }
   check(IdealAmberCloudCoverage.accepts(IdealSamples.read(p,w,h)),"warm cloud gate");
   int[]old=p.clone();byte[]parent=base.clone(),a=IdealAmberCloudCoverage.render(p,base);
   check(Arrays.equals(old,p)&&Arrays.equals(parent,base),"immutable source/parent");
   check(Arrays.equals(a,IdealAmberCloudCoverage.render(p,base)),"deterministic");
   for(int i=0;i<p.length;i++){int l=Quality.luma(p[i]),k=Vision.ink(a,i),b=Vision.ink(base,i);
    check(k>=0&&k<6,"legal pigment");
    if(l<65||l>232&&b==1)check(k==b,"shadow/highlight protected");
   }
   check(!IdealAmberCloudCoverage.improved(p,base,parent),"identical rejected");
   int[]pixels=p.clone(),calls={0};byte[]z=IdealAmberCloudCoverage.select(pixels,v->{calls[0]++;for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   check(calls[0]==1,"single parent");
   for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(z,i)],"packed preview parity");
   Arrays.fill(p,Ultra.rgb(70,130,200));check(!IdealAmberCloudCoverage.accepts(IdealSamples.read(p,w,h)),"cool negative");
  }
  System.out.println("Amber cloud: source distribution, dark/white protections, deterministic pigment coverage and packed preview parity.");
 }
}
