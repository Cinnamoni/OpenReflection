// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealVioletWarmLightCheck{
 static void check(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,v=y%20,zone=x*100/w;
    p[i]=zone<40?Ultra.rgb(58+v/2,45+v/2,80+v/2):zone<60?Ultra.rgb(110+v,83+v,116+v):zone<77?Ultra.rgb(219+v/2,190+v,184+v):zone<90?Ultra.rgb(190+v,130+v,75+v):Ultra.rgb(85+v,60+v,35+v);
    int l=Quality.luma(p[i]),k=l<65?0:l>190?1:((x+y)%4<2?4:3);IdealMoonlitCoverage.put(base,i,k);
   }
   check(IdealVioletWarmLight.accepts(IdealSamples.read(p,w,h)),"violet warm gate");
   int[]old=p.clone();byte[]before=base.clone(),a=IdealVioletWarmLight.render(p,base);
   check(Arrays.equals(old,p)&&Arrays.equals(before,base),"immutable inputs");
   check(Arrays.equals(a,IdealVioletWarmLight.render(p,base)),"deterministic");
   for(int i=0;i<p.length;i++){int l=Quality.luma(p[i]),k=Vision.ink(a,i),b=Vision.ink(base,i);check(k>=0&&k<6,"valid pigment");if(l<64&&b!=1)check(k!=1,"no deep whites");}
   check(!IdealVioletWarmLight.improved(p,base,before),"identical rejected");
   int[]pixels=p.clone(),calls={0};byte[]z=IdealVioletWarmLight.select(pixels,v->{calls[0]++;for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(base,i)];return base;});
   check(calls[0]==1,"single parent");
   for(int i=0;i<p.length;i++)check(pixels[i]==Photo.palette[Vision.ink(z,i)],"packed preview parity");
   Arrays.fill(p,Ultra.rgb(250,230,175));check(!IdealVioletWarmLight.accepts(IdealSamples.read(p,w,h)),"bright gold negative");
  }
  System.out.println("Violet warm light: source gate, dark-white protection, deterministic six pigments and packed preview parity.");
 }
}
