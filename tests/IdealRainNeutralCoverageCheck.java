// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealRainNeutralCoverageCheck{
 static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;p[i]=x<23?Ultra.rgb(37,50,65):x<80?Ultra.rgb(95,110,128):Ultra.rgb(190,210,220);}
  check(IdealRainNeutralCoverage.accepts(IdealSamples.read(p,w,h)),"muted cyan low-light gate");
  Arrays.fill(p,Ultra.rgb(125,125,125));check(!IdealRainNeutralCoverage.accepts(IdealSamples.read(p,w,h)),"neutral scenes excluded");
  Arrays.fill(p,Ultra.rgb(160,95,65));check(!IdealRainNeutralCoverage.accepts(IdealSamples.read(p,w,h)),"warm scenes excluded");
  check(!IdealRainNeutralCoverage.accepts(null),"null excluded");
  for(int i=0;i<n;i++)p[i]=i%w<40?Ultra.rgb(42,53,63):i%w<80?Ultra.rgb(140,155,175):Ultra.rgb(230,240,245);
  byte[]base=new byte[n/2],donor=new byte[n/2];Arrays.fill(base,(byte)0x33);Arrays.fill(donor,(byte)0x44);
  int[]saved=p.clone();byte[]before=base.clone(),d=donor.clone();
  byte[]a=IdealMoonlitNeutralShadowCoverage.mask(p,base,donor);int changed=0;
  for(int i=0;i<n;i++){int k=Vision.ink(a,i);if(i%w>=40)check(k==3,"mid and bright materials unchanged");else if(k!=3){check(k==4,"compatible blue shadow pigment");changed++;}}
  check(changed>0,"dark muted material corrected");check(Arrays.equals(p,saved)&&Arrays.equals(base,before)&&Arrays.equals(donor,d),"immutable parent and source");
  Arrays.fill(donor,(byte)0x11);check(Arrays.equals(IdealMoonlitNeutralShadowCoverage.mask(p,base,donor),base),"no new shadow white");
  Arrays.fill(donor,(byte)0x44);a=IdealRainNeutralCoverage.blueMask(p,base,donor);changed=0;
  for(int i=0;i<n;i++){int k=Vision.ink(a,i);if(i%w>=38)check(k==3,"eroded blue-shade mask retains boundary and bright regions");else if(k!=3){check(k==4,"source blue shadow revised");changed++;}}
  check(changed>0,"blue material candidate applied");
  Arrays.fill(donor,(byte)0x11);check(Arrays.equals(IdealRainNeutralCoverage.blueMask(p,base,donor),base),"blue mask blocks new dark white");
  System.out.println("Cool rain neutral source gate and mask guards passed.");
 }
}
