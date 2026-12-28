// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMixedGoldenDaylightCheck{
 static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x,v=y%8,z=x*100/w;
   p[i]=z<30?Ultra.rgb(229+v,174+v,104+v):z<50?Ultra.rgb(222+v,215+v,205+v):z<70?Ultra.rgb(204+v,170+v,154+v):z<85?Ultra.rgb(135+v,190+v,230+v):Ultra.rgb(166+v,104+v,65+v);
   IdealMoonlitCoverage.put(base,i,Quality.luma(p[i])>180?1:((x+y)%2==0?3:2));
  }
  check(IdealMixedGoldenDaylight.accepts(IdealSamples.read(p,w,h)),"golden daylight gate");
  int[]original=p.clone();byte[]saved=base.clone(),d=IdealDaylightCoverage.renderAutumnWash(p.clone());
  byte[]a=IdealMixedGoldenDaylight.repair(p,base,d,2,0,0,1);
  check(Arrays.equals(p,original)&&Arrays.equals(base,saved),"immutable input");
  check(Arrays.equals(a,IdealMixedGoldenDaylight.repair(p,base,d,2,0,0,1)),"deterministic");
  byte[]b=IdealMixedGoldenDaylight.local(p,base,a,4,0);
  for(int i=0;i<p.length;i++)check(Vision.ink(b,i)>=0&&Vision.ink(b,i)<6,"valid ink");
  check(!IdealMixedGoldenDaylight.improved(p,base,base),"identical rejected");
  int[]q=p.clone(),calls={0};byte[]r=IdealMixedGoldenDaylight.select(q,t->{calls[0]++;for(int i=0;i<t.length;i++)t[i]=Photo.palette[Vision.ink(base,i)];return base;});
  check(calls[0]==1,"parent once");for(int i=0;i<q.length;i++)check(q[i]==Photo.palette[Vision.ink(r,i)],"packed preview parity");
  Arrays.fill(p,Ultra.rgb(29,55,89));check(!IdealMixedGoldenDaylight.accepts(IdealSamples.read(p,w,h)),"dark cool negative");
  System.out.println("Mixed golden daylight: hue gate, deterministic immutable local repair, six inks and packed preview parity.");
 }
}
