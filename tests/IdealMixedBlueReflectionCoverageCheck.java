// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMixedBlueReflectionCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){
   int x=i%100;
   p[i]=x<30?Ultra.rgb(30,45,100):x<80?Ultra.rgb(25,90,125):x<95?Ultra.rgb(55,105,45):Ultra.rgb(180,145,125);
  }
  check(IdealMixedBlueReflectionCoverage.accepts(IdealSamples.read(p,w,h)),"mixed cyan and green scene accepted");
  for(int i=0;i<n;i++){int x=i%100;p[i]=x<30?Ultra.rgb(30,45,100):x<89?Ultra.rgb(25,90,125):x<95?Ultra.rgb(55,105,45):Ultra.rgb(180,145,125);}
  check(!IdealMixedBlueReflectionCoverage.accepts(IdealSamples.read(p,w,h)),"only incidental green excluded");
  Arrays.fill(p,Ultra.rgb(25,90,125));check(!IdealMixedBlueReflectionCoverage.accepts(IdealSamples.read(p,w,h)),"uniform cyan excluded");
  Arrays.fill(p,Ultra.rgb(210,151,120));check(!IdealMixedBlueReflectionCoverage.accepts(IdealSamples.read(p,w,h)),"warm portrait excluded");
  check(!IdealMixedBlueReflectionCoverage.accepts(null),"null excluded");
  for(int i=0;i<n;i++)p[i]=i%w<16?Ultra.rgb(110,120,40):Ultra.rgb(20,34,67);
  byte[]base=new byte[n/2],donor=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,3);IdealMoonlitCoverage.put(donor,i,4);}
  byte[]b=base.clone(),d=donor.clone();int[]src=p.clone();byte[]a=IdealMixedBlueReflectionCoverage.mask(p,base,donor);
  for(int i=0;i<n;i++)check(Vision.ink(a,i)==(i%w<16?3:4),"preserve olive material");
  check(Arrays.equals(p,src)&&Arrays.equals(base,b)&&Arrays.equals(donor,d),"immutable inputs");
  check(IdealMixedBlueReflectionCoverage.needsCoverage(p,base),"wrong shadow pigments trigger");
  Arrays.fill(donor,(byte)0x11);
  a=IdealMixedBlueReflectionCoverage.mask(p,base,donor);check(Arrays.equals(a,base),"no new shadow whites");
  Arrays.fill(base,(byte)0x44);check(!IdealMixedBlueReflectionCoverage.needsCoverage(p,base),"clean blue skipped");
  check(IdealMixedBlueReflectionCoverage.choose(p,base)==base,"clean exact return");
  System.out.println("Mixed blue reflection gate, immutable local mask and opposing-pigment trigger passed.");
 }
}
