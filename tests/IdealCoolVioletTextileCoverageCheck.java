// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolVioletTextileCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<24?Ultra.rgb(32,44,68):x<72?Ultra.rgb(108,89,142):x<96?Ultra.rgb(129,127,142):Ultra.rgb(213,209,226);}
  check(IdealCoolVioletTextileCoverage.accepts(IdealSamples.read(p,w,h)), "cool violet and blue mid-key mixed materials");
  Arrays.fill(p,Ultra.rgb(25,40,70));check(!IdealCoolVioletTextileCoverage.accepts(IdealSamples.read(p,w,h)),"dark uniform field excluded");
  Arrays.fill(p,Ultra.rgb(220,212,204));check(!IdealCoolVioletTextileCoverage.accepts(IdealSamples.read(p,w,h)),"warm bright field excluded");
  check(!IdealCoolVioletTextileCoverage.accepts(null),"null excluded");
  Arrays.fill(p,Ultra.rgb(100,90,123));byte[]base=new byte[n/2],donor=new byte[n/2];
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,0);IdealMoonlitCoverage.put(donor,i,4);}
  p[0]=Ultra.rgb(210,210,230);
  for(int y=10;y<15;y++)for(int x=10;x<15;x++)p[y*w+x]=Ultra.rgb(30,42,60);
  IdealMoonlitCoverage.put(donor,12*w+12,1);
  IdealMoonlitCoverage.put(donor,12*w+13,1);IdealMoonlitCoverage.put(base,12*w+13,3);
  for(int y=20;y<25;y++)for(int x=20;x<25;x++)p[y*w+x]=Ultra.rgb(55,70,100);
  IdealMoonlitCoverage.put(donor,22*w+22,1);IdealMoonlitCoverage.put(base,22*w+22,3);
  int[]old=p.clone();byte[]b=base.clone(),d=donor.clone(),out=IdealCoolVioletTextileCoverage.mask(p,base,donor);
  check(Vision.ink(out,0)==0&&Vision.ink(out,2*w+2)==0&&Vision.ink(out,3*w+3)==4,"five-by-five material boundary protection");
  check(Vision.ink(out,12*w+12)==0,"no new deep-shadow whites");
  check(Vision.ink(out,22*w+22)==4,"no new shoulder whites or opposite red specks");
  check(Arrays.equals(p,old)&&Arrays.equals(base,b)&&Arrays.equals(donor,d),"mask preserves inputs");
  check(!IdealBrightCelShadowCoverage.improves(p,base,base),"unchanged does not pass");
  System.out.println("Cool violet textile gate, material interior, pure mask and dark white protection pass.");
 }
}
