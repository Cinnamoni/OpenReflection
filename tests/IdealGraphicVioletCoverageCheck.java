// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealGraphicVioletCoverageCheck{
 static void req(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];int[]cols={0xff291c42,0xff7c7bdc,0xff83b8e1,0xff9180d8,0xffdda8f5,0xffef52ad,0xffe7f0ff,0xffd9e7fd,0xfffff3f6,0xffb0cdea};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=cols[x*cols.length/w];
 req(IdealGraphicVioletCoverage.accepts(IdealSamples.read(p,w,h)),"graphic violet gate");
 int[]neg=p.clone();Arrays.fill(neg,0xffe8bd8a);req(!IdealGraphicVioletCoverage.accepts(IdealSamples.read(neg,w,h)),"warm negative");
 Arrays.fill(neg,0xff191a25);req(!IdealGraphicVioletCoverage.accepts(IdealSamples.read(neg,w,h)),"night negative");
 byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));byte[]white=base.clone();Arrays.fill(white,(byte)((Photo.codes[1]<<4)|Photo.codes[1]));
 byte[]a=IdealGraphicVioletCoverage.protect(p,base,white),b=IdealGraphicVioletCoverage.protect(p,base,white);req(Arrays.equals(a,b),"deterministic guard");
 for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)req(Vision.ink(a,i)!=1,"no deep white");
 int[]q=p.clone();byte[]z=IdealGraphicVioletCoverage.select(q,v->{Arrays.fill(v,Photo.palette[0]);return base;});for(int i=0;i<q.length;i++)req(q[i]==Photo.palette[Vision.ink(z,i)],"preview packed");
 }System.out.println("Graphic violet source gate, deterministic dark/skin/gold guard and packed preview verified.");}
}
