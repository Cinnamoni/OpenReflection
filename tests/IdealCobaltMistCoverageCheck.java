// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCobaltMistCoverageCheck {
 static void check(boolean yes,String why){if(!yes)throw new AssertionError(why);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;p[i]=x<33?Ultra.rgb(16,42,108):x<58?Ultra.rgb(35,80,125):x<78?Ultra.rgb(85,135,175):x<98?Ultra.rgb(134,138,143):Ultra.rgb(240,220,180);}
  check(IdealCobaltMistCoverage.accepts(IdealSamples.read(p,w,h)),"blue-dominant low-light scene accepted");
  Arrays.fill(p,Ultra.rgb(150,155,160));check(!IdealCobaltMistCoverage.accepts(IdealSamples.read(p,w,h)),"neutral scene excluded");
  check(!IdealCobaltMistCoverage.accepts(null),"null rejected");
  for(int i=0;i<n;i++)p[i]=i%w<48?Ultra.rgb(10,30,90):i%w<80?Ultra.rgb(150,75,28):Ultra.rgb(240,220,180);
  byte[]base=new byte[n/2],donor=new byte[n/2];Arrays.fill(base,(byte)0x33);Arrays.fill(donor,(byte)0x44);
  int[]src=p.clone();byte[]b=base.clone(),d=donor.clone();byte[]a=IdealCobaltMistCoverage.direct(p,base);int changed=0;
  for(int i=0;i<n;i++){int k=Vision.ink(a,i);if(i%w>=48)check(k==3,"warm glint preserved");else if(k!=3){check(k==4,"cool shadow uses its own pigment");changed++;}}
  check(changed>0,"direct opposing pigment corrected");
  a=IdealCobaltMistCoverage.local(p,base,donor);changed=0;
  for(int i=0;i<n;i++){int k=Vision.ink(a,i);if(i%w>=48)check(k==3,"tile guard preserves warm region");else if(k!=3){check(k==4,"optical blue correction");changed++;}}
  check(changed>0,"source-supported local coverage");
  check(Arrays.equals(p,src)&&Arrays.equals(base,b)&&Arrays.equals(donor,d),"immutable inputs");
  Arrays.fill(base,(byte)0x11);a=IdealCobaltMistCoverage.direct(p,base);check(Arrays.equals(a,base),"direct pass retains white");
  Arrays.fill(donor,(byte)0x11);Arrays.fill(base,(byte)0x44);a=IdealCobaltMistCoverage.local(p,base,donor);check(Arrays.equals(a,base),"local pass adds no new dark white");
  System.out.println("Cobalt mist gate, source-supported tiles, warm highlights and immutability passed.");
 }
}
