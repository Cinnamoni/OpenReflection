// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCanopyCoverageCheck {
 static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[(p.length+1)/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,band=x*100/w,t=(x+y)%20;
    p[i]=band<45?Ultra.rgb(66+t,108+t,54+t):band<72?Ultra.rgb(98+t,115+t,45+t):band<82?Ultra.rgb(205+t,190+t,130+t):band<91?Ultra.rgb(75+t,123+t,128+t):Ultra.rgb(184+t,184+t,184+t);
    IdealMoonlitCoverage.put(base,i,(x+y)%2==0?0:5);
   }
   check(IdealCanopyCoverage.accepts(IdealSamples.read(p,w,h)),"mixed warm canopy source gate");
   int[]src=p.clone();byte[]before=base.clone(),a=IdealCanopyCoverage.candidate(p,base);
   check(Arrays.equals(src,p)&&Arrays.equals(before,base),"input immutability");
   check(Arrays.equals(a,IdealCanopyCoverage.candidate(p,base)),"deterministic packed coverage");
   for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);check(k>=0&&k<6,"valid pigment");if(Quality.luma(p[i])<64)check(k!=1,"no white deep shadow");}
   check(!IdealCanopyCoverage.improved(p,base,base.clone()),"identity never accepted");
   byte[]allWhite=new byte[base.length];Arrays.fill(allWhite,(byte)0x11);
   check(!IdealCanopyCoverage.improved(p,base,allWhite),"white plateau rejected");
   int[]pixels=p.clone();byte[]selected=IdealCanopyCoverage.select(pixels,q->{for(int i=0;i<q.length;i++)q[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(selected,i)],"packed/preview parity");
   Arrays.fill(p,0xff788ca2);check(!IdealCanopyCoverage.accepts(IdealSamples.read(p,w,h)),"blue gray excluded");
   Arrays.fill(p,0xffe2b981);check(!IdealCanopyCoverage.accepts(IdealSamples.read(p,w,h)),"warm skin excluded");
   Arrays.fill(p,0xff1c3624);check(!IdealCanopyCoverage.accepts(IdealSamples.read(p,w,h)),"dark flat green excluded");
  }
  System.out.println("Canopy coverage: deterministic six pigment, gate, material fallback and preview parity passed.");
 }
}
