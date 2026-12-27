// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealPastelRegionCoverageCheck{
 static void check(boolean c,String m){if(!c)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int w:new int[]{120,300,1200}){int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],alt=new byte[p.length/2];int step=Math.max(4,Math.round(w*24/1200f));
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,q=x*100/w;
    p[i]=q<22?0xfff5d29a:q<44?0xffa4ece6:q<70?0xffefb0a9:q<85?0xfff5f1df:0xffd9e0e8;IdealMoonlitCoverage.put(base,i,1);IdealMoonlitCoverage.put(alt,i,q<22?5:q<44?2:q<70?5:0);}
   check(IdealPastelRegionCoverage.accepts(IdealSamples.read(p,w,h)),"mixed high-key gate");
   byte[]a=IdealPastelRegionCoverage.region(p,base,alt,step),b=IdealPastelRegionCoverage.region(p,base,alt,step);check(Arrays.equals(a,b),"deterministic packed render");
   for(int i=0;i<p.length;i++){int k=Vision.ink(a,i),f=IdealPastelHueProof.family(p[i]),c=p[i];check(k>=0&&k<6,"six native inks");if(k==5)check(!((f==4&&(c&255)>=(c>>8&255))||f==8),"no newly green warm ink");if(k==0)check(Quality.luma(c)<=180,"no black speck in paper");if(k==2)check(f!=3&&f!=5&&f!=6,"no newly yellow cool ink");}
   int[]ng=p.clone();Arrays.fill(ng,0xff24395b);check(!IdealPastelRegionCoverage.accepts(IdealSamples.read(ng,w,h)),"dark sky excluded");
  }System.out.println("Pastel area gate, palette parity, determinism and opposing pigment guards passed.");
 }
}
