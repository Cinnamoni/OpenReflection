// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealAutumnGoldCoverageCheck{
 static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;p[i]=x<25?Ultra.rgb(95,40,15):x<65?Ultra.rgb(200,105,25):Ultra.rgb(250,220,100);}
  check(IdealAutumnGoldCoverage.accepts(IdealSamples.read(p,w,h)),"warm red-gold shadow gate");
  Arrays.fill(p,Ultra.rgb(90,140,200));check(!IdealAutumnGoldCoverage.accepts(IdealSamples.read(p,w,h)),"cool scenes excluded");
  Arrays.fill(p,Ultra.rgb(125,125,125));check(!IdealAutumnGoldCoverage.accepts(IdealSamples.read(p,w,h)),"neutral scenes excluded");
  check(!IdealAutumnGoldCoverage.accepts(null),"null excluded");
  for(int i=0;i<n;i++)p[i]=i%w<40?Ultra.rgb(100,60,25):i%w<80?Ultra.rgb(210,185,170):Ultra.rgb(250,250,250);
  byte[]base=new byte[n/2],donor=new byte[n/2];Arrays.fill(base,(byte)0x44);Arrays.fill(donor,(byte)0x33);
  int[]saved=p.clone();byte[]before=base.clone(),d=donor.clone();
  byte[]a=IdealGoldenBacklightCoverage.field(p,base,donor,115,2);int changed=0;
  for(int i=0;i<n;i++){int k=Vision.ink(a,i);if(i%w>=38)check(k==4,"warm mask preserves boundaries and bright material");else if(k!=4){check(k==3,"source warm pigment revised");changed++;}}
  check(changed>0,"warm dark material corrected");check(Arrays.equals(p,saved)&&Arrays.equals(base,before)&&Arrays.equals(donor,d),"immutable source and parent");
  Arrays.fill(donor,(byte)0x11);for(int i=0;i<n;i++)p[i]=Ultra.rgb(55,35,20);check(Arrays.equals(IdealGoldenBacklightCoverage.field(p,base,donor,115,2),base),"no new white in deep shadows");
  System.out.println("Warm red-gold source gate and mask guards passed.");
 }
}
