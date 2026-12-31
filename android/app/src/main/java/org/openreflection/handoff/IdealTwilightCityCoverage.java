// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Dark cool skies with warm architectural or material glints. Select
 * independent Ideal pigment coverage without tinting neutral or warm detail.
 * The exact parent remains the fallback on every failed material proof. */
final class IdealTwilightCityCoverage {
 private IdealTwilightCityCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=40*n&&100L*s.dark<=85*n
   &&100L*s.deep>=10*n&&100L*s.deep<=60*n&&100L*s.bright<=8*n
   &&100L*s.cyan>=20*n&&100L*s.cyan<=80*n&&100L*s.blue>=20*n&&100L*s.blue<=80*n
   &&100L*s.green<=18*n&&100L*s.red<=15*n&&100L*s.gold>=2*n&&100L*s.gold<=15*n
   &&100L*s.warmDark>5*n&&100L*s.warmDark<=25*n&&100L*s.warm>5*n
   &&100L*s.skin<12*n;
 }
 static byte[] mask(int[]p,byte[]base,byte[]d,boolean broad){
  int w=FrameTools.width(p);byte[]a=base.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
   // Cool material first; a separately proved fallback covers dark detail.
   if(broad?!(l>12&&l<90):!(l>18&&l<110&&b-r>=6&&b-g>=1))continue;
   int old=Vision.ink(base,i),now=Vision.ink(d,i);
   if(l<=20||l<64&&now==1&&old!=1||l>235&&old==1&&now!=1)continue;
   if((IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))!=0
    ||(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))!=0)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return !Arrays.equals(a,b)&&IdealSnowVioletTone.blueRedBudget(p,b,a)
   &&IdealAuroraCoverage.improved(p,b,a)&&IdealBlueNightConservation.brightSafe(p,b,a);
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]a=IdealCoolCityCoverage.choose(p,b);
  if(improved(p,b,a))return a;
  byte[]d=IdealBlueShadowGradient.render(p,b);
  a=mask(p,b,d,false);if(improved(p,b,a))return a;
  d=IdealCobaltReflection.render(p,b);
  a=mask(p,b,d,false);if(improved(p,b,a))return a;
  a=mask(p,b,d,true);return improved(p,b,a)?a:b;
 }
}
