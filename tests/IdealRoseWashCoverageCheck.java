// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealRoseWashCoverageCheck {
 static void require(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[]args){
 for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];
 int[]cols={0xff35131c,0xfff8dcae,0xfff9dcae,0xffdaa870,0xffaf4978,0xffba537c,0xffbb4278,0xffca90cf,0xffe5c0b0,0xfff6cdc4};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=cols[x*cols.length/w];
 IdealSamples samples=IdealSamples.read(p,w,h);
 require(IdealRoseWashCoverage.accepts(samples),"mixed rose gold gate");
 int[]negative=p.clone();Arrays.fill(negative,0xffe1edfa);require(!IdealRoseWashCoverage.accepts(IdealSamples.read(negative,w,h)),"cool paper excluded");
 Arrays.fill(negative,0xff331110);require(!IdealRoseWashCoverage.accepts(IdealSamples.read(negative,w,h)),"low key excluded");
 int[]b=IdealRoseWashCoverage.lift(p),c=IdealRoseWashCoverage.lift(p);require(Arrays.equals(b,c),"deterministic lift");
 for(int i=0;i<p.length;i++){int l=Quality.luma(p[i]);if(l>=115)require(p[i]==b[i],"bright pixels exact");else require(Quality.luma(b[i])>=l,"never crush shadows");}
 byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));int[]q=p.clone();
 byte[]z=IdealRoseWashCoverage.select(q,v->{Arrays.fill(v,Photo.palette[0]);return base;});for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(z,i)],"preview packed");
 }
 System.out.println("Rose wash source gate, deterministic shadow lift, bright-pixel identity and preview verified.");
 }
}
