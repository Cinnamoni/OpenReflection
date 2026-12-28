// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolVioletLightCheck {
 static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,xp=x*100/w;
    if(xp<40)p[i]=Ultra.rgb(38+xp/2,28+xp/2,95+xp/2);
    else if(xp<80)p[i]=Ultra.rgb(90+xp/4,78+xp/4,161+xp/4);
    else p[i]=Ultra.rgb(213,216,232);
    int l=Quality.luma(p[i]),ink=l<65?(i%29==0?1:0):l>185?1:4;IdealMoonlitCoverage.put(base,i,ink);
   }
   IdealSamples s=IdealSamples.read(p,w,h);
   check(IdealCoolVioletLight.accepts(s),"cool violet gate");
   check(!IdealVioletShadowField.accepts(s),"no overlap with original rose-rich gate");
   int[]a=p.clone(),b=p.clone();int[]count={0};byte[]x=IdealCoolVioletLight.select(a,v->{count[0]++;for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   byte[]y=IdealVioletShadowField.select(b,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   check(count[0]==1&&Arrays.equals(x,y)&&Arrays.equals(a,b),"exact shared proven field and single parent");
   for(int i=0;i<x.length*2;i++){check(Vision.ink(x,i)>=0&&Vision.ink(x,i)<6,"valid inks");if(Quality.luma(p[i])>=95)check(Vision.ink(x,i)==Vision.ink(base,i),"unchanged bright material");}
   Arrays.fill(p,0xffd8bf84);check(!IdealCoolVioletLight.accepts(IdealSamples.read(p,w,h)),"warm colors excluded");
   Arrays.fill(p,0xff457b9c);check(!IdealCoolVioletLight.accepts(IdealSamples.read(p,w,h)),"nonviolet cyan excluded");
  }
  System.out.println("Cool violet light gate, no double dispatch, exact proven field and preview parity passed.");
 }
}
