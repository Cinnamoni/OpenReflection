// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

final class IdealCoolRainCoverageCheck {
 static void check(boolean value,String why){if(!value)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];
   byte[]parent=new byte[p.length/2],bad=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,delta=y*45/h;
    p[i]=x<w/5?0xff727c8a:Ultra.rgb(55+delta,79+delta,110+delta);
    IdealMoonlitCoverage.put(parent,i,(x+y)%3==0?0:4);
    IdealMoonlitCoverage.put(bad,i,2);
   }
   check(IdealCoolRainCoverage.accepts(IdealSamples.read(p,w,h)),"cool muted gate");
   check(!IdealCoolRainCoverage.improved(p,parent,bad),"opposing yellow rejected");
   check(!IdealCoolRainCoverage.improved(p,parent,parent.clone()),"unchanged candidate rejected");
   int[]a=p.clone(),b=p.clone();byte[]ar=IdealCoolRainCoverage.select(a,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(parent,i)];return parent;}),br=IdealCoolRainCoverage.select(b,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(parent,i)];return parent;});
   check(Arrays.equals(ar,br)&&Arrays.equals(a,b),"deterministic");
   for(int i=0;i<p.length;i++){int k=Vision.ink(ar,i);check(k>=0&&k<6&&a[i]==Photo.palette[k],"native palette and buffer parity");}
   Arrays.fill(p,0xffffd3a0);check(!IdealCoolRainCoverage.accepts(IdealSamples.read(p,w,h)),"warm portrait excluded");
   Arrays.fill(p,0xff141d27);check(!IdealCoolRainCoverage.accepts(IdealSamples.read(p,w,h)),"deep shadow excluded");
  }System.out.println("Cool rain source gate, native six-ink determinism, opposing pigment and exact fallback checks passed.");
 }
}
