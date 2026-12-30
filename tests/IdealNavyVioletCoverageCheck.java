// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealNavyVioletCoverageCheck{
 static void check(boolean ok,String label){if(!ok)throw new AssertionError(label);}
 public static void main(String[]args){for(int w:new int[]{120,300}){
  int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2],d=b.clone();
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(y+x)%3;
   p[i]=k<10?Ultra.rgb(22+t,24+t,42+t):k<30?Ultra.rgb(40+t,45+t,75+t):k<40?Ultra.rgb(60+t,40+t,80+t):k<60?Ultra.rgb(90+t,110+t,150+t):k<80?Ultra.rgb(140+t,140+t,140+t):Ultra.rgb(200+t,175+t,165+t);
   IdealMoonlitCoverage.put(b,i,t);IdealMoonlitCoverage.put(d,i,(t+3)%6);
  }
  check(IdealNavyVioletCoverage.accepts(IdealSamples.read(p,w,h)),"mixed navy and violet gate");
  int[]src=p.clone();byte[]old=b.clone(),donor=d.clone();byte[]a=IdealNavyVioletCoverage.preserve(p,b,d,true,true);
  check(Arrays.equals(src,p)&&Arrays.equals(old,b)&&Arrays.equals(donor,d),"immutable inputs");
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255;
   if(l<10||l>100||!((k>=r+5&&k>=g+4)||(k>=g+10&&r>=g+3))||x<2||x>=w-2||y<2||y>=h-2)
    check(Vision.ink(a,i)==Vision.ink(b,i),"protected source material and border");
  }
  check(Arrays.equals(IdealNavyVioletCoverage.render(p,b),IdealNavyVioletCoverage.render(p,b)),"deterministic donor");
  check(!IdealNavyVioletCoverage.improved(p,b,b.clone()),"identity rejected");
  Arrays.fill(p,0xff606060);check(!IdealNavyVioletCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
  Arrays.fill(p,0xffe0ba60);check(!IdealNavyVioletCoverage.accepts(IdealSamples.read(p,w,h)),"warm excluded");
 }System.out.println("Navy-violet source gate, preserved material, deterministic output and immutable inputs verified.");}
}
