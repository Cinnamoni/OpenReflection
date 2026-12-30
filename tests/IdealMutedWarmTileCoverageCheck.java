// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealMutedWarmTileCoverageCheck{
 static void check(boolean ok,String why){if(!ok)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3,n=w*h;int[]p=new int[n];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    p[y*w+x]=x<w*.20?Ultra.rgb(70,45,35):x<w*.30?Ultra.rgb(28,28,28):x<w*.70?Ultra.rgb(180,165,145):Ultra.rgb(225,218,210);
   }
   check(IdealMutedWarmTileCoverage.accepts(IdealSamples.read(p,w,h)),"muted warm mixed material gate");
   byte[]base=new byte[n/2],donor=new byte[n/2];Arrays.fill(donor,(byte)0x11);
   int[]shadow=new int[n];for(int y=0;y<h;y++)for(int x=0;x<w;x++)shadow[y*w+x]=x<w/2?Studio.PAPER[0]:Studio.PAPER[1];
   byte[]a=IdealMutedWarmTileCoverage.render(shadow,base,donor,1,75,0,5);
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int ink=Vision.ink(a,y*w+x);
    if(x<w/2-4)check(ink==0,"dark neighbourhood kept exactly");
    if(x>w/2+4)check(ink==1,"bright local mean improved");
   }
   check(Arrays.equals(IdealMutedWarmTileCoverage.render(shadow,a,base,1,75,0,5),a),"no worse local mixture");
   int[]original=p.clone(),probe=p.clone();byte[]direct=IdealMutedWarmTileCoverage.choose(original,base);
   byte[]actual=IdealMutedWarmTileCoverage.select(probe,z->base.clone());check(Arrays.equals(actual,direct),"deterministic trial selection");
   if(Arrays.equals(actual,base))check(Arrays.equals(probe,original),"rejection preserves parent pixels");
   else check(IdealSnowVioletTone.blueRedBudget(original,base,actual)&&IdealAuroraCoverage.improved(original,base,actual),"accepted output meets full proof");
   Arrays.fill(p,Ultra.rgb(25,40,90));check(!IdealMutedWarmTileCoverage.accepts(IdealSamples.read(p,w,h)),"exclude saturated dark blue");
   Arrays.fill(p,Ultra.rgb(236,232,223));check(!IdealMutedWarmTileCoverage.accepts(IdealSamples.read(p,w,h)),"exclude plain pale paper");
   Arrays.fill(p,Ultra.rgb(60,180,80));check(!IdealMutedWarmTileCoverage.accepts(IdealSamples.read(p,w,h)),"exclude saturated green");
  }
  System.out.println("Muted warm tile source gate, exact shadow neighbourhoods, local means and parent proof passed.");
 }
}
