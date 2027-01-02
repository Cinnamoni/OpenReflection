// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealVioletSunsetCoverageCheck{
 static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]a){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<24?Ultra.rgb(20,25,75):x<66?Ultra.rgb(100,50,180):x<96?Ultra.rgb(220,145,220):Ultra.rgb(250,220,185);}
  // Dark 20%, vivid blue/violet/rose, bright 20–40%, muted <20%.
  check(IdealVioletSunsetCoverage.accepts(IdealSamples.read(p,w,h)),"mixed violet/rose sunset gate");
  Arrays.fill(p,Ultra.rgb(90,130,190));check(!IdealVioletSunsetCoverage.accepts(IdealSamples.read(p,w,h)),"plain blue excluded");
  Arrays.fill(p,Ultra.rgb(200,150,90));check(!IdealVioletSunsetCoverage.accepts(IdealSamples.read(p,w,h)),"warm image excluded");
  check(!IdealVioletSunsetCoverage.accepts(null),"null excluded");
  for(int i=0;i<n;i++)p[i]=i%w<60?Ultra.rgb(30,40,80):Ultra.rgb(150,95,110);
  byte[]b=new byte[n/2],d=new byte[n/2];Arrays.fill(b,(byte)0x00);Arrays.fill(d,(byte)0x55);
  int[]src=p.clone();byte[]before=b.clone(),donor=d.clone();byte[]v=IdealVioletSunsetCoverage.mask(p,b,d);
  for(int i=0;i<n;i++)check(Vision.ink(v,i)==(i%w<59?4:0),"cool interior only");
  check(Arrays.equals(src,p)&&Arrays.equals(before,b)&&Arrays.equals(d,donor),"immutable source/parent/donor");
  Arrays.fill(d,(byte)0x11);check(Arrays.equals(b,IdealVioletSunsetCoverage.mask(p,b,d)),"deep white rejected");
  System.out.println("Violet sunset source gate, cool neighbourhood and deep-white guards passed.");
 }
}
