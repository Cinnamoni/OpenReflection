// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Restore blue-violet garment pigments in mixed anime scenes. Donors are
 * restricted to source-local cool/violet shadows; warm skin, glints and
 * strongly structured edges keep the parent's exact packed phase. */
final class IdealNavyVioletCoverage {
 private IdealNavyVioletCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=18*n&&100L*s.dark<=60*n&&100L*s.deep>=1*n&&100L*s.deep<=30*n
   &&100L*s.blue>=12*n&&100L*s.blue<=55*n&&100L*s.cool>=10*n&&100L*s.cool<=50*n
   &&100L*s.muted>=30*n&&100L*s.bright<=50*n&&100L*s.cyan<=25*n
   &&100L*s.gold<=15*n&&100L*s.green<=10*n&&100L*s.violet>=4*n&&100L*s.violet<=35*n
   &&100L*s.skin<=25*n&&100L*s.rose<=40*n&&100L*s.red<=45*n&&100L*s.warmDark<=20*n;
 }
 static byte[] preserve(int[]p,byte[]b,byte[]d,boolean violet,boolean edge){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=b.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,k=c&255,old=Vision.ink(b,i),now=Vision.ink(d,i);
   if(old==now||l<10||l>100||!((k>=r+5&&k>=g+4)||(violet&&k>=g+10&&r>=g+3)))continue;
   if(edge&&(x<2||x>=w-2||y<2||y>=h-2||IdealAuroraCoverage.edge(p,i,w)>30))continue;
   if((IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))!=0||(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))!=0)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }}return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){return !Arrays.equals(b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);}
 static byte[] render(int[]p,byte[]b){
  byte[]a=preserve(p,b,IdealVioletShadowField.render(p.clone(),b),true,true);
  if(improved(p,b,a))return a;
  a=preserve(p,b,IdealBlueShadowGradient.render(p.clone(),b),false,false);
  return improved(p,b,a)?a:b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]b=parent.render(pixels),a=render(source,b);
  if(a==b)return b;for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
