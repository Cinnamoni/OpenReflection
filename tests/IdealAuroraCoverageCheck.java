// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealAuroraCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
 for(int w:new int[]{120,300}){
  int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%7;
   p[i]=k<5?Ultra.rgb(22+t,44+t,65+t):k<45?Ultra.rgb(105+t,225+t,245+t):k<80?Ultra.rgb(44+t,122+t,165+t):k<90?Ultra.rgb(80+t,170+t,105+t):Ultra.rgb(214+t,216+t,220+t);
   IdealMoonlitCoverage.put(b,i,k<5?0:k<45?1:k<80?((x+y)%2==0?4:1):k<90?5:1);
  }
  check(IdealAuroraCoverage.accepts(IdealSamples.read(p,w,h)),"cyan blue green gate");int[]src=p.clone();byte[]saved=b.clone(),a=IdealAuroraCoverage.render(p,b);
  check(Arrays.equals(src,p)&&Arrays.equals(saved,b),"immutable source/parent");
  check(Arrays.equals(a,IdealAuroraCoverage.render(p,b)),"deterministic packed result");
  for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);check(k>=0&&k<6,"valid ink");if(Quality.luma(p[i])<64)check(k!=1,"no new shadow white");}
  check(!IdealAuroraCoverage.improved(p,b,b.clone()),"identity rejected");
  byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealAuroraCoverage.improved(p,b,white),"flat white rejected");
  int[]pixels=p.clone();byte[]chosen=IdealAuroraCoverage.select(pixels,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(chosen,i)],"preview parity");
  Arrays.fill(p,0xffabb9cc);check(!IdealAuroraCoverage.accepts(IdealSamples.read(p,w,h)),"uniform neutral excluded");
  Arrays.fill(p,0xffc87245);check(!IdealAuroraCoverage.accepts(IdealSamples.read(p,w,h)),"warm excluded");
 }
 System.out.println("Aurora coverage: pure source gate, immutable packed render, deterministic guard and preview parity passed.");
 }
}
