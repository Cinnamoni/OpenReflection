// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealNeonCyanCoverageCheck {
 static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++)p[i]=i%w<w/2?Ultra.rgb(5,25,65):Ultra.rgb(20,140,180);
  check(IdealNeonCyanCoverage.accepts(IdealSamples.read(p,w,h)),"dark cyan/blue gate");
  Arrays.fill(p,Ultra.rgb(200,150,80));check(!IdealNeonCyanCoverage.accepts(IdealSamples.read(p,w,h)),"warm material excluded");
  Arrays.fill(p,Ultra.rgb(100,100,100));check(!IdealNeonCyanCoverage.accepts(IdealSamples.read(p,w,h)),"neutral material excluded");
  check(!IdealNeonCyanCoverage.accepts(null),"missing stats excluded");
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<40?Ultra.rgb(20,140,180):x<80?Ultra.rgb(5,25,65):Ultra.rgb(220,150,90);}
  byte[]b=new byte[n/2],d=new byte[n/2];Arrays.fill(b,(byte)0x55);Arrays.fill(d,(byte)0x66);
  int[]src=p.clone();byte[]parent=b.clone(),donor=d.clone();
  byte[]a=IdealNeonCyanCoverage.mask(p,b,d);
  for(int i=0;i<n;i++)check(Vision.ink(a,i)==(i%w<40?5:4),"only source cyan material changes");
  check(Arrays.equals(p,src)&&Arrays.equals(b,parent)&&Arrays.equals(d,donor),"immutable source, parent and donor");
  Arrays.fill(d,(byte)0x22);check(Arrays.equals(b,IdealNeonCyanCoverage.mask(p,b,d)),"no new yellow in cyan");
  Arrays.fill(d,(byte)0x33);check(Arrays.equals(b,IdealNeonCyanCoverage.mask(p,b,d)),"no new red in cyan");
  Arrays.fill(p,Ultra.rgb(20,95,140));Arrays.fill(d,(byte)0x11);check(Arrays.equals(b,IdealNeonCyanCoverage.mask(p,b,d)),"no new white in lower luminance cyan");
  System.out.println("Neon cyan gate and pigment guards passed.");
 }
}
