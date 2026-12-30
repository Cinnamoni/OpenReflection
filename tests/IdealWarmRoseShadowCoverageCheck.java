// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWarmRoseShadowCoverageCheck {
 static void check(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=x<.35*w?Ultra.rgb(235,70,155):x<.6*w?Ultra.rgb(241,210,90):x<.8*w?Ultra.rgb(65,32,58):Ultra.rgb(245,244,240);
   check(IdealWarmRoseShadowCoverage.accepts(IdealSamples.read(p,w,h)),"rose, gold and shadow");
   byte[]packed=new byte[p.length/2];Arrays.fill(packed,(byte)0x11);
   int[]src=p.clone(),probe=p.clone();byte[]direct=IdealVioletWarmLight.render(p.clone(),packed);
   boolean pass=IdealSnowVioletTone.blueRedBudget(p,packed,direct)&&IdealAuroraCoverage.improved(p,packed,direct);
   byte[]after=IdealWarmRoseShadowCoverage.select(probe,z->packed.clone());
   check(Arrays.equals(after,pass?direct:packed),"strict donor proof");
   if(!pass)check(Arrays.equals(src,probe),"rejected parent unchanged");
   Arrays.fill(p,0xfff0f0f0);check(!IdealWarmRoseShadowCoverage.accepts(IdealSamples.read(p,w,h)),"plain paper excluded");
   Arrays.fill(p,0xff223355);check(!IdealWarmRoseShadowCoverage.accepts(IdealSamples.read(p,w,h)),"dark blue excluded");
   Arrays.fill(p,0xff38bb66);check(!IdealWarmRoseShadowCoverage.accepts(IdealSamples.read(p,w,h)),"green excluded");
  }
  System.out.println("Warm rose shadow gate and exact parent proof verified.");
 }
}
