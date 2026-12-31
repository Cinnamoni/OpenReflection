// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Exchange opposing pigments in cool low-light materials using the existing
 * physical blue-rain coverage. Preserve the exact parent when the independent
 * source-material and perceptual checks reject a proposal. */
final class IdealCoolBlueShadowCoverage {
 private IdealCoolBlueShadowCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=20*n&&100L*s.dark<=55*n&&100L*s.bright<=15*n
   &&100L*s.blue>=55*n&&100L*s.cyan>=35*n&&100L*s.cool>=45*n
   &&100L*s.gold<=3*n&&100L*s.red<=3*n&&100L*s.warmDark<=3*n
   &&100L*s.green<=3*n&&100L*s.skin<=2*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>20&&l<80&&b-r>=8&&(b-g>=4||g-r>=8&&Math.abs(b-g)<60);
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p);byte[]a=base.clone();
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i];if(!material(c))continue;
   int l=Quality.luma(c),old=Vision.ink(base,i),now=Vision.ink(donor,i);
   if(l<64&&now==1&&old!=1)continue;
   if((IdealAuroraCoverage.badMixed(c,now)&~IdealAuroraCoverage.badMixed(c,old))!=0
      ||(IdealAuroraCoverage.badPastel(c,now)&~IdealAuroraCoverage.badPastel(c,old))!=0)continue;
   IdealMoonlitCoverage.put(a,i,now);
  }
  return a;
 }
 static boolean proof(int[]p,byte[]base,byte[]a){
  return IdealSnowVioletTone.blueRedBudget(p,base,a)&&IdealAuroraCoverage.improved(p,base,a)
    &&IdealBlueNightConservation.brightSafe(p,base,a);
 }
 static boolean improves(int[]p,byte[]base,byte[]a){
  int w=FrameTools.width(p),h=p.length/w;ProofScore.Prepared prepared=new ProofScore.Prepared(p,w,0,0,w,h);
  int[]buffer=new int[p.length];double[]old=ProofScore.autoMetrics(prepared,base,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,buffer);
  double[]now=ProofScore.autoMetrics(prepared,a,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,buffer);
  return now[0]>old[0]+.03&&now[1]>old[1]+.0003;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]donor=IdealBlueRainCoverage.render(p,base,false),a=mask(p,base,donor);
  return proof(p,base,a)&&improves(p,base,a)?a:base;
 }
}
