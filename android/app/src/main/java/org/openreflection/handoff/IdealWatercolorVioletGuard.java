// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Muted blue-violet watercolor and similarly subdued artwork. Reuse the
 * independent physical snow/violet tonal range, then remove newly added
 * opposing red from truly blue shadows. If needed, constrain inappropriate
 * green pigment as a second trial. Preserve all parent material, glints and
 * edge/shadow structure whenever either trial fails proof. */
final class IdealWatercolorVioletGuard {
 private IdealWatercolorVioletGuard(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.muted>=75*n&&100L*s.neutral>=15*n&&100L*s.dark>=8*n&&100L*s.dark<=45*n&&100L*s.bright<=40*n
      &&100L*s.blue>=4*n&&100L*s.blue<=55*n&&100L*s.violet>=2*n&&100L*s.green<=8*n&&100L*s.red<=12*n&&100L*s.gold<=8*n&&100L*s.skin<=15*n;
 }
 static byte[] repair(int[]p,byte[]base,byte[]donor,boolean greenGuard){
  byte[]a=donor.clone();int w=FrameTools.width(p);
  if(greenGuard)for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,k=Vision.ink(donor,i),old=Vision.ink(base,i);
   boolean wrong=(l<108&&b>=r-3&&g>=r-5)||l>=108&&b-r>10&&b-g>4||l>=108&&l<235&&Cartoon.spread(r,g,b)<=18;
   if(k==5&&old!=5&&wrong)IdealMoonlitCoverage.put(a,i,l<65?0:4);
  }
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,k=Vision.ink(a,i),old=Vision.ink(base,i);
   if(l<108&&b-r>16&&b-g>10&&k==3&&old!=3)IdealMoonlitCoverage.put(a,i,old);
  }
  return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  if(Arrays.equals(b,a)||!IdealSnowVioletTone.blueRedBudget(p,b,a))return false;
  IdealProofContext proof=new IdealProofContext(p,b,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,b,a)!=null
      ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null)return false;
  int[]old=IdealPastelHueProof.artifacts(p,b),now=IdealPastelHueProof.artifacts(p,a);
  for(int j=0;j<old.length;j++)if(now[j]>old[j]+Math.max(3,150*p.length/1920000f)+.05f*old[j])return false;
  boolean[]m=IdealGoldRoseCoverage.bad(IdealMixedInkProof.material(p,b),IdealMixedInkProof.material(p,a),true,p.length,.9f);
  boolean[]n=IdealGoldRoseCoverage.bad(IdealPastelHueProof.material(p,b),IdealPastelHueProof.material(p,a),false,p.length,.9f);
  for(boolean v:m)if(v)return false;for(boolean v:n)if(v)return false;
  int w=FrameTools.width(p),h=p.length/w;
  if(!IdealPastelRegionCoverage.edgeSafe(p,b,a,Math.max(4,Math.round(w*24/1200f)))||!IdealVioletShadowField.structurePreserved(p,b,a)
    ||!IdealWarmMaterialBuffer.safe(p,b,a)||!IdealBlueShadowGradient.structurePreserved(p,b,a)||!IdealGoldRoseCoverage.cobalt(p,b,a))return false;
  int oldGlints=IdealLuminousGlass.glints(p,b,w,h),newGlints=IdealLuminousGlass.glints(p,a,w,h);
  return newGlints>=oldGlints-Math.max(10,100*p.length/1920000f)-.015f*oldGlints;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),d=IdealSnowVioletTone.render(p.clone());
  byte[]a=repair(p,b,d,false);
  if(!improved(p,b,a)){a=repair(p,b,d,true);if(!improved(p,b,a))return b;}
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
