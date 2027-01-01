// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolVioletTwilightCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<42?Ultra.rgb(30,43,91):x<72?Ultra.rgb(20,20,24):x<96?Ultra.rgb(85,71,108):Ultra.rgb(130,130,140);}
  check(IdealCoolVioletTwilightCoverage.accepts(IdealSamples.read(p,w,h)),"dominant cool dark and violet twilight");
  Arrays.fill(p,Ultra.rgb(30,43,91));check(!IdealCoolVioletTwilightCoverage.accepts(IdealSamples.read(p,w,h)),"uniform saturated dark sky excluded");
  Arrays.fill(p,Ultra.rgb(220,215,210));check(!IdealCoolVioletTwilightCoverage.accepts(IdealSamples.read(p,w,h)),"bright paper excluded");
  check(!IdealCoolVioletTwilightCoverage.accepts(null),"null excluded");
  Arrays.fill(p,Ultra.rgb(100,78,128));byte[]base=new byte[n/2],donor=new byte[n/2];
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,0);IdealMoonlitCoverage.put(donor,i,4);}
  p[0]=Ultra.rgb(5,5,10);p[1]=Ultra.rgb(155,130,115);p[2]=Ultra.rgb(225,225,230);p[3]=Ultra.rgb(31,44,83);IdealMoonlitCoverage.put(donor,3,1);
  int[]old=p.clone();byte[]o=base.clone(),d=donor.clone();byte[]a=IdealCoolVioletTwilightCoverage.mask(p,base,donor);
  check(Vision.ink(a,0)==0&&Vision.ink(a,1)==0&&Vision.ink(a,2)==0,"silhouette, warm material and highlights retained");
  check(Vision.ink(a,3)==0,"no new white in cool shadow");
  check(Vision.ink(a,4)==4,"cool violet material remains eligible");
  check(Arrays.equals(p,old)&&Arrays.equals(base,o)&&Arrays.equals(donor,d),"pure mask preserves inputs");
  check(!IdealBrightCelShadowCoverage.proof(p,base,base)&&!IdealBrightCelShadowCoverage.improves(p,base,base),"unchanged result not accepted");
  System.out.println("Cool violet twilight: gate, source material mask, dark white protection and pure fallback pass.");
 }
}
