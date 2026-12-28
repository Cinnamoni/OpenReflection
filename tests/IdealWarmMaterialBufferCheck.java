// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWarmMaterialBufferCheck {
 static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],flat=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,q=x*100/w,v=y%12;
    if(q<22)p[i]=Ultra.rgb(112+v,72+v,42+v);
    else if(q<55)p[i]=Ultra.rgb(186+v,144+v,115+v);
    else if(q<75)p[i]=Ultra.rgb(140+v,126+v,112+v);
    else if(q<90)p[i]=Ultra.rgb(220+v,209+v,190+v);
    else if(q<95)p[i]=Ultra.rgb(58+v,63+v,70+v);
    else p[i]=Ultra.rgb(250,249,247);
    int l=Quality.luma(p[i]),k=l>235?1:l<78?0:q<55?3:q<75?0:1;
    IdealMoonlitCoverage.put(base,i,k);IdealMoonlitCoverage.put(flat,i,3);
   }
   check(IdealWarmMaterialBuffer.accepts(IdealSamples.read(p,w,h)),"warm material gate");
   int[]src=p.clone();byte[]before=base.clone(),a=IdealWarmMaterialBuffer.render(p,base);
   check(Arrays.equals(src,p)&&Arrays.equals(before,base),"immutable source/parent");
   check(Arrays.equals(a,IdealWarmMaterialBuffer.render(p,base)),"deterministic packed output");
   for(int i=0;i<p.length;i++){int k=Vision.ink(a,i),old=Vision.ink(base,i),c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
    check(k>=0&&k<6,"legal ink");
    if(l>238&&old==1)check(k==1,"genuine glint retained");
    if(l<108&&b>=r-3&&g>=r-5&&old!=3)check(k!=3,"new cool red guarded");
   }
   check(!IdealWarmMaterialBuffer.improved(p,base,base.clone()),"identical output rejected");
   check(!IdealWarmMaterialBuffer.safe(p,base,flat),"flat material rejected");
   int[]pixels=p.clone();int[]n={0};byte[]z=IdealWarmMaterialBuffer.select(pixels,v->{n[0]++;for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   check(n[0]==1,"one parent render");for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(z,i)],"packed preview parity");
   Arrays.fill(p,0xff457b9c);check(!IdealWarmMaterialBuffer.accepts(IdealSamples.read(p,w,h)),"cool-only gate excluded");
  }
  System.out.println("Warm material buffer: source gate, deterministic coverage, exact glints, cool red guard, structure and preview parity passed.");
 }
}
