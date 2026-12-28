// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealDeepBlueStructureCheck{
 static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x,v=y%8,z=x*100/w;
   p[i]=z<50?Ultra.rgb(20+v,35+v,80+v):z<75?Ultra.rgb(15+v,45+v,65+v):z<90?Ultra.rgb(38+v,65+v,105+v):Ultra.rgb(75+v,85+v,105+v);
   IdealMoonlitCoverage.put(base,i,Quality.luma(p[i])>65?(x+y)%2==0?4:0:(x+y)%4==0?4:0);
  }
  check(IdealDeepBlueStructure.accepts(IdealSamples.read(p,w,h)),"deep cool gate");
  int[]original=p.clone();byte[]saved=base.clone(),d=IdealDarkVioletCoverage.render(p.clone());
  byte[]a=IdealDeepBlueStructure.local(p,base,d,4,.8f,35,0,1.1f);
  check(Arrays.equals(p,original)&&Arrays.equals(base,saved),"immutable input");
  check(Arrays.equals(a,IdealDeepBlueStructure.local(p,base,d,4,.8f,35,0,1.1f)),"deterministic");
  byte[]g=IdealDeepBlueStructure.protect(p,base,a,65,38,1);
  for(int y=0;y<h;y++)for(int x=w*9/10;x<w;x++){int i=y*w+x;check(Vision.ink(g,i)==Vision.ink(base,i),"muted midtone restored");}
  byte[]z=IdealDeepBlueStructure.clean(p,g,35,105,0,8,8,0);
  for(int i=0;i<p.length;i++)check(Vision.ink(z,i)>=0&&Vision.ink(z,i)<6,"six inks");
  check(!IdealDeepBlueStructure.improved(p,base,base),"identical rejected");
  int[]q=p.clone(),calls={0};byte[]r=IdealDeepBlueStructure.select(q,t->{calls[0]++;for(int i=0;i<t.length;i++)t[i]=Photo.palette[Vision.ink(base,i)];return base;});
  check(calls[0]==1,"parent once");for(int i=0;i<q.length;i++)check(q[i]==Photo.palette[Vision.ink(r,i)],"packed preview parity");
  Arrays.fill(p,Ultra.rgb(229,185,105));check(!IdealDeepBlueStructure.accepts(IdealSamples.read(p,w,h)),"warm bright negative");
  System.out.println("Deep blue structure: hue gate, deterministic local luma quota, muted material guard, six inks and packed preview parity.");
 }
}
