// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSunlitLandscapeCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2];
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%3;
  p[i]=k<20?Ultra.rgb(62+t,45+t,30+t):k<40?Ultra.rgb(105+t,89+t,62+t):k<70?Ultra.rgb(200+t,172+t,98+t):Ultra.rgb(240+t,220+t,150+t);
  IdealMoonlitCoverage.put(b,i,k<20?(t==0?3:0):k<40?3:k<70?2:1);
 }
 check(IdealSunlitLandscapeCoverage.accepts(IdealSamples.read(p,w,h)),"sunlit landscape gate");
 int[]src=p.clone();byte[]old=b.clone(),a=IdealSunlitLandscapeCoverage.render(p,b);
 check(Arrays.equals(src,p)&&Arrays.equals(old,b),"immutable inputs");
 check(Arrays.equals(a,IdealSunlitLandscapeCoverage.render(p,b)),"deterministic rendering");
 for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<78)check(Vision.ink(a,i)==Vision.ink(b,i),"exact shadow phase preserved");
 check(!IdealSunlitLandscapeCoverage.improved(p,b,b.clone()),"identity rejected");
 int[]pix=p.clone();byte[]selected=IdealSunlitLandscapeCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
 for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview invariant");
 Arrays.fill(p,0xff606060);check(!IdealSunlitLandscapeCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
 Arrays.fill(p,0xff4050c0);check(!IdealSunlitLandscapeCoverage.accepts(IdealSamples.read(p,w,h)),"blue excluded");
 }System.out.println("Sunlit landscape source gate, deterministic rendering and exact shadow phase verified.");}
}
