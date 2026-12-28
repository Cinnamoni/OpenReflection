// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBlueShadowGradientCheck{
 static void check(boolean condition,String reason){if(!condition)throw new AssertionError(reason);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],flat=new byte[p.length/2],bad=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,ix=x*100/w,l=ix<75?25+ix/2:65+(ix-75)*3;
    l+=((x+y)%5)-2;p[i]=Ultra.rgb(Math.max(0,l-18),l,Math.min(255,l+34));int lum=Quality.luma(p[i]);
    float q=(IdealMintGrain.blueNoiseThreshold(x,y)+1)*.5f;
    int ink=lum<88?(q<Math.max(0,(lum-48)/40f)?4:0):(q<(lum-88)/136f?1:4);
    IdealMoonlitCoverage.put(base,i,ink);IdealMoonlitCoverage.put(flat,i,4);IdealMoonlitCoverage.put(bad,i,1);
   }
   check(IdealBlueShadowGradient.accepts(IdealSamples.read(p,w,h)),"dark cool cyan/blue source gate");
   int[]src=p.clone();byte[]before=base.clone(),a=IdealBlueShadowGradient.render(p,base);
   check(Arrays.equals(src,p)&&Arrays.equals(before,base),"immutable inputs");
   check(Arrays.equals(a,IdealBlueShadowGradient.render(p,base)),"deterministic six-ink coverage");
   for(int i=0;i<p.length;i++){
    int k=Vision.ink(a,i);check(k>=0&&k<6,"valid packed ink");
    int l=Quality.luma(p[i]);if(l<64)check(k!=1,"deep shadow white prohibited");
    if(l>=95)check(k==Vision.ink(base,i),"upper material preserved");
   }
   check(IdealBlueShadowGradient.structurePreserved(p,base,base),"identity gradient proof");
   check(!IdealBlueShadowGradient.structurePreserved(p,base,flat),"solid-blue plateau rejected");
   check(!IdealBlueShadowGradient.improved(p,base,bad),"white-spotted shadow rejected");
   check(!IdealBlueShadowGradient.improved(p,base,base.clone()),"identity not replacement");
   int[]pixels=p.clone();byte[]selected=IdealBlueShadowGradient.select(pixels,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<pixels.length;i++)check(pixels[i]==Photo.palette[Vision.ink(selected,i)],"preview and packed parity");
   Arrays.fill(p,0xffa36324);check(!IdealBlueShadowGradient.accepts(IdealSamples.read(p,w,h)),"warm scene excluded");
   Arrays.fill(p,0xffc8e5ef);check(!IdealBlueShadowGradient.accepts(IdealSamples.read(p,w,h)),"bright scene excluded");
  }
  System.out.println("Blue shadow gradient: source gate, deterministic six-ink coverage, no deep whites, plateau rejection and preview parity passed.");
 }
}
