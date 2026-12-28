// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolNeutralFieldCheck{
 static void check(boolean condition,String message){if(!condition)throw new AssertionError(message);}
 static double adjacentStripJump(byte[]raw,int w,int h){
  double previous=0,max=0;int stride=Math.max(3,w/40);
  for(int x=0;x+stride<=w;x+=stride){double sum=0;int count=0;
   for(int y=h/4;y<3*h/4;y++)for(int xx=x;xx<x+stride;xx++){sum+=Quality.luma(Studio.PAPER[Vision.ink(raw,y*w+xx)]);count++;}
   double a=sum/count;if(x>0)max=Math.max(max,Math.abs(a-previous));previous=a;
  }return max;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]source=new int[w*h];byte[]base=new byte[source.length/2],bad=new byte[source.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,q=x*100/w;
    source[i]=q<10?0xff303238:q<50?0xffd6dce8:q<75?0xffb9bbbf:q<90?0xff7882a0:0xffc0aca4;
    IdealMoonlitCoverage.put(base,i,Quality.luma(source[i])<65?0:q<50?1:4);IdealMoonlitCoverage.put(bad,i,1);
   }
   check(IdealCoolNeutralField.accepts(IdealSamples.read(source,w,h)),"cool high-key source gate");
   int[]copy=source.clone();byte[]a=IdealCoolNeutralField.render(source,base);
   check(Arrays.equals(source,copy),"source immutable");
   check(Arrays.equals(a,IdealCoolNeutralField.render(source.clone(),base)),"deterministic local field coverage");
   for(int i=0;i<source.length;i++){int k=Vision.ink(a,i);check(k>=0&&k<6,"six packed inks");
    int c=source[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
    if(l<100||r-g>12&&r-b>20)check(k==Vision.ink(base,i),"dark/warm parent exact");
   }
   check(!IdealCoolNeutralField.improved(source,base,bad),"reject incompatible bright shadow dots");
   check(!IdealCoolNeutralField.improved(source,base,base.clone()),"unchanged candidate rejected");
   int[]p=source.clone();byte[]selected=IdealCoolNeutralField.select(p,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<p.length;i++)check(p[i]==Photo.palette[Vision.ink(selected,i)],"packed preview parity");
   // Smooth source ramp crosses the low-luminance and neutral-hue
   // transition masks. Integrated strips must not acquire a large jump.
   int[]ramp=new int[source.length];for(int y=0;y<h;y++)for(int x=0;x<w;x++){int l=92+x*134/(w-1),r=l-5,g=l,b=Math.min(255,l+9);ramp[y*w+x]=Ultra.rgb(r,g,b);}
   byte[]prior=IdealNeutralPigment.raster(ramp.clone(),Skipper.ideal(),true),after=IdealCoolNeutralField.render(ramp,prior);
   check(adjacentStripJump(after,w,h)<=adjacentStripJump(prior,w,h)+12,"bounded integrated gradient transition");
   Arrays.fill(source,0xff172040);check(!IdealCoolNeutralField.accepts(IdealSamples.read(source,w,h)),"dark scene excluded");
   Arrays.fill(source,0xffe7b49a);check(!IdealCoolNeutralField.accepts(IdealSamples.read(source,w,h)),"warm scene excluded");
  }
  System.out.println("Cool neutral field: source gate, local coverage determinism, warm/dark preservation, and packed preview parity passed.");
 }
}
