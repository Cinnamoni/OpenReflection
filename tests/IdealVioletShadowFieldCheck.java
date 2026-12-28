// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealVioletShadowFieldCheck{
 static void check(boolean x,String m){if(!x)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],flat=new byte[p.length/2],bad=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,ix=x*100/w;
    if(ix<40){int t=ix,y2=y%8;int l=25+t+y2/2;p[i]=Ultra.rgb(l+9,l-4,l+37);}
    else if(ix<80){int l=135+(ix-40)/2;p[i]=Ultra.rgb(l+19,l,l+8);}
    else p[i]=Ultra.rgb(205+(ix-80)/2,201+(ix-80)/2,209+(ix-80)/2);
    int l=Quality.luma(p[i]);float q=(IdealMintGrain.blueNoiseThreshold(x,y)+1)*.5f;
    int ink=l<88?(q<Math.max(0,(l-48)/40f)?4:0):(q<(l-88)/136f?1:3);
    if(l<64&&((x+3*y)%31==0))ink=1;
    IdealMoonlitCoverage.put(base,i,ink);IdealMoonlitCoverage.put(flat,i,4);IdealMoonlitCoverage.put(bad,i,1);
   }
   check(IdealVioletShadowField.accepts(IdealSamples.read(p,w,h)),"source violet/rose gate");
   int[]src=p.clone();byte[]before=base.clone(),a=IdealVioletShadowField.render(p,base);
   check(Arrays.equals(src,p)&&Arrays.equals(before,base),"immutable inputs");
   check(Arrays.equals(a,IdealVioletShadowField.render(p,base)),"deterministic packed pixels");
   for(int i=0;i<p.length;i++){
    int k=Vision.ink(a,i);check(k>=0&&k<6,"six legal inks");int l=Quality.luma(p[i]);
    if(l<64)check(k!=1,"deep white prohibited");if(l>=95)check(k==Vision.ink(base,i),"bright/source upper material exact");
   }
   check(IdealVioletShadowField.structurePreserved(p,base,base),"identity structure");
   check(!IdealVioletShadowField.structurePreserved(p,base,flat),"flat pigment plateau rejected");
   check(!IdealVioletShadowField.improved(p,base,bad),"shadow whites rejected");
   check(!IdealVioletShadowField.improved(p,base,base.clone()),"identical replacement not accepted");
   int[]pixels=p.clone();byte[]selected=IdealVioletShadowField.select(pixels,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<pixels.length;i++)check(pixels[i]==Photo.palette[Vision.ink(selected,i)],"preview/packed parity");
   Arrays.fill(p,0xffd8bf84);check(!IdealVioletShadowField.accepts(IdealSamples.read(p,w,h)),"warm scene excluded");
   Arrays.fill(p,0xff4c9cac);check(!IdealVioletShadowField.accepts(IdealSamples.read(p,w,h)),"pure cyan scene excluded");
  }
  System.out.println("Violet shadow field: source gate, deterministic six-ink coverage, deep white removal, tonal plateau and preview parity passed.");
 }
}
