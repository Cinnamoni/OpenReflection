// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolFurCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<30?Ultra.rgb(40,46,59):x<75?Ultra.rgb(117,99,158):x<105?Ultra.rgb(128,125,143):Ultra.rgb(209,207,222);}
  check(IdealCoolFurCoverage.accepts(IdealSamples.read(p,w,h)),"cool muted violet and blue materials");
  Arrays.fill(p,Ultra.rgb(25,40,70));check(!IdealCoolFurCoverage.accepts(IdealSamples.read(p,w,h)),"uniform deep blue excluded");
  Arrays.fill(p,Ultra.rgb(210,200,190));check(!IdealCoolFurCoverage.accepts(IdealSamples.read(p,w,h)),"warm bright excluded");
  check(!IdealCoolFurCoverage.accepts(null),"null gate");
  Arrays.fill(p,Ultra.rgb(65,75,105));byte[]base=new byte[n/2],donor=new byte[n/2];
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,0);IdealMoonlitCoverage.put(donor,i,4);}
  int a=12*w+12,b=12*w+13; p[a]=Ultra.rgb(38,48,73);p[b]=Ultra.rgb(38,48,73);
  IdealMoonlitCoverage.put(donor,a,1);IdealMoonlitCoverage.put(donor,b,3);
  int[]old=p.clone();byte[]oldBase=base.clone(),oldDonor=donor.clone();byte[]out=IdealCoolFurCoverage.local(p,base,donor);
  check(Vision.ink(out,a)==0&&Vision.ink(out,b)==0,"dark white and red dots excluded");
  check(Arrays.equals(p,old)&&Arrays.equals(base,oldBase)&&Arrays.equals(donor,oldDonor),"inputs untouched");
  check(!IdealBrightCelShadowCoverage.improves(p,base,base),"unchanged must not pass");
  System.out.println("Cool fur gate, material mask, red and white shadow protection pass.");
 }
}
