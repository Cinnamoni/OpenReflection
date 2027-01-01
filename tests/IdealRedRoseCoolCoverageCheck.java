// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealRedRoseCoolCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;p[i]=x<53?Ultra.rgb(148,48,70):x<73?Ultra.rgb(35,44,65):x<85?Ultra.rgb(195,155,135):Ultra.rgb(120,45,40);}
  check(IdealRedRoseCoolCoverage.accepts(IdealSamples.read(p,w,h)),"mixed red rose and cool shadow scene accepted");
  Arrays.fill(p,Ultra.rgb(148,48,70));check(!IdealRedRoseCoolCoverage.accepts(IdealSamples.read(p,w,h)),"uniform rose excluded");
  Arrays.fill(p,Ultra.rgb(35,44,65));check(!IdealRedRoseCoolCoverage.accepts(IdealSamples.read(p,w,h)),"uniform blue excluded");
  check(!IdealRedRoseCoolCoverage.accepts(null),"null excluded");
  for(int i=0;i<n;i++)p[i]=i%w<40?Ultra.rgb(190,145,130):Ultra.rgb(35,44,65);
  byte[]base=new byte[n/2],donor=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,2);IdealMoonlitCoverage.put(donor,i,4);}
  byte[]b=base.clone(),d=donor.clone();int[]src=p.clone();byte[]a=IdealRedRoseCoolCoverage.mask(p,base,donor);
  for(int i=0;i<n;i++)check(Vision.ink(a,i)==(i%w<40?2:4),"preserve warm skin");
  check(Arrays.equals(p,src)&&Arrays.equals(base,b)&&Arrays.equals(donor,d),"immutable inputs");
  check(IdealRedRoseCoolCoverage.needsCoverage(p,base),"wrong pigment triggers");
  Arrays.fill(donor,(byte)0x11);check(Arrays.equals(IdealRedRoseCoolCoverage.mask(p,base,donor),base),"no new dark white");
  Arrays.fill(donor,(byte)0x33);check(Arrays.equals(IdealRedRoseCoolCoverage.mask(p,base,donor),base),"no new red in distinctly blue");
  Arrays.fill(base,(byte)0x44);check(!IdealRedRoseCoolCoverage.needsCoverage(p,base),"clean blue skips");
  check(IdealRedRoseCoolCoverage.choose(p,base)==base,"clean exact return");
  System.out.println("Red rose cool-shadow gate, material mask, pigment safeguards and immutable inputs passed.");
 }
}
