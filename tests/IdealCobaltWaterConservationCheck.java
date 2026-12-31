// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class IdealCobaltWaterConservationCheck {
 static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<42?Ultra.rgb(30,55,92):x<102?Ultra.rgb(84,130,175):Ultra.rgb(180,214,240);}
  IdealSamples s=IdealSamples.read(p,w,h);
  check(IdealCobaltWaterConservation.accepts(s),"coherent blue daylit shadow mixture");
  check(!IdealBlueNightConservation.accepts(s)&&!IdealPaleCyanConservation.accepts(s),"disjoint outer gates");
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<65?Ultra.rgb(30,55,92):x<102?Ultra.rgb(84,130,175):Ultra.rgb(180,214,240);}
  check(!IdealCobaltWaterConservation.accepts(IdealSamples.read(p,w,h)),"predominant darkness excluded");
  Arrays.fill(p,Ultra.rgb(220,210,190));check(!IdealCobaltWaterConservation.accepts(IdealSamples.read(p,w,h)),"warm material excluded");
  check(!IdealCobaltWaterConservation.accepts(null),"null excluded");
  Arrays.fill(p,Ultra.rgb(75,100,150));byte[]b=new byte[n/2],d=new byte[n/2];
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(b,i,0);IdealMoonlitCoverage.put(d,i,4);}
  p[10*w+10]=Ultra.rgb(200,215,225);p[20*w+20]=Ultra.rgb(95,115,90);
  int yellow=30*w+30,red=31*w+31,green=40*w+40,white=50*w+50;
  IdealMoonlitCoverage.put(d,yellow,2);IdealMoonlitCoverage.put(d,red,3);IdealMoonlitCoverage.put(d,green,5);IdealMoonlitCoverage.put(d,white,1);p[white]=Ultra.rgb(25,45,70);
  byte[]a=IdealCobaltWaterConservation.conserve(p,b,d);
  check(Vision.ink(a,10*w+10)==0&&Vision.ink(a,10*w+11)==0,"genuine highlight and neighbouring line preserved");
  check(Vision.ink(a,20*w+20)==0&&Vision.ink(a,21*w+20)==0,"non-blue material and neighbouring edge preserved");
  check(Vision.ink(a,yellow)==0&&Vision.ink(a,red)==0&&Vision.ink(a,green)==0&&Vision.ink(a,white)==0,"new opposing cool specks blocked");
  check(Vision.ink(a,70*w+70)==4,"coherent blue donor retained");
  int[]p0=p.clone();byte[]b0=b.clone(),d0=d.clone();IdealCobaltWaterConservation.conserve(p,b,d);
  check(Arrays.equals(p,p0)&&Arrays.equals(b,b0)&&Arrays.equals(d,d0),"source and parent buffers immutable");
  System.out.println("Cobalt water gate, source continuity and opposing speck conservation verified.");
 }
}
