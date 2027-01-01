// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBrightBlueShadowCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<36?Ultra.rgb(90,150,210):x<90?Ultra.rgb(150,190,245):x<108?Ultra.rgb(30,45,95):Ultra.rgb(220,220,220);}
  check(IdealBrightBlueShadowCoverage.accepts(IdealSamples.read(p,w,h)),"high-key, almost entirely blue/cyan mixed source");
  Arrays.fill(p,Ultra.rgb(30,45,95));check(!IdealBrightBlueShadowCoverage.accepts(IdealSamples.read(p,w,h)),"uniform night excluded");
  Arrays.fill(p,Ultra.rgb(215,203,190));check(!IdealBrightBlueShadowCoverage.accepts(IdealSamples.read(p,w,h)),"warm daylight excluded");
  check(!IdealBrightBlueShadowCoverage.accepts(null),"null excluded");
  byte[]base=new byte[n/2];int[]before=p.clone();byte[]original=base.clone();byte[]result=IdealBrightBlueShadowCoverage.choose(p,base);
  check(Arrays.equals(p,before)&&Arrays.equals(base,original),"proposal preserves inputs");
  check(result==base,"unchanged uniform bright warm source is retained");
  System.out.println("Bright blue shadow gate and parent retention passed.");
 }
}
