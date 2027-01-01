// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Refine neutral dark materials in bright, predominantly muted cel artwork
 * using an existing source-referred physical pigment candidate, while
 * preserving the parent outside the material and rejecting unsafe proposals. */
final class IdealBrightCelShadowCoverage {
 private IdealBrightCelShadowCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 1000L*s.dark>=3*n&&100L*s.dark<=18*n&&100L*s.bright>=80*n
   &&100L*s.neutral>=65*n&&100L*s.muted>=70*n&&100L*s.green<=3*n&&100L*s.blue<=10*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>15&&l<95&&Cartoon.spread(r,g,b)<=45;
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
  byte[]donor=IdealGoldRoseCoverage.render(p.clone()),a=mask(p,base,donor);
  return proof(p,base,a)&&improves(p,base,a)?a:base;
 }
}
