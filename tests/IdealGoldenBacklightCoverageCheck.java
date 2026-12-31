// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealGoldenBacklightCoverageCheck{
 static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 public static void main(String[]a){int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<24?Ultra.rgb(100,50,15):x<84?Ultra.rgb(185,112,38):x<108?Ultra.rgb(250,205,110):Ultra.rgb(160,160,160);}
  IdealSamples s=IdealSamples.read(p,w,h);check(IdealGoldenBacklightCoverage.accepts(s),"small dark areas and saturated golden light");
  check(!IdealCobaltShadowShoulder.accepts(s)&&!IdealCobaltWaterConservation.accepts(s)&&!IdealBlueNightConservation.accepts(s)&&!IdealPaleCyanConservation.accepts(s),"separate outer routes");
  for(int i=0;i<n;i++)if(i%w>=42&&i%w<66)p[i]=Ultra.rgb(145,110,80);
  IdealSamples rich=IdealSamples.read(p,w,h);check(100L*rich.skin>=12L*rich.n&&!IdealGoldenBacklightCoverage.accepts(rich),"skin-rich warm material remains with Ember");
  Arrays.fill(p,Ultra.rgb(60,70,170));check(!IdealGoldenBacklightCoverage.accepts(IdealSamples.read(p,w,h)),"cool scene excluded");
  check(!IdealGoldenBacklightCoverage.accepts(null),"null excluded");
  Arrays.fill(p,Ultra.rgb(105,75,35));byte[]b=new byte[n/2],d=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(b,i,0);IdealMoonlitCoverage.put(d,i,3);}
  p[20*w+20]=Ultra.rgb(90,90,90);p[60*w+60]=Ultra.rgb(32,21,12);IdealMoonlitCoverage.put(d,60*w+60,1);int[]p0=p.clone();byte[]b0=b.clone(),d0=d.clone();
  byte[]v=IdealGoldenBacklightCoverage.field(p,b,d,115,2);
  check(Vision.ink(v,20*w+20)==0&&Vision.ink(v,20*w+21)==0,"neutral edge and neighbours held");
  check(Vision.ink(v,60*w+60)==0,"new deep-shadow white excluded");
  check(Vision.ink(v,80*w+80)==3,"warm source receives proposal");
  for(int y=8;y<16;y++)for(int x=8;x<16;x++)p[y*w+x]=Ultra.rgb(30,20,12);
  byte[]q=IdealGoldenBacklightCoverage.preserveShadows(p,b,d,8);
  check(Vision.ink(q,10*w+10)==0&&Vision.ink(q,10*w+18)==0,"dark tile plus neighbour held");
  check(Vision.ink(q,80*w+80)==3,"other warm material retained");
  check(Arrays.equals(b,b0)&&Arrays.equals(d,d0),"parent and donor immutable");
  check(!IdealGoldenBacklightCoverage.improved(p,b,b),"identical candidate excluded");
  System.out.println("Independent golden coverage scene gate, warm mask, neighbouring shadow preservation and parent immutability verified.");
 }
}
