// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolBlueShadowCoverageCheck {
 static void check(boolean v,String why){if(!v)throw new AssertionError(why);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<48?Ultra.rgb(20,50,85):x<114?Ultra.rgb(35,95,140):Ultra.rgb(210,220,235);}
  check(IdealCoolBlueShadowCoverage.accepts(IdealSamples.read(p,w,h)),"coherent cool night with moderate shadows");
  Arrays.fill(p,Ultra.rgb(20,50,85));
  check(!IdealCoolBlueShadowCoverage.accepts(IdealSamples.read(p,w,h)),"predominantly deep dark remains with specialist");
  Arrays.fill(p,Ultra.rgb(155,125,92));
  check(!IdealCoolBlueShadowCoverage.accepts(IdealSamples.read(p,w,h)),"warm scenes excluded");
  Arrays.fill(p,Ultra.rgb(210,220,235));
  check(!IdealCoolBlueShadowCoverage.accepts(IdealSamples.read(p,w,h)),"bright scenes excluded");
  check(!IdealCoolBlueShadowCoverage.accepts(null),"null excluded");
  Arrays.fill(p,Ultra.rgb(40,58,82));byte[]base=new byte[n/2],donor=new byte[n/2];
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,0);IdealMoonlitCoverage.put(donor,i,4);}
  p[3]=Ultra.rgb(120,80,30);p[4]=Ultra.rgb(220,190,130);p[5]=Ultra.rgb(9,12,18);
  IdealMoonlitCoverage.put(donor,6,1);IdealMoonlitCoverage.put(donor,7,2);IdealMoonlitCoverage.put(donor,8,5);
  int[]old=p.clone();byte[]oldBase=base.clone(),oldDonor=donor.clone();
  byte[]a=IdealCoolBlueShadowCoverage.mask(p,base,donor);
  check(Vision.ink(a,2)==4,"cool blue retained");
  check(Vision.ink(a,3)==0&&Vision.ink(a,4)==0&&Vision.ink(a,5)==0,"other materials and deepest shadows held");
  check(Vision.ink(a,6)==0&&Vision.ink(a,7)==0&&Vision.ink(a,8)==0,"new dark paper and opposing yellow/green pigments rejected");
  check(Arrays.equals(old,p)&&Arrays.equals(oldBase,base)&&Arrays.equals(oldDonor,donor),"pure mask preserves all inputs");
  check(!IdealCoolBlueShadowCoverage.proof(p,base,base)&&!IdealCoolBlueShadowCoverage.improves(p,base,base),"equal proposal cannot displace parent");
  System.out.println("Cool blue shadow coverage: general source gate, material exclusions and strict unchanged fallback pass.");
 }
}
