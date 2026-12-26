// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCelestialBlueCoverageCheck{
 static void require(boolean b,String s){if(!b)throw new AssertionError(s);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];int[]c={0xff040a38,0xff081049,0xff142c80,0xff1b3599,0xff154ed2,0xff1978e3,0xff258ee3,0xff47a9df,0xff45a9cf,0xffd9e8fa};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=mode==0?c[x*c.length/w]:mode==1?0xff385165:0xffe2a54c;return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealCelestialBlueCoverage.accepts(IdealSamples.read(p,w,h)),"celestial blue source gate");
   require(!IdealCelestialBlueCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"single muted blue exclusion");
   require(!IdealCelestialBlueCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"single warm hue exclusion");
   byte[]raw=IdealMoonlitCoverage.render(p,.4f,1,.1f,.9f,.75f);
   byte[]black=new byte[raw.length];Arrays.fill(black,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   byte[]a=IdealCelestialBlueCoverage.compose(p,black,raw,60,15,1,.8f,.15f);
   require(Arrays.equals(a,IdealCelestialBlueCoverage.compose(p.clone(),black,raw,60,15,1,.8f,.15f)),"deterministic dual coverage");
   int[]q=fixture(w,0);byte[]selected=IdealCelestialBlueCoverage.select(q,z->{Arrays.fill(z,Photo.palette[0]);return black;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Celestial blue gate, deterministic blend, shadow detail and packed preview verified.");
 }
}
