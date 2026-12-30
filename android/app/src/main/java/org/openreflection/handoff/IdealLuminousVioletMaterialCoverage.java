// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** High-key lavender and rose materials. Use a source-referred physical
 * pigment proposal, but restore coherent source-material neighborhoods
 * where the independently measured hue, shadow or neutral structure fails.
 * The full established proof remains mandatory; otherwise return the parent. */
final class IdealLuminousVioletMaterialCoverage {
 private IdealLuminousVioletMaterialCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=35*n&&100L*s.violet>=15*n&&100L*s.rose>=15*n&&100L*s.muted>=25*n
      &&100L*s.dark<=12*n&&100L*s.blue>=7*n&&100L*s.green<=8*n&&100L*s.red<=30*n;
 }
 static byte[] preserve(int[]p,byte[]b,byte[]d,int step,int purity,int pad,int kind,int mask,int pmask){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=d.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int x1=Math.min(w,x+step),y1=Math.min(h,y+step),n=0,keep=0,warm=0,neutral=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){
    int c=p[yy*w+xx],l=Quality.luma(c);n++;
    if(kind==0){if(l<110)keep++;}
    else if(kind==1){if(((mask>>IdealMixedInkProof.family(c))&1)!=0||((pmask>>IdealPastelHueProof.family(c))&1)!=0)keep++;}
    else {int r=c>>16&255,g=c>>8&255,k=c&255;if(r-k>10&&g-k>3&&l>=45&&l<230)warm++;if(Cartoon.spread(r,g,k)<=25&&l>=45&&l<230)neutral++;}
   }
   if(kind==2)keep=Math.max(warm,neutral);
   if(keep*100<purity*n)continue;
   for(int yy=Math.max(0,y-pad);yy<Math.min(h,y1+pad);yy++)for(int xx=Math.max(0,x-pad);xx<Math.min(w,x1+pad);xx++){
    int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
   }
  }}
  return a;
 }
 static byte[] correct(int[]p,byte[]b,byte[]d){
  int w=FrameTools.width(p),step=Math.max(4,Math.round(w*9/1200f)),pad=Math.max(1,Math.round(w*2/1200f));
  byte[]a=IdealFestiveRoseCoverage.cleanRepair(p,b,d.clone());
  if(IdealNightFloor.rejection(p,b,a)!=null||!IdealVioletShadowField.structurePreserved(p,b,a)||!IdealBlueShadowGradient.structurePreserved(p,b,a))
   a=preserve(p,b,a,step,25,pad,0,0,0);
  IdealProofContext proof=new IdealProofContext(p,b,a);
  boolean[]m=IdealGoldRoseCoverage.bad(proof.beforeMixedMaterial(),proof.afterMixedMaterial(),true,p.length,.75f);
  boolean[]n=IdealGoldRoseCoverage.bad(proof.beforePastelMaterial(),proof.afterPastelMaterial(),false,p.length,.75f);
  int mask=0,pmask=0;
  for(int i=0;i<m.length;i++)if(m[i])mask|=1<<i;
  for(int i=0;i<n.length;i++)if(n[i])pmask|=1<<i;
  if(mask!=0||pmask!=0)a=preserve(p,b,a,step,50,pad,1,mask,pmask);
  if(!IdealWarmMaterialBuffer.safe(p,b,a))a=preserve(p,b,a,step,60,0,2,0,0);
  return a;
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]a=correct(p,b,IdealMixedInk.raster(p.clone()));
  return IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a)?a:b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=choose(p,b);
  if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
