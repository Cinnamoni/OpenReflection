// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCyanMistCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%5;
   p[i]=k<20?Ultra.rgb(24+t,50+t,76+t):k<80?Ultra.rgb(64+t,112+t,144+t):Ultra.rgb(121+t,169+t,203+t);
   IdealMoonlitCoverage.put(b,i,k<20?0:4);
  }
  check(IdealCyanMistCoverage.accepts(IdealSamples.read(p,w,h)),"cyan shadow gate");
  int[]original=p.clone();byte[]packed=b.clone(),a=IdealCyanMistCoverage.render(p,b);
  check(Arrays.equals(original,p)&&Arrays.equals(packed,b),"immutable inputs");
  check(Arrays.equals(a,IdealCyanMistCoverage.render(p,b)),"deterministic");
  for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<108)check(Vision.ink(a,i)!=3,"no new cool shadow red");
  check(!IdealCyanMistCoverage.improved(p,b,b.clone()),"identity rejected");
  byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealCyanMistCoverage.improved(p,b,white),"white rejected");
  int[]pix=p.clone();byte[]selected=IdealCyanMistCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview invariant");
  Arrays.fill(p,0xffbf9260);check(!IdealCyanMistCoverage.accepts(IdealSamples.read(p,w,h)),"warm excluded");
  Arrays.fill(p,0xff488cb4);check(!IdealCyanMistCoverage.accepts(IdealSamples.read(p,w,h)),"no shadow excluded");
 }System.out.println("Cyan mist: shadow gate, deterministic immutable rendering and packed fallback verified.");}
}
