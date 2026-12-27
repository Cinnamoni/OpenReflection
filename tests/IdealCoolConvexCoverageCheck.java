// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolConvexCoverageCheck {
 static void check(boolean ok,String why){if(!ok)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],bad=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,q=x*100/w;
    p[i]=q<20?0xff283843:q<40?0xff677e82:q<60?0xff8f9699:q<85?0xff718294:0xffd4e4e8;
    IdealMoonlitCoverage.put(base,i,Quality.luma(p[i])<65?0:4);
    IdealMoonlitCoverage.put(bad,i,1);
   }
   check(IdealCoolConvexCoverage.accepts(IdealSamples.read(p,w,h)),"muted cool material gate");
   check(!IdealCoolConvexCoverage.improved(p,base,bad),"deep white artifact rejected");
   check(!IdealCoolConvexCoverage.improved(p,base,base.clone()),"identical parent rejected");
   byte[]a=IdealCoolConvexCoverage.raster(p,base),b=IdealCoolConvexCoverage.raster(p,base);
   check(Arrays.equals(a,b),"deterministic six-pigment coverage");
   for(int i=0;i<p.length;i++){
    int k=Vision.ink(a,i);check(k>=0&&k<6,"native ink code");
    if(Quality.luma(p[i])<=65)check(k==Vision.ink(base,i),"deep source anchors retained");
   }
   int[]src=p.clone();byte[]chosen=IdealCoolConvexCoverage.select(src,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<src.length;i++)check(src[i]==Photo.palette[Vision.ink(chosen,i)],"packed and preview parity");
   Arrays.fill(p,0xff151625);check(!IdealCoolConvexCoverage.accepts(IdealSamples.read(p,w,h)),"uniform dark excluded");
   Arrays.fill(p,0xfff7d1ae);check(!IdealCoolConvexCoverage.accepts(IdealSamples.read(p,w,h)),"warm composition excluded");
  }
  System.out.println("Cool convex material gate, affine coverage determinism, dark anchors and proof fallback passed.");
 }
}
