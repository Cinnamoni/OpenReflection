// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBlueNightConservationCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  Arrays.fill(p,Ultra.rgb(20,45,85));
  check(IdealBlueNightConservation.accepts(IdealSamples.read(p,w,h)),"cool blue night gate");
  Arrays.fill(p,Ultra.rgb(10,18,30));check(!IdealBlueNightConservation.accepts(IdealSamples.read(p,w,h)),"deep black exclusion");
  Arrays.fill(p,Ultra.rgb(200,203,210));check(!IdealBlueNightConservation.accepts(IdealSamples.read(p,w,h)),"bright scene excluded");
  Arrays.fill(p,Ultra.rgb(20,45,85));byte[]b=new byte[n/2],d=new byte[n/2];
  for(int i=0;i<n;i++)IdealMoonlitCoverage.put(d,i,3);
  // Previously red cannot be reassigned just because the source is cool.
  IdealMoonlitCoverage.put(b,20,3);
  // Strong cool blue uses the original red guard, returning black rather than introducing red.
  byte[]a=IdealBlueNightConservation.conserve(p,b,d);
  check(Vision.ink(a,20)==3&&Vision.ink(a,21)==0,"opposing red guard");
  Arrays.fill(p,Ultra.rgb(44,52,58));
  a=IdealBlueNightConservation.conserve(p,b,d);
  check(Vision.ink(a,21)==4,"replace unintended red with physical blue");
  Arrays.fill(p,Ultra.rgb(75,40,32));
  a=IdealBlueNightConservation.conserve(p,b,d);
  check(Vision.ink(a,21)==3,"true warm red remains");
  Arrays.fill(p,Ultra.rgb(20,45,85));p[5*w+5]=Ultra.rgb(220,220,220);p[10*w+10]=Ultra.rgb(15,20,25);
  for(int i=0;i<n;i++)IdealMoonlitCoverage.put(d,i,4);
  a=IdealBlueNightConservation.conserve(p,b,d);
  check(Vision.ink(a,5*w+6)==0&&Vision.ink(a,10*w+11)==0,"dark and highlight neighbourhood conservation");
  check(Vision.ink(a,20*w+20)==4,"allow cool midtone");
  check(IdealBlueNightConservation.spotsSafe(p,b,b),"no-change proof");
  for(int i=0;i<n;i++)IdealMoonlitCoverage.put(d,i,3);
  check(!IdealBlueNightConservation.spotsSafe(p,b,d),"reject new red flecks");
  // True bright patterned paper must not be collapsed into one uniform pigment.
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int l=188+(x/4%8)*7;p[y*w+x]=Ultra.rgb(l,l,l);
    IdealMoonlitCoverage.put(b,y*w+x,l>207?1:0);
    IdealMoonlitCoverage.put(d,y*w+x,1);
  }
  check(!IdealBlueNightConservation.brightSafe(p,b,d),"pale texture conservation");
  check(!IdealBlueNightConservation.accepts(null),"null gate");
  System.out.println("Blue night gate, red speck budget, true warm red, shadow and highlight conservation passed.");
 }
}
