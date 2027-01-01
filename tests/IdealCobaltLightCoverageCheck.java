// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCobaltLightCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;
   p[i]=x<22?Ultra.rgb(4,12,92):x<60?Ultra.rgb(18,44,118):x<80?Ultra.rgb(20,62,94):x<98?Ultra.rgb(35,72,140):Ultra.rgb(207,116,71);
  }
  check(IdealCobaltLightCoverage.accepts(IdealSamples.read(p,w,h)),"mixed cobalt landscape");
  Arrays.fill(p,Ultra.rgb(209,161,135));check(!IdealCobaltLightCoverage.accepts(IdealSamples.read(p,w,h)),"skin-rich portrait excluded");
  Arrays.fill(p,Ultra.rgb(50,50,50));check(!IdealCobaltLightCoverage.accepts(IdealSamples.read(p,w,h)),"neutral scene excluded");
  check(!IdealCobaltLightCoverage.accepts(null),"empty scene excluded");
  Arrays.fill(p,Ultra.rgb(10,20,100));byte[]base=new byte[n/2];
  for(int i=0;i<n;i++)IdealMoonlitCoverage.put(base,i,4);
  check(!IdealCobaltLightCoverage.needsCoverage(p,base),"already clean parent skipped");
  check(IdealCobaltLightCoverage.choose(p,base)==base,"clean parent exact");
  for(int i=0;i<n/50;i++)IdealMoonlitCoverage.put(base,i,3);
  check(IdealCobaltLightCoverage.needsCoverage(p,base),"widespread opposing red");
  byte[]b=base.clone();int[]q=p.clone();IdealCobaltLightCoverage.choose(p,base);
  check(Arrays.equals(p,q)&&Arrays.equals(base,b),"immutable source and parent");
  System.out.println("Cobalt-light source gate and conservative red-pigment trigger passed.");
 }
}
