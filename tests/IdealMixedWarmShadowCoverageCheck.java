// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMixedWarmShadowCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;p[i]=x<22?Ultra.rgb(76,44,20):x<33?Ultra.rgb(22,38,65):x<55?Ultra.rgb(195,110,50):x<65?Ultra.rgb(65,130,175):x<77?Ultra.rgb(80,90,175):x<90?Ultra.rgb(230,190,130):Ultra.rgb(192,161,148);}
  check(IdealMixedWarmShadowCoverage.accepts(IdealSamples.read(p,w,h)),"mixed warm and cool shadow-rich source gate");
  Arrays.fill(p,Ultra.rgb(76,44,20));check(!IdealMixedWarmShadowCoverage.accepts(IdealSamples.read(p,w,h)),"uniform warm excluded");
  check(!IdealMixedWarmShadowCoverage.accepts(null),"null excluded");
  for(int i=0;i<n;i++)p[i]=i%w<40?Ultra.rgb(22,38,65):Ultra.rgb(76,44,20);
  byte[]base=new byte[n/2],donor=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,4);IdealMoonlitCoverage.put(donor,i,3);}
  byte[]b=base.clone(),d=donor.clone();int[]src=p.clone();byte[]a=IdealMixedWarmShadowCoverage.mask(p,base,donor);
  for(int i=0;i<n;i++)check(Vision.ink(a,i)==(i%w<42?4:3),"coherent warm mask excludes cool edge");
  check(Arrays.equals(p,src)&&Arrays.equals(base,b)&&Arrays.equals(donor,d),"immutable inputs");
  check(IdealMixedWarmShadowCoverage.needsCoverage(p,base),"opposing warm blue triggers");
  Arrays.fill(donor,(byte)0x11);check(Arrays.equals(IdealMixedWarmShadowCoverage.mask(p,base,donor),base),"new dark whitespace forbidden");
  Arrays.fill(base,(byte)0x33);check(!IdealMixedWarmShadowCoverage.needsCoverage(p,base),"clean warm skips");
  check(IdealMixedWarmShadowCoverage.choose(p,base)==base,"clean exact return");
  System.out.println("Mixed warm source gate, coherent mask, bright and shadow safeguards passed.");
 }
}
