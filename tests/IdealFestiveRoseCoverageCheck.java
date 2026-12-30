// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealFestiveRoseCoverageCheck{
 static void check(boolean ok,String label){if(!ok)throw new AssertionError(label);}
 public static void main(String[]args){for(int w:new int[]{120,300}){
  int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2],d=b.clone();
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%3;
   p[i]=k<10?Ultra.rgb(55+t,38+t,60+t):k<35?Ultra.rgb(200+t,65+t,115+t):k<50?Ultra.rgb(126+t,72+t,152+t):k<75?Ultra.rgb(190+t,90+t,140+t):k<87?Ultra.rgb(210+t,178+t,158+t):Ultra.rgb(230+t,198+t,220+t);
   IdealMoonlitCoverage.put(b,i,t);IdealMoonlitCoverage.put(d,i,(t+3)%6);
  }
  check(IdealFestiveRoseCoverage.accepts(IdealSamples.read(p,w,h)),"mixed rose gate");
  int[]src=p.clone();byte[]old=b.clone(),donor=d.clone();byte[]a=IdealFestiveRoseCoverage.preserve(p,b,d,true);
  check(Arrays.equals(src,p)&&Arrays.equals(old,b)&&Arrays.equals(donor,d),"immutable inputs");
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255;
   if(x<2||x>=w-2||y<2||y>=h-2)check(Vision.ink(a,i)==Vision.ink(b,i),"border preserved");
   
  }
  byte[] whites=new byte[b.length];for(int i=0;i<p.length;i++)IdealMoonlitCoverage.put(whites,i,1);byte[] limited=IdealFestiveRoseCoverage.localWhite(p,b,whites);for(int i=0;i<p.length;i++){int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255;if(l<110&&((k-r>3&&k-g>4)||(k-g>10&&r-g>4))&&i%w>4&&i%w<w-5&&i/w>4&&i/w<h-5&&Vision.ink(b,i)!=1)check(Vision.ink(limited,i)!=1,"no dense new cool-white cluster");}
  check(Arrays.equals(IdealFestiveRoseCoverage.render(p,b),IdealFestiveRoseCoverage.render(p,b)),"deterministic");
  check(!IdealFestiveRoseCoverage.improved(p,b,b.clone()),"identity rejected");
  Arrays.fill(p,0xffc0c0c0);check(!IdealFestiveRoseCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
  Arrays.fill(p,0xff204070);check(!IdealFestiveRoseCoverage.accepts(IdealSamples.read(p,w,h)),"dark blue excluded");
 }System.out.println("Festive rose gate, edge/white protection, deterministic and immutable inputs verified.");}
}
