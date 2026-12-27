// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealPastelPortraitCoverageCheck{
 static void req(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];int[]cols={0xfff7f7f7,0xffd8d8d8,0xffa0a0a0,0xffefcbbd,0xffe2bbad,0xffdbc6a0,0xffde9d8b,0xffa4b99e,0xffc8bacd,0xffc9d9ca};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=cols[x*cols.length/w];
 req(IdealPastelPortraitCoverage.accepts(IdealSamples.read(p,w,h)),"muted pastel portrait gate");
 int[]neg=p.clone();Arrays.fill(neg,0xff141519);req(!IdealPastelPortraitCoverage.accepts(IdealSamples.read(neg,w,h)),"dark negative");
 Arrays.fill(neg,0xffe7e7e7);req(!IdealPastelPortraitCoverage.accepts(IdealSamples.read(neg,w,h)),"neutral-only negative");
 byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));int[]source=p.clone();byte[]a=IdealPastelPortraitCoverage.render(source,base),b=IdealPastelPortraitCoverage.render(source,base);req(Arrays.equals(a,b)&&Arrays.equals(source,p),"deterministic physical coverage without source mutation");
 for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)req(Vision.ink(a,i)!=1,"no deep white");
 int[]q=p.clone();byte[]z=IdealPastelPortraitCoverage.select(q,v->{Arrays.fill(v,Photo.palette[0]);return base;});for(int i=0;i<q.length;i++)req(q[i]==Photo.palette[Vision.ink(z,i)],"preview packed");
 }System.out.println("Pastel portrait gate, negative isolation, deterministic physical pigment and packed preview verified.");}
}
