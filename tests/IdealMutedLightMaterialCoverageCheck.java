// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMutedLightMaterialCoverageCheck {
 static void check(boolean b,String s){if(!b)throw new AssertionError(s);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=x<18?Ultra.rgb(40,40,45):x<48?Ultra.rgb(220,205,198):x<78?Ultra.rgb(165,145,125):Ultra.rgb(107,115,126);
  check(IdealMutedLightMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"light mixed skin, gold, neutral and shadow");
  check(!IdealMutedLightMaterialCoverage.accepts(null),"null gate");
  byte[]base=new byte[n/2];for(int i=0;i<n;i++)IdealMoonlitCoverage.put(base,i,i%4);
  int[]source=p.clone(),probe=p.clone();
  byte[]direct=IdealMutedWarmTileCoverage.choose(source,base);
  byte[]actual=IdealMutedLightMaterialCoverage.select(probe,z->base.clone());
  check(Arrays.equals(direct,actual),"existing strict tile selection retained exactly");
  if(Arrays.equals(base,actual))check(Arrays.equals(probe,source),"rejection preserves parent pixels");
  else check(IdealSnowVioletTone.blueRedBudget(source,base,actual)&&IdealAuroraCoverage.improved(source,base,actual),"full unchanged proof");
  Arrays.fill(p,Ultra.rgb(235,235,235));check(!IdealMutedLightMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"exclude blank paper");
  Arrays.fill(p,Ultra.rgb(35,45,65));check(!IdealMutedLightMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"exclude deep blue shadow");
  Arrays.fill(p,Ultra.rgb(40,180,90));check(!IdealMutedLightMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"exclude strongly green");
  System.out.println("Muted light material gate, exact delegation and unchanged proof passed.");
 }
}
