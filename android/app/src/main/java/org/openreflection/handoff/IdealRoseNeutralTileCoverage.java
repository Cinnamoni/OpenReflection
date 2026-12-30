// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Rose-heavy illustrated materials: a physical warm coverage proposal with
 * neutral cloth/paper tiles preserved coherently from the existing renderer.
 * Reuse the full independent artifact, hue, material and structure proofs.
 * No scene identity or fixed image coordinates are involved. */
final class IdealRoseNeutralTileCoverage {
 private IdealRoseNeutralTileCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=25*n&&100L*s.bright<=80*n&&100L*s.rose>=20*n&&100L*s.red>=25*n
    &&100L*s.dark<=20*n&&100L*s.gold<=20*n&&100L*s.green<=12*n&&100L*s.muted>=15*n&&100L*s.muted<=65*n;
 }
 static byte[] preserve(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*9/1200f)),pad=Math.max(1,Math.round(w*2/1200f));
  byte[]a=d.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int x1=Math.min(w,x+step),y1=Math.min(h,y+step),n=0,neutral=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int c=p[yy*w+xx],l=Quality.luma(c);n++;
    if(Cartoon.spread(c>>16&255,c>>8&255,c&255)<=25&&l>=45&&l<230)neutral++;
   }
   if(neutral*100<60*n)continue;
   for(int yy=Math.max(0,y-pad);yy<Math.min(h,y1+pad);yy++)
    for(int xx=Math.max(0,x-pad);xx<Math.min(w,x1+pad);xx++){
     int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
    }
  }}
  return a;
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]d=IdealMixedGoldenDaylight.local(p,b,IdealDaylightCoverage.renderAutumnWash(p.clone()),12,0);
  byte[]a=preserve(p,b,IdealGoldRoseCoverage.repair(p,b,d,0));
  return IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a)?a:b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=choose(p,b);
  if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
