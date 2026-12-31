// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class IdealPaleCyanConservationCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<48?Ultra.rgb(120,220,230):x<84?Ultra.rgb(216,219,217):x<108?Ultra.rgb(95,148,99):Ultra.rgb(196,148,128);}
  IdealSamples s=IdealSamples.read(p,w,h);
  check(IdealPaleCyanConservation.accepts(s),"bright cyan with neutral paper and foliage");
  check(!IdealBlueNightConservation.accepts(s),"disjoint night gate");
  Arrays.fill(p,Ultra.rgb(30,65,75));check(!IdealPaleCyanConservation.accepts(IdealSamples.read(p,w,h)),"deep cyan excluded");
  Arrays.fill(p,Ultra.rgb(220,220,220));check(!IdealPaleCyanConservation.accepts(IdealSamples.read(p,w,h)),"plain paper excluded");
  Arrays.fill(p,Ultra.rgb(205,145,115));check(!IdealPaleCyanConservation.accepts(IdealSamples.read(p,w,h)),"warm portrait excluded");
  check(!IdealPaleCyanConservation.accepts(null),"null gate");

  Arrays.fill(p,Ultra.rgb(100,185,199));
  byte[]b=new byte[n/2],d=new byte[n/2];
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(b,i,4);IdealMoonlitCoverage.put(d,i,5);}
  // Exactly three quarters of the first 4x4 patch is pale: protect the
  // whole patch, including the original fine line and contrasting pixel.
  for(int y=0;y<3;y++)for(int x=0;x<4;x++)p[y*w+x]=Ultra.rgb(215,211,210);
  p[3*w+3]=Ultra.rgb(62,78,85);IdealMoonlitCoverage.put(b,3*w+3,0);
  p[30]=Ultra.rgb(220,166,145);IdealMoonlitCoverage.put(b,30,3);
  p[31]=Ultra.rgb(55,74,83);IdealMoonlitCoverage.put(d,31,3);
  p[32]=Ultra.rgb(55,74,83);IdealMoonlitCoverage.put(d,32,3);IdealMoonlitCoverage.put(b,32,3);
  byte[]a=IdealPaleCyanConservation.conserve(p,b,d);
  check(Vision.ink(a,0)==4&&Vision.ink(a,3*w+3)==0,"complete pale tile retains detail");
  check(Vision.ink(a,4*w+4)==5,"adjacent non-pale cyan remains eligible");
  check(Vision.ink(a,30)==3,"real warm colour preserved");
  check(Vision.ink(a,31)==4,"no new red in cool shadow");
  check(Vision.ink(a,32)==3,"prior red not indiscriminately removed");

  Arrays.fill(p,Ultra.rgb(45,70,80));
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(d,i,2);IdealMoonlitCoverage.put(b,i,4);}
  check(IdealPaleCyanConservation.spotsSafe(p,b,b),"unchanged budget");
  check(!IdealPaleCyanConservation.spotsSafe(p,b,d),"new opposing yellow rejected");
  Arrays.fill(p,Ultra.rgb(180,135,110));
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(d,i,4);IdealMoonlitCoverage.put(b,i,3);}
  check(!IdealPaleCyanConservation.spotsSafe(p,b,d),"warm skin blue speck budget");
  PackedPixelsCheck(p,b);
  System.out.println("Pale cyan gate, whole pale tile, warm colours, opposing red and spot budgets verified.");
 }
 private static void PackedPixelsCheck(int[]p,byte[]b){
  int[]before=p.clone();byte[]old=b.clone();IdealPaleCyanConservation.choose(p,b);
  check(Arrays.equals(p,before)&&Arrays.equals(b,old),"candidate cannot mutate parent or source");
 }
}
