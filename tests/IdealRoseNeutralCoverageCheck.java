// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealRoseNeutralCoverageCheck {
 static void check(boolean ok,String why){if(!ok)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],bad=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,q=x*100/w;
    p[i]=q<8?0xff1b1621:q<28?0xffd58946:q<43?0xff9d5260:q<57?0xffcf9f90:q<80?0xffaaa0a8:q<94?0xffe6d7d0:0xff354363;
    IdealMoonlitCoverage.put(base,i,Quality.luma(p[i])<75?0:3);IdealMoonlitCoverage.put(bad,i,1);
   }
   check(IdealRoseNeutralCoverage.accepts(IdealSamples.read(p,w,h)),"warm rose and neutral gate");
   check(!IdealRoseNeutralCoverage.improved(p,base,bad),"reject incompatible whites");
   check(!IdealRoseNeutralCoverage.improved(p,base,base.clone()),"identical fallback");
   byte[]a=IdealRoseNeutralCoverage.render(p,base),b=IdealRoseNeutralCoverage.render(p.clone(),base);check(Arrays.equals(a,b),"deterministic coverage");
   for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);check(k>=0&&k<6,"six-ink packed code");if(Quality.luma(p[i])<=75)check(k==Vision.ink(base,i),"exact parent in deepest shadows");}
   int[]olive=new int[p.length];Arrays.fill(olive,0xff948333);
   byte[]oliveResult=IdealRoseNeutralCoverage.render(olive,base);
   check(Arrays.equals(oliveResult,base),"exact parent grain in olive fabric");
   int[]src=p.clone();byte[]chosen=IdealRoseNeutralCoverage.select(src,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<src.length;i++)check(src[i]==Photo.palette[Vision.ink(chosen,i)],"packed preview parity");
   Arrays.fill(p,0xff131c30);check(!IdealRoseNeutralCoverage.accepts(IdealSamples.read(p,w,h)),"uniform blue night excluded");
   Arrays.fill(p,0xffeed5b2);check(!IdealRoseNeutralCoverage.accepts(IdealSamples.read(p,w,h)),"uniform peach excluded");
  }
  System.out.println("Rose neutral source gate, deterministic coverage, exact shadow floor and material fallback passed.");
 }
}
