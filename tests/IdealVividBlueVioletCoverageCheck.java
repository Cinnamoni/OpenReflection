// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealVividBlueVioletCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;
   p[i]=x<15?Ultra.rgb(4,6,100):x<35?Ultra.rgb(30,25,170):x<60?Ultra.rgb(95,70,215):x<90?Ultra.rgb(25,90,230):Ultra.rgb(229,226,255);
  }
  check(IdealVividBlueVioletCoverage.accepts(IdealSamples.read(p,w,h)),"saturated blue-violet scene accepted");
  Arrays.fill(p,Ultra.rgb(209,161,135));check(!IdealVividBlueVioletCoverage.accepts(IdealSamples.read(p,w,h)),"skin-rich portrait excluded");
  Arrays.fill(p,Ultra.rgb(50,50,50));check(!IdealVividBlueVioletCoverage.accepts(IdealSamples.read(p,w,h)),"neutral scene excluded");
  check(!IdealVividBlueVioletCoverage.accepts(null),"null excluded");
  for(int i=0;i<n;i++)p[i]=i%w<16?Ultra.rgb(235,230,248):Ultra.rgb(12,30,140);
  byte[]base=new byte[n/2],donor=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,3);IdealMoonlitCoverage.put(donor,i,4);}
  byte[]original=base.clone(),d0=donor.clone();int[]src=p.clone();byte[]a=IdealVividBlueVioletCoverage.mask(p,base,donor);
  for(int i=0;i<n;i++)check(Vision.ink(a,i)==(i%w<16?3:4),"only cool shadow pixels change");
  check(Arrays.equals(p,src)&&Arrays.equals(base,original)&&Arrays.equals(donor,d0),"immutable inputs");
  check(IdealVividBlueVioletCoverage.needsCoverage(p,base),"large opposing red burden");
  check(!IdealVividBlueVioletCoverage.needsCoverage(p,donor),"clean blue raster skipped");
  check(IdealVividBlueVioletCoverage.choose(p,donor)==donor,"clean parent exact");
  System.out.println("Vivid blue-violet source gate, immutable material mask and conservative early exit passed.");
 }
}
