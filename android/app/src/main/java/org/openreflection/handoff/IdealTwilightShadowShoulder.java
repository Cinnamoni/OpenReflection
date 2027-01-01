// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Lift physically unreachable shadow tones in blue/violet twilight scenes,
 * without changing luminous skies or introducing incompatible pigments. */
final class IdealTwilightShadowShoulder {
 private IdealTwilightShadowShoulder(){}
 private static final int CUT=96;
 private static final float[] LIFT=new float[CUT];
 static{
  for(int l=0;l<CUT;l++)LIFT[l]=.7f*Math.max(0,48+(CUT-48)*(float)Math.pow(l/(double)CUT,1.4f)-l);
 }
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=15*n&&100L*s.dark<=45*n&&100L*s.deep>=10*n&&100L*s.deep<=35*n
   &&100L*s.blue>=40*n&&100L*s.blue<=80*n&&100L*s.rose>=5*n&&100L*s.rose<=30*n
   &&100L*s.violet>=5*n&&100L*s.violet<=35*n&&100L*s.green<=3*n
   &&100L*s.bright>=5*n&&100L*s.bright<=35*n&&100L*s.warmDark<=3*n&&100L*s.cyan<=15*n;
 }
 static int adjusted(int c){
  int l=Quality.luma(c);if(l>=CUT)return c;
  int r=c>>16&255,g=c>>8&255,b=c&255;float f=LIFT[l];
  return Ultra.rgb(Render.clip(Math.round(l+(r-l)+f)),Render.clip(Math.round(l+(g-l)+f)),Render.clip(Math.round(l+(b-l)+f)));
 }
 static boolean needsCoverage(int[]p,byte[]base){
  int w=FrameTools.width(p),count=0;
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],l=Quality.luma(c);if(l>=CUT)continue;int ink=Vision.ink(base,i),r=c>>16&255,g=c>>8&255,b=c&255;
   if((l<65&&ink==1||b-r>8&&b-g>3&&(ink==2||ink==3||ink==5))&&++count*1000L>=p.length)return true;
  }
  return false;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p);byte[]a=base.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c),old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(l>=CUT||l<65&&now==1&&old!=1)continue;
   if((IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))!=0||(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))!=0)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  if(!needsCoverage(p,base))return base;
  int w=FrameTools.width(p),adj[]=p.clone();
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);adj[i]=adjusted(p[i]);}
  byte[]a=mask(p,base,IdealDaylightCoverage.render(adj));
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
