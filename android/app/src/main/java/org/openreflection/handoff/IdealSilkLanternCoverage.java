// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Rich warm materials under blue/violet illumination. Compare a guarded
 * colour-local blend with the two physical pigment donors. Accept only exact
 * source-referred improvements, with the unchanged parent as the fallback. */
final class IdealSilkLanternCoverage {
 private IdealSilkLanternCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.red>=35*n&&100L*s.gold>=20*n&&100L*s.blue>=5*n&&100L*s.dark>=10*n
   &&100L*s.neutral<=10*n&&100L*s.muted<=25*n;
 }
 static byte[] compose(int[]p,byte[]base,byte[]warm,byte[]cool){
  byte[]a=base.clone();int w=FrameTools.width(p),h=p.length/w;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,v=c&255,l=Quality.luma(c);
   if(l<25||l>239)continue;
   boolean hot=r-g>8&&g-v>5&&r-v>24,cold=v-g>10&&v>=r-5;
   if(!hot&&!cold)continue;
   int o=Vision.ink(base,i),k=Vision.ink(hot?warm:cool,i);
   if((IdealAuroraCoverage.badMixed(c,k)&~IdealAuroraCoverage.badMixed(c,o))==0
      &&(IdealAuroraCoverage.badPastel(c,k)&~IdealAuroraCoverage.badPastel(c,o))==0)
    IdealMoonlitCoverage.put(a,i,k);
  }}
  return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  return IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a);
 }
 static boolean dominates(double[]q,double[]best){
  return q[0]>best[0]+.05&&q[1]>best[1]+.0005;
 }
 static byte[] render(int[]p,byte[]b){
  int w=FrameTools.width(p),h=p.length/w;
  byte[]warm=IdealAmberSimplexCoverage.render(p.clone(),b),cool=IdealVioletWarmLight.render(p.clone(),b);
  byte[]blend=compose(p,b,warm,cool),best=b;
  ProofScore.Prepared score=new ProofScore.Prepared(p,w,0,0,w,h);
  int[]display=new int[p.length];double[]q=ProofScore.autoMetrics(score,b,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
  for(byte[]candidate:new byte[][]{warm,blend,cool}){
   double[]next=ProofScore.autoMetrics(score,candidate,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
   if(dominates(next,q)&&improved(p,b,candidate)){q=next;best=candidate;}
  }
  return best;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
