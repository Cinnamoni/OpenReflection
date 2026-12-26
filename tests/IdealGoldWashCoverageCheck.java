// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealGoldWashCoverageCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];
   int[]colors={0xffffdb35,0xfff7dc59,0xffeee227,0xfff9a436,0xffffb324,0xffececec,0xfffafafa,0xffeaeaea,0xff345b97,0xffedf1f2};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=colors[x*colors.length/w];
   require(IdealGoldWashCoverage.accepts(IdealSamples.read(p,w,h)),"gold scene gate");
   int[]neutral=p.clone();Arrays.fill(neutral,0xffdddddd);require(!IdealGoldWashCoverage.accepts(IdealSamples.read(neutral,w,h)),"neutral exclusion");
   byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[1]<<4)|Photo.codes[1]));
   byte[]a=IdealGoldWashCoverage.render(p,base,.15f,.85f,.65f),b=IdealGoldWashCoverage.render(p,base,.15f,.85f,.65f);
   require(Arrays.equals(a,b),"deterministic gold projection");
   for(int i=0;i<p.length;i++)if(IdealGoldWashCoverage.mask(p[i])<=.01f)require(Vision.ink(a,i)==Vision.ink(base,i),"non-gold exact");
   require(!Arrays.equals(a,base),"actual gold coverage");
   int[]q=p.clone();byte[]z=IdealGoldWashCoverage.select(q,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(z,i)],"packed preview");
  }
  System.out.println("Gold wash source gate, deterministic physical pigment mixture, intact non-gold source and packed result verified.");
 }
}
