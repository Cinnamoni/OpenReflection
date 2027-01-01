// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMixedNightBlueCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;
   p[i]=x<40?Ultra.rgb(9,13,24):x<60?Ultra.rgb(25,27,59):x<85?Ultra.rgb(18,42,115):x<92?Ultra.rgb(125,45,25):Ultra.rgb(75,55,70);
  }
  check(IdealMixedNightBlueCoverage.accepts(IdealSamples.read(p,w,h)),"dark mixed-light scene accepted");
  Arrays.fill(p,Ultra.rgb(210,151,120));check(!IdealMixedNightBlueCoverage.accepts(IdealSamples.read(p,w,h)),"bright warm portrait excluded");
  Arrays.fill(p,Ultra.rgb(30,30,30));check(!IdealMixedNightBlueCoverage.accepts(IdealSamples.read(p,w,h)),"neutral scene excluded");
  check(!IdealMixedNightBlueCoverage.accepts(null),"null excluded");
  for(int i=0;i<n;i++)p[i]=i%w<16?Ultra.rgb(220,85,25):Ultra.rgb(20,34,67);
  byte[]base=new byte[n/2],donor=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,3);IdealMoonlitCoverage.put(donor,i,4);}
  byte[]b=base.clone(),d=donor.clone();int[]src=p.clone();byte[]a=IdealMixedNightBlueCoverage.mask(p,base,donor);
  for(int i=0;i<n;i++)check(Vision.ink(a,i)==(i%w<16?3:4),"preserve warm source");
  check(Arrays.equals(p,src)&&Arrays.equals(base,b)&&Arrays.equals(donor,d),"immutable inputs");
  check(!IdealMixedNightBlueCoverage.needsCoverage(p,base),"clean parent skipped");
  for(int i=0;i<n/20;i++)if(i%w>=16)IdealMoonlitCoverage.put(base,i,1);
  check(IdealMixedNightBlueCoverage.needsCoverage(p,base),"incorrect dark whites trigger");
  byte[]c=base.clone();IdealMixedNightBlueCoverage.choose(p,base);
  check(Arrays.equals(base,c)&&Arrays.equals(p,src),"parent not mutated");
  System.out.println("Mixed-night source gate, immutable source-local mask and shadow-white trigger passed.");
 }
}
