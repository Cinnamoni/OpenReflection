// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealVioletMoonShadowCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;p[i]=x<25?Ultra.rgb(60,40,100):x<55?Ultra.rgb(105,60,155):x<85?Ultra.rgb(245,185,242):Ultra.rgb(160,80,170);}
  check(IdealVioletMoonShadowCoverage.accepts(IdealSamples.read(p,w,h)),"violet and rose night scene gate");
  Arrays.fill(p,Ultra.rgb(120,120,120));check(!IdealVioletMoonShadowCoverage.accepts(IdealSamples.read(p,w,h)),"unrelated neutral input excluded");
  check(!IdealVioletMoonShadowCoverage.accepts(null),"null rejected");
  for(int i=0;i<n;i++)p[i]=i%w<40?Ultra.rgb(40,30,75):i%w<80?Ultra.rgb(245,185,242):Ultra.rgb(170,110,45);
  byte[]base=new byte[n/2],donor=new byte[n/2];Arrays.fill(base,(byte)0x33);Arrays.fill(donor,(byte)0x44);
  int[]src=p.clone();byte[]b=base.clone(),d=donor.clone();
  check(IdealVioletMoonShadowCoverage.needsCoverage(p,base),"opposing pigment detected");
  byte[]a=IdealVioletMoonShadowCoverage.mask(p,base,donor);int changed=0;
  for(int i=0;i<n;i++){int k=Vision.ink(a,i);if(i%w>=38)check(k==3,"preserve boundary, bright rose and warm material");else if(k!=3){check(k==4,"correct shadow pigment");changed++;}}
  check(changed>0,"coherent shadow revised");
  check(Arrays.equals(p,src)&&Arrays.equals(base,b)&&Arrays.equals(donor,d),"immutable source and donors");
  Arrays.fill(donor,(byte)0x11);check(Arrays.equals(IdealVioletMoonShadowCoverage.mask(p,base,donor),base),"no new white in dark areas");
  Arrays.fill(base,(byte)0x44);check(!IdealVioletMoonShadowCoverage.needsCoverage(p,base),"clean shadow skip");
  check(IdealVioletMoonShadowCoverage.choose(p,base)==base,"clean render exact return");
  System.out.println("Violet moon source gate, coherent shadow mask and glint/warm holds passed.");
 }}
