// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBrightCelShadowCoverageCheck {
 static void check(boolean v,String why){if(!v)throw new AssertionError(why);}
 public static void main(String[]args){int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++)p[i]=i%w<10?Ultra.rgb(35,42,48):Ultra.rgb(241,239,234);
  check(IdealBrightCelShadowCoverage.accepts(IdealSamples.read(p,w,h)),"bright neutral field and small dark-material coverage");
  Arrays.fill(p,Ultra.rgb(35,42,48));check(!IdealBrightCelShadowCoverage.accepts(IdealSamples.read(p,w,h)),"dominant low light excluded");
  Arrays.fill(p,Ultra.rgb(245,244,240));check(!IdealBrightCelShadowCoverage.accepts(IdealSamples.read(p,w,h)),"pure paper excluded");
  Arrays.fill(p,Ultra.rgb(155,125,92));check(!IdealBrightCelShadowCoverage.accepts(IdealSamples.read(p,w,h)),"warm middle tone scene excluded");
  check(!IdealBrightCelShadowCoverage.accepts(null),"null excluded");
  Arrays.fill(p,Ultra.rgb(43,50,64));byte[]base=new byte[n/2],donor=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,0);IdealMoonlitCoverage.put(donor,i,4);}
  p[3]=Ultra.rgb(140,80,30);p[4]=Ultra.rgb(220,190,130);p[5]=Ultra.rgb(9,12,16);p[9]=Ultra.rgb(22,30,90);
  IdealMoonlitCoverage.put(donor,6,1);IdealMoonlitCoverage.put(donor,7,2);IdealMoonlitCoverage.put(donor,8,5);
  int[]old=p.clone();byte[]oldBase=base.clone(),oldDonor=donor.clone();byte[]a=IdealBrightCelShadowCoverage.mask(p,base,donor);
  check(Vision.ink(a,2)==4,"cool dark neutral pigment remains available");
  check(Vision.ink(a,3)==0&&Vision.ink(a,4)==0&&Vision.ink(a,5)==0&&Vision.ink(a,9)==0,"outside material, high chroma, deepest shadows preserved");
  check(Vision.ink(a,6)==0&&Vision.ink(a,7)==0&&Vision.ink(a,8)==0,"no new white or opposing pigments");
  check(Arrays.equals(old,p)&&Arrays.equals(oldBase,base)&&Arrays.equals(oldDonor,donor),"pure mask preserves inputs");
  check(!IdealBrightCelShadowCoverage.proof(p,base,base)&&!IdealBrightCelShadowCoverage.improves(p,base,base),"equal proposal keeps parent");
  System.out.println("Bright cel shadow coverage: general source gate, material exclusions, pigment veto and unchanged fallback pass.");
 }
}
