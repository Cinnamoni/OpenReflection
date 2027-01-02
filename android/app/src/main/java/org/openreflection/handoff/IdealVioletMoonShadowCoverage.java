// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Clean cool, dark violet material without changing luminous pink clouds,
 * white blossoms or warm accents. A source-coherent neighborhood and the
 * existing optical/structure proofs prevent overcorrection of violet hues. */
final class IdealVioletMoonShadowCoverage {
 private IdealVioletMoonShadowCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=15*n&&100L*s.dark<=50*n&&100L*s.bright>=15*n&&100L*s.bright<=45*n
   &&100L*s.violet>=40*n&&100L*s.rose>=15*n&&100L*s.blue>=25*n&&100L*s.blue<=75*n
   &&100L*s.cyan<=10*n&&100L*s.warmDark<=5*n&&100L*s.skin<=5*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>=8&&l<95&&b-r>=2&&b-g>=4;
 }
 static boolean needsCoverage(int[]p,byte[]base){
  int w=FrameTools.width(p),count=0;
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   if(material(p[i])){int k=Vision.ink(base,i);if((k==2||k==3||k==5)&&++count*1000L>=p.length)return true;}
  }
  return false;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p),h=p.length/w,s=w+1;int[]bad=new int[s*(h+1)];byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int n=0;
   for(int x=0;x<w;x++){if(!material(p[y*w+x]))n++;bad[(y+1)*s+x+1]=bad[y*s+x+1]+n;}}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int x0=Math.max(0,x-2),x1=Math.min(w,x+3),y0=Math.max(0,y-2),y1=Math.min(h,y+3);
   if(bad[y1*s+x1]-bad[y0*s+x1]-bad[y1*s+x0]+bad[y0*s+x0]!=0)continue;
   int i=y*w+x,c=p[i],l=Quality.luma(c),old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(l<92&&now==1&&old!=1||l>235&&old==1&&now!=1)continue;
   if((IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))!=0
    ||(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))!=0)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }}
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  if(!needsCoverage(p,base))return base;
  byte[]a=mask(p,base,IdealBlueShadowGradient.render(p.clone(),base));
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
