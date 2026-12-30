// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSilkLanternCoverageCheck {
 static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2],warm=b.clone(),cool=b.clone();
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x;
    p[i]=x<w/2?Ultra.rgb(224,123,55):x<3*w/4?Ultra.rgb(30,40,96):Ultra.rgb(55,5,5);
    IdealMoonlitCoverage.put(b,i,0);IdealMoonlitCoverage.put(warm,i,2);IdealMoonlitCoverage.put(cool,i,4);
   }
   check(IdealSilkLanternCoverage.accepts(IdealSamples.read(p,w,h)),"warm materials in cool dark surroundings");
   int[]src=p.clone();byte[]old=b.clone(),a0=warm.clone(),a1=cool.clone(),a=IdealSilkLanternCoverage.compose(p,b,warm,cool);
   check(Arrays.equals(src,p)&&Arrays.equals(old,b)&&Arrays.equals(a0,warm)&&Arrays.equals(a1,cool),"immutable inputs");
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x;check(Vision.ink(a,i)==(x<w/2?2:x<3*w/4?4:0),"source-local pigments; black retained");
   }
   check(Arrays.equals(a,IdealSilkLanternCoverage.compose(p,b,warm,cool)),"deterministic blend");
   check(!IdealSilkLanternCoverage.improved(p,b,b.clone()),"identity rejected");
   check(IdealSilkLanternCoverage.dominates(new double[]{70.2,.72},new double[]{70,.71}),"both proof metrics improve");
   check(!IdealSilkLanternCoverage.dominates(new double[]{70.2,.70},new double[]{70,.71}),"reject worse smoothness");
   Arrays.fill(p,0xffc0c0c0);check(!IdealSilkLanternCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
   Arrays.fill(p,0xff204070);check(!IdealSilkLanternCoverage.accepts(IdealSamples.read(p,w,h)),"cool dark excluded");
  }
  System.out.println("Silk lantern gate, pigment composition, immutable exact-parent fallback and Pareto proof verified.");
 }
}
