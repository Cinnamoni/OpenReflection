// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealDaylightCoolShadowCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;p[i]=x<15?Ultra.rgb(45,55,80):x<40?Ultra.rgb(80,110,145):x<70?Ultra.rgb(225,205,175):Ultra.rgb(240,240,240);}
  check(IdealDaylightCoolShadowCoverage.accepts(IdealSamples.read(p,w,h)),"daylight warm/cool gate");
  Arrays.fill(p,Ultra.rgb(120,120,120));check(!IdealDaylightCoolShadowCoverage.accepts(IdealSamples.read(p,w,h)),"neutral scenes excluded");
  check(!IdealDaylightCoolShadowCoverage.accepts(null),"null rejected");
  for(int i=0;i<n;i++)p[i]=i%w<40?Ultra.rgb(45,55,80):i%w<80?Ultra.rgb(210,195,170):Ultra.rgb(250,250,250);
  byte[]base=new byte[n/2],donor=new byte[n/2];Arrays.fill(base,(byte)0x33);Arrays.fill(donor,(byte)0x44);
  int[]src=p.clone();byte[]b=base.clone(),d=donor.clone();
  check(IdealDaylightCoolShadowCoverage.needsCoverage(p,base),"opposing pigment detected");
  byte[]a=IdealDaylightCoolShadowCoverage.mask(p,base,donor);int changed=0;
  for(int i=0;i<n;i++){int k=Vision.ink(a,i);if(i%w>=40)check(k==3,"warm and bright material unchanged");else if(k!=3){check(k==4,"correct shadow pigment");changed++;}}
  check(changed>0,"source compatible shadow revised");
  check(Arrays.equals(p,src)&&Arrays.equals(base,b)&&Arrays.equals(donor,d),"immutable source and donors");
  Arrays.fill(donor,(byte)0x11);check(Arrays.equals(IdealDaylightCoolShadowCoverage.mask(p,base,donor),base),"no new white in shadow");
  Arrays.fill(base,(byte)0x44);check(!IdealDaylightCoolShadowCoverage.needsCoverage(p,base),"clean shadow skip");
  check(IdealDaylightCoolShadowCoverage.choose(p,base)==base,"clean exact return");
  System.out.println("Daylight cool shadow source gate and pigment guards passed.");
 }}
