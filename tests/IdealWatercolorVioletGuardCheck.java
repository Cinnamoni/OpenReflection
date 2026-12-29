// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWatercolorVioletGuardCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
 for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[(p.length+1)/2],d=new byte[b.length];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%5;
   p[i]=k<20?Ultra.rgb(43+t,45+t,48+t):k<50?Ultra.rgb(145+t,146+t,149+t):k<70?Ultra.rgb(110+t,101+t,134+t):k<85?Ultra.rgb(35+t,50+t,81+t):Ultra.rgb(190+t,193+t,200+t);
   int old=k<20?0:k<50?1:4;IdealMoonlitCoverage.put(b,i,old);IdealMoonlitCoverage.put(d,i,k>=70&&k<85?3:k>=50&&k<70?5:old);
  }
  check(IdealWatercolorVioletGuard.accepts(IdealSamples.read(p,w,h)),"muted violet gate");
  int[]src=p.clone();byte[]saved=b.clone(),savedD=d.clone(),a=IdealWatercolorVioletGuard.repair(p,b,d,true);
  check(Arrays.equals(src,p)&&Arrays.equals(saved,b)&&Arrays.equals(savedD,d),"immutable inputs");
  for(int i=0;i<p.length;i++){int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,z=c&255,ink=Vision.ink(a,i);check(ink>=0&&ink<6,"packed ink");
   if(l<108&&z-r>16&&z-g>10)check(ink!=3,"no introduced pure blue red");
  }
  check(Arrays.equals(a,IdealWatercolorVioletGuard.repair(p,b,d,true)),"deterministic guard");
  check(!IdealWatercolorVioletGuard.improved(p,b,b.clone()),"identity rejected");
  byte[]white=new byte[b.length];Arrays.fill(white,(byte)0x11);check(!IdealWatercolorVioletGuard.improved(p,b,white),"flat white rejected");
  int[]pixels=p.clone();byte[]a0=IdealWatercolorVioletGuard.select(pixels,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(a0,i)],"packed preview parity");
  Arrays.fill(p,0xffd9c4a2);check(!IdealWatercolorVioletGuard.accepts(IdealSamples.read(p,w,h)),"warm scene excluded");
 }
 System.out.println("Watercolor violet: pure source gate, immutable packed repair, blue-red budget, fallback and preview parity passed.");
 }
}
