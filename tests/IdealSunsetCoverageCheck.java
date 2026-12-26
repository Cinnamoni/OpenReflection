// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSunsetCoverageCheck {
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xffffed82,0xfff9b332,0xffd96923,0xffcc5533,0xffba582c,0xffed9034,0xff835058,0xff524054,0xff372f3e,0xff403437};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[x*colors.length/w];if(mode==1)c=0xffdddddd;if(mode==2)c=Ultra.rgb((c>>16&255)/4,(c>>8&255)/4,(c&255)/4);p[y*w+x]=c;}
  return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealSunsetCoverage.accepts(IdealSamples.read(p,w,h)),"sunset gate");
   require(!IdealSunsetCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"neutral exclusion");
   require(!IdealSunsetCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"dark exclusion");
   byte[]base=new byte[p.length/2];Arrays.fill(base,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   byte[]mixed=IdealSunsetCoverage.mix(p,base);
   require(Arrays.equals(mixed,IdealSunsetCoverage.mix(p.clone(),base)),"deterministic");
   for(boolean local:new boolean[]{false,true}){
    byte[]raw=IdealSunsetCoverage.protectRays(p,base,mixed,local);
    require(Arrays.equals(raw,IdealSunsetCoverage.protectRays(p.clone(),base,mixed,local)),"ray protection deterministic");
    for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)require(Vision.ink(raw,i)!=1,"deep-shadow white");
   }
   int[]parentPixels=p.clone();byte[]chosen=IdealSunsetCoverage.select(parentPixels,a->{Arrays.fill(a,Photo.palette[0]);return base;});
   for(int i=0;i<p.length;i++)require(parentPixels[i]==Photo.palette[Vision.ink(chosen,i)],"selected packed preview");
   require(Arrays.equals(base,chosen),"zero artifact parent unchanged");
  }
  System.out.println("Sunset material gate, ray protection, dark white suppression, deterministic output and proof fallback passed.");
 }
}
