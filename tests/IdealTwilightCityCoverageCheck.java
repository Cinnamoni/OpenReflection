// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealTwilightCityCoverageCheck{
 static void check(boolean ok,String message){if(!ok)throw new AssertionError(message);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<54?Ultra.rgb(30,50,75):x<78?Ultra.rgb(15,25,35):x<96?Ultra.rgb(70,50,25):x<102?Ultra.rgb(180,135,75):Ultra.rgb(70,110,140);}
  IdealSamples s=IdealSamples.read(p,w,h);
  check(IdealTwilightCityCoverage.accepts(s),"cool dusk with warm lights");
  check(!IdealBlueNightConservation.accepts(s)&&!IdealPaleCyanConservation.accepts(s)&&!IdealCobaltWaterConservation.accepts(s)&&!IdealCobaltShadowShoulder.accepts(s)&&!IdealGoldenBacklightCoverage.accepts(s),"specialist routes remain separate");
  for(int i=0;i<n;i++)if(i%w>=78&&i%w<96)p[i]=Ultra.rgb(30,50,75);
  check(!IdealTwilightCityCoverage.accepts(IdealSamples.read(p,w,h)),"pure cool night excluded");
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<54?Ultra.rgb(30,50,75):x<78?Ultra.rgb(15,25,35):x<96?Ultra.rgb(70,50,25):Ultra.rgb(70,110,140);}
  check(!IdealTwilightCityCoverage.accepts(IdealSamples.read(p,w,h)),"dim warm accents without golden highlights stay with parent");
  check(!IdealTwilightCityCoverage.accepts(null),"null excluded");
  Arrays.fill(p,Ultra.rgb(40,58,82));byte[]b=new byte[n/2],d=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(b,i,0);IdealMoonlitCoverage.put(d,i,4);}
  p[3]=Ultra.rgb(120,80,30);p[4]=Ultra.rgb(220,190,130);p[5]=Ultra.rgb(14,18,25);IdealMoonlitCoverage.put(d,6,1);IdealMoonlitCoverage.put(d,7,2);
  int[]before=p.clone();byte[]old=b.clone(),donor=d.clone();
  byte[]q=IdealTwilightCityCoverage.mask(p,b,d,false);
  check(Vision.ink(q,2)==4,"cool blue retained");
  check(Vision.ink(q,3)==0&&Vision.ink(q,4)==0&&Vision.ink(q,5)==0,"warm glints and deep shadows held");
  check(Vision.ink(q,6)==0&&Vision.ink(q,7)==0,"new dark white and opposing ink excluded");
  check(Arrays.equals(before,p)&&Arrays.equals(old,b)&&Arrays.equals(donor,d),"pure mask");
  System.out.println("Twilight city coverage: separate source gate, local pigment protection and input preservation passed.");
 }
}
