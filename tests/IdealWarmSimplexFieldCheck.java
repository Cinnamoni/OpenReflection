// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWarmSimplexFieldCheck{
 static void check(boolean condition,String message){if(!condition)throw new AssertionError(message);}
 static double maxJump(byte[]raw,int w,int h){
  double prev=0,max=0;int step=Math.max(4,w/40);
  for(int x=0;x+step<=w;x+=step){double sum=0;int n=0;
   for(int y=h/4;y<h*3/4;y++)for(int xx=x;xx<x+step;xx++){sum+=Quality.luma(Studio.PAPER[Vision.ink(raw,y*w+xx)]);n++;}
   double v=sum/n;if(x>0)max=Math.max(max,Math.abs(v-prev));prev=v;
  }return max;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]source=new int[w*h];byte[]base=new byte[source.length/2],bad=new byte[source.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,k=x*100/w;source[i]=k<10?0xff482408:k<70?0xffd2913c:k<85?0xffffc864:k<95?0xffa03018:0xffd2c3a0;
    IdealMoonlitCoverage.put(base,i,k<10?0:k<70?2:k<85?1:3);IdealMoonlitCoverage.put(bad,i,1);
   }
   check(IdealWarmSimplexField.accepts(IdealSamples.read(source,w,h)),"warm golden source gate");
   int[]copy=source.clone();byte[]a=IdealWarmSimplexField.render(source,base);
   check(Arrays.equals(copy,source),"source immutable");
   check(Arrays.equals(a,IdealWarmSimplexField.render(copy,base)),"deterministic source coverage");
   for(int i=0;i<source.length;i++){int k=Vision.ink(a,i);check(k>=0&&k<6,"six packed inks");if(Quality.luma(source[i])<=75)check(k==Vision.ink(base,i),"deep shadows exact");}
   check(!IdealWarmSimplexField.improved(source,base,bad),"shadow-white rejection");
   check(!IdealWarmSimplexField.improved(source,base,base.clone()),"unchanged alternative rejected");
   int[]pixels=source.clone();byte[]selected=IdealWarmSimplexField.select(pixels,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<pixels.length;i++)check(pixels[i]==Photo.palette[Vision.ink(selected,i)],"packed preview parity");
   int[]ramp=new int[source.length];for(int y=0;y<h;y++)for(int x=0;x<w;x++){int l=62+x*147/(w-1);ramp[y*w+x]=Ultra.rgb(Math.min(255,l+35),l,Math.max(0,l-40));}
   byte[]prior=IdealGold.raster(ramp.clone(),Skipper.ideal(),true,2),after=IdealWarmSimplexField.render(ramp,prior);
   check(maxJump(after,w,h)<=maxJump(prior,w,h)+14,"bounded warm gradient transition");
   Arrays.fill(source,0xff243b6c);check(!IdealWarmSimplexField.accepts(IdealSamples.read(source,w,h)),"cool scene excluded");
   Arrays.fill(source,0xffe3e1dd);check(!IdealWarmSimplexField.accepts(IdealSamples.read(source,w,h)),"neutral scene excluded");
  }
  System.out.println("Warm simplex: source gate, deterministic physical coverage, shadow fallback, smooth transition and preview parity passed.");
 }
}
