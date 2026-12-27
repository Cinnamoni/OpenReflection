// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWarmPastelInkCheck {
 static void req(boolean yes,String message){if(!yes)throw new AssertionError(message);}
 public static void main(String[]args){
  for(int w:new int[]{120,300,1200}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];int[]colors={0xfff6e7da,0xfff8dfd2,0xfff1e0d0,0xfff5c85a,0xfff7c454};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x;p[i]=colors[Math.min(4,x*5/w)];IdealMoonlitCoverage.put(base,i,1);}
   req(IdealWarmPastelInk.accepts(IdealSamples.read(p,w,h)),"warm pastel gate");
   int[]q=p.clone(),r=p.clone();byte[]a=IdealWarmPastelInk.render(q,Skipper.ideal()),b=IdealWarmPastelInk.render(r,Skipper.ideal());
   req(Arrays.equals(a,b)&&Arrays.equals(q,r),"deterministic packed and preview outputs");
   for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);req(k>=0&&k<6&&q[i]==Photo.palette[k],"six native inks and preview parity");}
   int[]ng=p.clone();Arrays.fill(ng,0xff27395e);req(!IdealWarmPastelInk.accepts(IdealSamples.read(ng,w,h)),"night rejected");
   q=p.clone();byte[]out=IdealWarmPastelInk.select(q,v->{Arrays.fill(v,Photo.palette[1]);return base;});
   req(Arrays.equals(out,base),"no artifact burden exact fallback");for(int c:q)req(c==Photo.palette[1],"fallback preview retained");
  }
  System.out.println("Warm pastel gate, deterministic palette, preview parity and proof fallback passed.");
 }
}
