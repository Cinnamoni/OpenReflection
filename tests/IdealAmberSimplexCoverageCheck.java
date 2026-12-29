// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealAmberSimplexCoverageCheck {
 static void check(boolean v,String message){if(!v)throw new AssertionError(message);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,k=x*100/w,t=(x+y)%5;
    p[i]=k<5?Ultra.rgb(65+t,32+t,14+t):k<25?Ultra.rgb(133+t,76+t,26+t):k<70?Ultra.rgb(200+t,142+t,61+t):k<90?Ultra.rgb(253,206+t,111+t):Ultra.rgb(149+t,147+t,144+t);
    IdealMoonlitCoverage.put(b,i,k<5?1:k<25?4:(x+y)%2==0?1:3);
   }
   check(IdealAmberSimplexCoverage.accepts(IdealSamples.read(p,w,h)),"warm amber gate");
   int[]src=p.clone();byte[]saved=b.clone(),a=IdealAmberSimplexCoverage.render(p,b);
   check(Arrays.equals(src,p)&&Arrays.equals(saved,b),"immutable source and parent");
   check(Arrays.equals(a,IdealAmberSimplexCoverage.render(p,b)),"deterministic packed output");
   float[]weights=new float[6];
   for(int i=0;i<p.length;i++){
    int k=Vision.ink(a,i);check(k>=0&&k<6,"valid packed ink");if(Quality.luma(p[i])<64)check(k!=1,"deep-white exclusion");
    IdealAmberSimplexCoverage.weights(p[i],1.08f,.25f,55,-3,weights,0);float sum=0;for(float q:weights){check(Float.isFinite(q)&&q>=0,"physical coverage");sum+=q;}
    check(Math.abs(sum-1)<.0001f,"normalized pigment weights");
   }
   check(!IdealAmberSimplexCoverage.improved(p,b,b.clone()),"identity rejected");
   byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealAmberSimplexCoverage.improved(p,b,white),"flat white rejected");
   int[]pixels=p.clone();byte[]selected=IdealAmberSimplexCoverage.select(pixels,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
   for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(selected,i)],"preview packed parity");
   Arrays.fill(p,0xffb6d4e9);check(!IdealAmberSimplexCoverage.accepts(IdealSamples.read(p,w,h)),"blue scene excluded");
   Arrays.fill(p,0xffc7c5c0);check(!IdealAmberSimplexCoverage.accepts(IdealSamples.read(p,w,h)),"neutral scene excluded");
  }
  System.out.println("Amber simplex: source gate, normalized four-pigment coverage, deterministic rendering, safeguards and preview parity passed.");
 }
}
