// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealGoldRoseCoverageCheck{
 static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x,v=y%6,z=x*100/w;
   p[i]=z<30?Ultra.rgb(240+v,210+v,145+v):z<60?Ultra.rgb(215+v,125+v,114+v):z<70?Ultra.rgb(124+v,108+v,130+v):z<95?Ultra.rgb(216+v,192+v,182+v):Ultra.rgb(232+v,228+v,225+v);
   IdealMoonlitCoverage.put(base,i,Quality.luma(p[i])>185?1:((x+y)%3==0?4:3));
  }
  check(IdealGoldRoseCoverage.accepts(IdealSamples.read(p,w,h)),"mixed high key gate");
  float[]q=new float[6];
  for(int R=16;R<=250;R+=19)for(int G=16;G<=250;G+=19)for(int B=16;B<=250;B+=19){
   int c=Ultra.rgb(R,G,B);IdealGoldRoseCoverage.warmTriangle(c,-4,1.2f,q);sum(q);IdealGoldRoseCoverage.roseTriangle(c,q);sum(q);
  }
  int[]original=p.clone();byte[]saved=base.clone(),a=IdealGoldRoseCoverage.render(p),b=IdealGoldRoseCoverage.render(p);
  check(Arrays.equals(a,b)&&Arrays.equals(p,original),"deterministic immutable raster");
  for(int i=0;i<p.length;i++)check(Vision.ink(a,i)>=0&&Vision.ink(a,i)<6,"six inks");
  for(int y=30;y<50;y++)for(int x=30;x<50;x++)p[y*w+x]=Ultra.rgb(48,75,123);
  b=IdealGoldRoseCoverage.hold(p,base,a,2);
  for(int y=30;y<50;y++)for(int x=30;x<50;x++)check(Vision.ink(b,y*w+x)==Vision.ink(base,y*w+x),"blue material exact");
  check(Arrays.equals(base,saved),"parent immutable");
  check(!IdealGoldRoseCoverage.improved(p,base,base),"identical rejected");
  int[]trial=original.clone(),calls={0};byte[]selected=IdealGoldRoseCoverage.select(trial,t->{calls[0]++;for(int i=0;i<t.length;i++)t[i]=Photo.palette[Vision.ink(base,i)];return base;});
  check(calls[0]==1,"parent once");for(int i=0;i<trial.length;i++)check(trial[i]==Photo.palette[Vision.ink(selected,i)],"packed preview parity");
  Arrays.fill(p,Ultra.rgb(30,45,60));check(!IdealGoldRoseCoverage.accepts(IdealSamples.read(p,w,h)),"dark negative");
  System.out.println("Gold/rose simplex: normalized six-ink weights, high-key gate, deterministic output, exact blue hold, parent and preview parity.");
 }
 static void sum(float[]q){float s=0;for(float v:q){check(Float.isFinite(v)&&v>=-1e-5f&&v<=1.00001f,"nonnegative coverage");s+=v;}check(Math.abs(s-1)<1e-5f,"coverage sums to one");}
}
