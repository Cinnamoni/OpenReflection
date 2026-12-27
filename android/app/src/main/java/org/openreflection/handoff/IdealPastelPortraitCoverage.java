// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Physical pigment coverage for high-key muted portraits with mixed
 * sage, peach and cool material. Preserve the prior dark detail and
 * reject incompatible pigment growth outside source-supported sage. */
final class IdealPastelPortraitCoverage{
 private IdealPastelPortraitCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark<=8*n&&100L*s.bright>=38*n&&100L*s.bright<=90*n
   &&100L*s.neutral>=10*n&&100L*s.neutral<=70*n&&100L*s.muted>=50*n
   &&100L*s.gold>=2*n&&100L*s.gold<=30*n&&100L*s.red>=2*n&&100L*s.red<=32*n
   &&100L*s.green>=1*n&&100L*s.green<=30*n&&100L*s.skin>=8*n&&100L*s.skin<=40*n
   &&100L*s.cyan<=20*n&&100L*s.blue<=25*n;
 }
 static byte[] render(int[]p,byte[]base){
  byte[]a=IdealDaylightCoverage.render(p);int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int l=Quality.luma(p[i]),k=Vision.ink(a,i),old=Vision.ink(base,i);
   if(l<108&&k==1&&old!=1)k=old;
   if(l<64&&k==1)k=0;
   if(k!=Vision.ink(a,i))IdealGoldWashCoverage.put(a,i,k);
  }return a;
 }
 static int unsupportedGreen(int[]p,byte[]a){
  int count=0,w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   if(Vision.ink(a,i)!=5)continue;
   int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,f=IdealPastelHueProof.family(c);
   // A dull sage may occupy the warm opponent family with nearly
   // equal red and green. Retain it; reject green in real warm/rose.
   if((f==8&&r-g>=15)||(f==4&&b>=g))count++;
  }return count;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]a=render(p,base);
  if(IdealMixedInkProof.rejection(p,base,a,false)!=null)return base;
  if(IdealNightFloor.rejection(p,base,a)!=null)return base;
  if(unsupportedGreen(p,a)>unsupportedGreen(p,base))return base;
  return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=choose(source,base);
  if(a==base)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
