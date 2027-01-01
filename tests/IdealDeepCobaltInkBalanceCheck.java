// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealDeepCobaltInkBalanceCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<12?Ultra.rgb(0,0,0):x<108?Ultra.rgb(5,8,72):Ultra.rgb(2,3,25);}
  check(IdealDeepCobaltInkBalance.accepts(IdealSamples.read(p,w,h)),"near-black cobalt source");
  int[]immutable=p.clone();byte[]base=new byte[n/2];for(int i=0;i<n;i++)IdealMoonlitCoverage.put(base,i,3);
  byte[]original=base.clone(),candidate=IdealDeepCobaltInkBalance.render(p,base);
  check(Arrays.equals(p,immutable)&&Arrays.equals(base,original),"source and parent unchanged");
  int red=0,blue=0,black=0;
  for(int i=0;i<n;i++){int k=Vision.ink(candidate,i);if(k==3)red++;if(k==4)blue++;if(k==0)black++;}
  check(red<n/3&&blue+black>n/2,"opposing red pigment removed in cool source");
  for(int y=0;y<h;y++)for(int x=0;x<12;x++)check(Vision.ink(candidate,y*w+x)==3,"neutral source not edited by color gate");
  Arrays.fill(p,Ultra.rgb(215,203,190));check(!IdealDeepCobaltInkBalance.accepts(IdealSamples.read(p,w,h)),"warm daylight excluded");
  Arrays.fill(p,Ultra.rgb(5,6,7));check(!IdealDeepCobaltInkBalance.accepts(IdealSamples.read(p,w,h)),"neutral dark source excluded");
  check(!IdealDeepCobaltInkBalance.accepts(null),"null excluded");
  check(IdealDeepCobaltInkBalance.choose(p,base)==base,"unchanged parent retained");
  System.out.println("Deep cobalt source gate, physical ink exchange and unchanged parent passed.");
 }
}
