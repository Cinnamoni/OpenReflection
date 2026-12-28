// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Warm atmospheric light: physical red/gold coverage only in coherent
 * warm neighborhoods; retain dark clouds and the parent near highlights.
 * Source material, structure and actual six-pigment proof guard all changes. */
final class IdealAmberCloudCoverage {
 private IdealAmberCloudCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=5*n&&100L*s.dark<=40*n&&100L*s.bright>=5*n&&100L*s.bright<=35*n
   &&100L*s.muted<=30*n&&100L*s.red>=60*n&&100L*s.gold>=35*n&&100L*s.blue<=8*n
   &&100L*s.cyan<=4*n&&100L*s.green<=3*n&&100L*s.skin<=8*n;
 }
 static byte[] render(int[]p,byte[]base){
  int cutoff=90,mode=0,step=Math.max(4,Math.round(FrameTools.width(p)*16/1200f));
  byte[]donor=IdealMixedInk.rasterSaturatedSunset(p.clone());
  int w=FrameTools.width(p),h=p.length/w;byte[]a=donor.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int y1=Math.min(h,y+step),x1=Math.min(w,x+step),n=(x1-x)*(y1-y),sum=0,wm=0,mn=255,mx=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int c=p[yy*w+xx],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;sum+=l;mn=Math.min(mn,l);mx=Math.max(mx,l);if(r-b>9&&g-b>5)wm++;}
   boolean block=sum<cutoff*n||mn<65&&sum<(cutoff+10)*n||wm*4<n*3;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int i=yy*w+xx,c=p[i],rr=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i),ink=Vision.ink(a,i),f=IdealPastelHueProof.family(c);
    if(old==ink)continue;
    boolean warm=rr-b>8&&g-b>5;
    if(block||l<65||l>236&&old==1||l>183&&ink==0||l<105&&ink==1||warm&&(ink==4||ink==5)||mode>=1&&(f==3||f==5||f==6)&&ink==2||mode>=2&&(f==4||f==8)&&ink==5)IdealMoonlitCoverage.put(a,i,old);
   }
  }}return a;
 }

 static boolean improved(int[]p,byte[]base,byte[]a){
  if(Arrays.equals(base,a))return false;IdealProofContext proof=new IdealProofContext(p,base,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,base,a)!=null
     ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null
     ||!IdealWarmMaterialBuffer.safe(p,base,a))return false;
  int w=FrameTools.width(p),h=p.length/w;return IdealLuminousGlass.glints(p,a,w,h)>=IdealLuminousGlass.glints(p,base,w,h);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]base=parent.render(pixels),a=render(p,base);
  if(!improved(p,base,a))return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
