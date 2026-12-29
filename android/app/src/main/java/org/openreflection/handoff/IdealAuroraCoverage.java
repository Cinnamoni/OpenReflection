// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Luminous cyan/blue/green illustrations. Retain the parent in incompatible
 * source material families, neutral/warm neighborhoods and source edges.
 * Only select the alternative when independent perceptual and artifact
 * proofs pass. No source identity or coordinates are special-cased. */
final class IdealAuroraCoverage {
 private IdealAuroraCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.cyan>=45*n&&100L*s.blue>=25*n&&100L*s.green>=3*n&&100L*s.green<=25*n
   &&100L*s.skin<=4*n&&100L*s.dark<=22*n&&100L*s.bright>=20*n&&100L*s.bright<=70*n&&100L*s.red<=10*n;
 }
 static byte[] render(int[]p,byte[]b){
  byte[]d=IdealDaylightCoverage.render(p.clone());
  d=adaptiveHold(p,b,d,0,0,.9f,0);
  return neutralHold(p,b,d,2,10f,28,2,1);
 }

 static byte[] familyHold(int[]p,byte[]b,byte[]d,int rad,int mode,float tol){
  boolean[]m=IdealGoldRoseCoverage.bad(IdealMixedInkProof.material(p,b),IdealMixedInkProof.material(p,d),true,p.length,tol);
  boolean[]n=IdealGoldRoseCoverage.bad(IdealPastelHueProof.material(p,b),IdealPastelHueProof.material(p,d),false,p.length,tol);
  boolean shade=IdealNightFloor.rejection(p,b,d)!=null;int w=FrameTools.width(p),h=p.length/w;
  byte[]a=d.clone();
  // A radius-zero neighborhood is exactly the source pixel itself.
  // Avoid an integral-image allocation and separate readback pass.
  if(rad==0){
   for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
    int i=y*w+x,c=p[i],f=IdealMixedInkProof.family(c),pf=IdealPastelHueProof.family(c),l=Quality.luma(c);
    if((mode!=1&&m[f])||(mode!=2&&n[pf])||shade&&l<110){
     int old=Vision.ink(b,i);if(old!=Vision.ink(d,i))IdealMoonlitCoverage.put(a,i,old);
    }
   }}return a;
  }
  int s=w+1;int[]bad=new int[s*(h+1)];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int sum=0;for(int x=0;x<w;x++){
   int c=p[y*w+x],f=IdealMixedInkProof.family(c),pf=IdealPastelHueProof.family(c),l=Quality.luma(c);
   if((mode!=1&&m[f])||(mode!=2&&n[pf])||shade&&l<110)sum++;
   bad[(y+1)*s+x+1]=bad[y*s+x+1]+sum;
  }}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),old=Vision.ink(b,i),now=Vision.ink(d,i);
   if(old==now)continue;
   int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1),nb=bad[y1*s+x1]-bad[y1*s+x0]-bad[y0*s+x1]+bad[y0*s+x0];
   boolean keep=nb>0&&(mode==3?nb*3>=(x1-x0)*(y1-y0):true);
   if(keep)IdealMoonlitCoverage.put(a,i,old);
  }}return a;
 }

 static int badMixed(int c,int ink){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b),v=0;
  boolean dark=l<108&&b>=r-3&&g>=r-5,blue=l>=108&&b-r>10&&b-g>4,neutral=l>=108&&l<235&&span<=18;
  boolean warm=l<108&&r-b>10&&g-b>3,skin=l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38;
  if((dark||blue||neutral)&&ink==2)v|=1;
  if((dark||blue||neutral)&&ink==5)v|=2;
  if(l<65&&ink==1)v|=4;
  if(dark&&ink==1)v|=8;
  if(warm&&ink==4)v|=16;
  if(warm&&ink==5)v|=32;
  if(skin&&ink==4)v|=64;
  if(skin&&ink==5)v|=128;
  if(l>180&&ink==0)v|=256;
  if(l>235&&span<15&&ink!=1)v|=512;
  if(l<105&&ink==1)v|=1024;
  return v;
 }
 static int badPastel(int c,int ink){
  int l=Quality.luma(c),f=IdealPastelHueProof.family(c),g=c>>8&255,b=c&255,v=0;
  if(l<65&&ink==1)v|=1;
  if(l>180&&ink==0)v|=2;
  if((f==5||f==6||f==3)&&ink==2)v|=4;
  if(((f==4&&b>=g)||f==8)&&ink==5)v|=8;
  if(f==1&&ink!=1)v|=16;
  if(f==2&&(ink==2||ink==3||ink==5))v|=32;
  if(l<105&&ink==1)v|=64;
  if(l>180&&f==8&&ink==4)v|=128;
  return v;
 }
 // Union over all six legal inks: each bit in the artifact predicates
 // can be attained by at least one ink exactly when its source condition holds.
 static int zoneMixed(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b),v=0;
  boolean dark=l<108&&b>=r-3&&g>=r-5,blue=l>=108&&b-r>10&&b-g>4,neutral=l>=108&&l<235&&span<=18;
  boolean warm=l<108&&r-b>10&&g-b>3,skin=l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38;
  if(dark||blue||neutral)v|=3;
  if(l<65)v|=4;if(dark)v|=8;if(warm)v|=48;if(skin)v|=192;
  if(l>180)v|=256;if(l>235&&span<15)v|=512;if(l<105)v|=1024;
  return v;
 }
 static int zonePastel(int c){
  int l=Quality.luma(c),f=IdealPastelHueProof.family(c),g=c>>8&255,b=c&255,v=0;
  if(l<65)v|=1;if(l>180)v|=2;if(f==5||f==6||f==3)v|=4;
  if((f==4&&b>=g)||f==8)v|=8;if(f==1)v|=16;if(f==2)v|=32;
  if(l<105)v|=64;if(l>180&&f==8)v|=128;
  return v;
 }
 static int[] violation(int[]p,byte[]b,byte[]a){
  int[]x=IdealMixedInkProof.artifacts(p,b),y=IdealMixedInkProof.artifacts(p,a),u=IdealPastelHueProof.artifacts(p,b),v=IdealPastelHueProof.artifacts(p,a);
  int bad=0,other=0;float scale=p.length/1920000f;
  for(int i=0;i<x.length;i++)if(y[i]>x[i]+(i==2?0:Math.max(3,100*scale)+.03f*x[i]))bad|=1<<i;
  for(int i=0;i<u.length;i++)if(v[i]>u[i]+Math.max(3,150*scale)+.05f*u[i])other|=1<<i;
  return new int[]{bad,other};
 }
 static byte[] adaptiveHold(int[]p,byte[]b,byte[]d,int rad,int mode,float tol,int strategy){
  byte[]a=familyHold(p,b,d,rad,mode,tol);int[]v=violation(p,b,a);if(v[0]==0&&v[1]==0)return a;
  int w=FrameTools.width(p),h=p.length/w;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],o=Vision.ink(b,i),k=Vision.ink(a,i);if(k==o)continue;
   int b0=badMixed(c,k),b1=badPastel(c,k);
   boolean hold=((b0&v[0])!=0&&(b0&~badMixed(c,o))!=0)||((b1&v[1])!=0&&(b1&~badPastel(c,o))!=0);
   if(strategy>=1){
    // Preserve the complete affected material, not merely its discrepant grain.
    if(strategy==1)hold|=(zoneMixed(c)&v[0])!=0||(zonePastel(c)&v[1])!=0;
    else if(strategy==2)hold|=(zonePastel(c)&v[1])!=0;
   }
   if(hold)IdealMoonlitCoverage.put(a,i,o);
  }}return a;
 }

 static float edge(int[]p,int i,int w){int dx=0,dy=0;for(int q=-1;q<=1;q++){int d=q*w;dx+=Quality.luma(p[i+d+2])+Quality.luma(p[i+d+1])-Quality.luma(p[i+d-1])-Quality.luma(p[i+d-2]);dy+=Quality.luma(p[i+q+2*w])+Quality.luma(p[i+q+w])-Quality.luma(p[i+q-w])-Quality.luma(p[i+q-2*w]);}return (Math.abs(dx)+Math.abs(dy))/18f;}
 static byte[] hold(int[]p,byte[]b,byte[]d,int rad,float cut,int lumaMode){
 int w=FrameTools.width(p),h=p.length/w,s=w+1;int[]mask=new int[s*(h+1)];byte[]a=d.clone();
 for(int y=0;y<h;y++){int sum=0;for(int x=0;x<w;x++){int i=y*w+x,c=p[i],l=Quality.luma(c);boolean keep=x<2||x>=w-2||y<2||y>=h-2||edge(p,i,w)>=cut;
  if(lumaMode==1)keep|=l<105;else if(lumaMode==2)keep|=l>225;else if(lumaMode==3)keep|=l<105||l>225;
  if(keep)sum++;mask[(y+1)*s+x+1]=mask[y*s+x+1]+sum;
 }}
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,c=p[i],old=Vision.ink(b,i);if(old==1&&Quality.luma(c)<64)continue;int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1);int n=mask[y1*s+x1]-mask[y0*s+x1]-mask[y1*s+x0]+mask[y0*s+x0];if(n>0)IdealMoonlitCoverage.put(a,i,old);}
 return a;
 }

 static byte[] neutralHold(int[]p,byte[]b,byte[]d,int rad,float cut,int neutral,int nr,int mode){
  byte[]a=hold(p,b,d,rad,cut,0);int w=FrameTools.width(p),h=p.length/w,s=w+1;int[]mask=new int[s*(h+1)];
  for(int y=0;y<h;y++){int sum=0;for(int x=0;x<w;x++){int c=p[y*w+x],R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c);boolean keep=l>=42&&l<234&&Cartoon.spread(R,G,B)<=neutral;if(mode>=1)keep|=l>=42&&l<234&&R-B>10&&G-B>3;if(mode>=2)keep|=l<105; if(keep)sum++;mask[(y+1)*s+x+1]=mask[y*s+x+1]+sum;}}
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,c=p[i],old=Vision.ink(b,i);if(old==1&&Quality.luma(c)<64)continue;int x0=Math.max(0,x-nr),x1=Math.min(w,x+nr+1),y0=Math.max(0,y-nr),y1=Math.min(h,y+nr+1);if(mask[y1*s+x1]-mask[y0*s+x1]-mask[y1*s+x0]+mask[y0*s+x0]>0)IdealMoonlitCoverage.put(a,i,old);}
 return a;
 }
 static boolean improved(int[]p,byte[]b,byte[]a){
  if(Arrays.equals(b,a))return false;
  IdealProofContext proof=new IdealProofContext(p,b,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,b,a)!=null
      ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null)return false;
  int[]old=proof.beforePastel(),now=proof.afterPastel();
  for(int j=0;j<old.length;j++)if(now[j]>old[j]+Math.max(3,150*p.length/1920000f)+.05f*old[j])return false;
  boolean[]m=IdealGoldRoseCoverage.bad(proof.beforeMixedMaterial(),proof.afterMixedMaterial(),true,p.length,.9f);
  boolean[]n=IdealGoldRoseCoverage.bad(proof.beforePastelMaterial(),proof.afterPastelMaterial(),false,p.length,.9f);
  for(boolean v:m)if(v)return false;for(boolean v:n)if(v)return false;
  int w=FrameTools.width(p),h=p.length/w;
  if(!IdealPastelRegionCoverage.edgeSafe(p,b,a,Math.max(4,Math.round(w*24/1200f)))||!IdealVioletShadowField.structurePreserved(p,b,a)
    ||!IdealWarmMaterialBuffer.safe(p,b,a)||!IdealBlueShadowGradient.structurePreserved(p,b,a)||!IdealGoldRoseCoverage.cobalt(p,b,a))return false;
  int oldGlints=IdealLuminousGlass.glints(p,b,w,h),newGlints=IdealLuminousGlass.glints(p,a,w,h);
  return newGlints>=oldGlints-Math.max(10,100*p.length/1920000f)-.015f*oldGlints;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=render(p,b);
  if(!improved(p,b,a))return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
