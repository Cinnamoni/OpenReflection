// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWatercolorGoldInkCheck {
 static void req(boolean yes,String msg){if(!yes)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300,1200}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,q=x*100/w;p[i]=q<50?0xfff9f9f7:q<70?0xfff6d570:q<84?0xffe6b5ad:q<96?0xfff4e9df:0xffaaaaaa;IdealMoonlitCoverage.put(base,i,1);}
   req(IdealWatercolorGoldInk.accepts(IdealSamples.read(p,w,h)),"pale warm paper gate");
   int[]q=p.clone(),r=p.clone();byte[]a=IdealWatercolorGoldInk.render(q,Skipper.ideal()),b=IdealWatercolorGoldInk.render(r,Skipper.ideal());req(Arrays.equals(a,b)&&Arrays.equals(q,r),"deterministic packed and preview output");
   for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);req(k>=0&&k<6&&q[i]==Photo.palette[k],"six native inks and preview parity");}
   int[]ng=p.clone();Arrays.fill(ng,0xff27395e);req(!IdealWatercolorGoldInk.accepts(IdealSamples.read(ng,w,h)),"dark blue rejected");Arrays.fill(ng,0xfff6e7da);req(!IdealWatercolorGoldInk.accepts(IdealSamples.read(ng,w,h)),"plain warm paper rejected");
   q=p.clone();byte[]out=IdealWatercolorGoldInk.select(q,v->{Arrays.fill(v,Photo.palette[1]);return base;});req(Arrays.equals(out,base),"no artifact burden exact fallback");for(int c:q)req(c==Photo.palette[1],"fallback preview retained");
  }
  System.out.println("Watercolor gold gate, determinism, palette parity and proof fallback passed.");
 }
}
