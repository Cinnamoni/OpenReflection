// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMoonlitNeutralShadowCoverageCheck {
 static void check(boolean v,String why){if(!v)throw new AssertionError(why);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<48?Ultra.rgb(40,50,68):Ultra.rgb(77,90,113);}
  check(IdealMoonlitNeutralShadowCoverage.accepts(IdealSamples.read(p,w,h)),"muted blue twilight with shadow variation");
  Arrays.fill(p,Ultra.rgb(40,50,68));check(!IdealMoonlitNeutralShadowCoverage.accepts(IdealSamples.read(p,w,h)),"predominantly dark remains with specialist");
  Arrays.fill(p,Ultra.rgb(155,125,92));check(!IdealMoonlitNeutralShadowCoverage.accepts(IdealSamples.read(p,w,h)),"warm scenes excluded");
  Arrays.fill(p,Ultra.rgb(210,220,235));check(!IdealMoonlitNeutralShadowCoverage.accepts(IdealSamples.read(p,w,h)),"bright scenes excluded");
  check(!IdealMoonlitNeutralShadowCoverage.accepts(null),"null excluded");
  Arrays.fill(p,Ultra.rgb(40,50,68));byte[]base=new byte[n/2],donor=new byte[n/2];
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,0);IdealMoonlitCoverage.put(donor,i,4);}
  p[3]=Ultra.rgb(100,80,30);p[4]=Ultra.rgb(220,190,130);p[5]=Ultra.rgb(9,12,18);p[9]=Ultra.rgb(26,40,85);
  IdealMoonlitCoverage.put(donor,6,1);IdealMoonlitCoverage.put(donor,7,2);IdealMoonlitCoverage.put(donor,8,5);
  int[]old=p.clone();byte[]oldBase=base.clone(),oldDonor=donor.clone();byte[]a=IdealMoonlitNeutralShadowCoverage.mask(p,base,donor);
  check(Vision.ink(a,2)==4,"blue pigment available in cool neutral shadow");
  check(Vision.ink(a,3)==0&&Vision.ink(a,4)==0&&Vision.ink(a,5)==0&&Vision.ink(a,9)==0,"other materials, high chroma and deepest shadows held");
  check(Vision.ink(a,6)==0&&Vision.ink(a,7)==0&&Vision.ink(a,8)==0,"new white and opposing yellow/green pigments rejected");
  check(Arrays.equals(old,p)&&Arrays.equals(oldBase,base)&&Arrays.equals(oldDonor,donor),"pure mask preserves all inputs");
  check(!IdealMoonlitNeutralShadowCoverage.proof(p,base,base)&&!IdealMoonlitNeutralShadowCoverage.improves(p,base,base),"equal proposal cannot displace parent");
  System.out.println("Moonlit neutral shadow coverage: source gate, material exclusions, pigment veto and unchanged fallback pass.");
 }
}
