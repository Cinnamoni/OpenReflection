// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealLanternRadianceCheck{
 static void check(boolean ok,String why){if(!ok)throw new AssertionError(why);}
 public static void main(String[]a){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2],bad=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,q=x*100/w; p[i]=q<10?0xff1b1621:q<33?0xff6b291c:q<48?0xff233d6c:q<70?0xffbf8a42:q<82?0xfff3d4a1:q<92?0xff747179:0xffac5145;
    IdealMoonlitCoverage.put(base,i,Quality.luma(p[i])<65?0:3);
    IdealMoonlitCoverage.put(bad,i,1);
   }
   check(IdealLanternRadiance.accepts(IdealSamples.read(p,w,h)),"mixed warm light and cool shadow gate");
   check(!IdealLanternRadiance.improved(p,base,bad),"reject incompatible white spots");
   check(!IdealLanternRadiance.improved(p,base,base.clone()),"identical fallback");
   int[]s=p.clone();byte[]r=IdealLanternRadiance.raster(s,Skipper.ideal()),t=IdealLanternRadiance.raster(p.clone(),Skipper.ideal());
   check(Arrays.equals(r,t),"deterministic residual");
   for(int i=0;i<p.length;i++){
    int k=Vision.ink(r,i);check(k>=0&&k<6,"six-ink packed code");
    check(s[i]==Photo.palette[k],"packed preview parity");
    if(Quality.luma(p[i])<68)check(k!=1,"no paper white in deep shadow");
   }
   int[]src=p.clone();byte[]chosen=IdealLanternRadiance.select(src,z->{for(int i=0;i<z.length;i++)z[i]=Photo.palette[Vision.ink(base,i)];return base;});
   for(int i=0;i<src.length;i++)check(src[i]==Photo.palette[Vision.ink(chosen,i)],"chosen output parity");
   Arrays.fill(p,0xff131c30);check(!IdealLanternRadiance.accepts(IdealSamples.read(p,w,h)),"uniform blue night excluded");
   Arrays.fill(p,0xffeed5b2);check(!IdealLanternRadiance.accepts(IdealSamples.read(p,w,h)),"pale warm daylight excluded");
  }
  System.out.println("Lantern radiance mixed-light gate, deterministic residual, deep-white and material fallback passed.");
 }
}
