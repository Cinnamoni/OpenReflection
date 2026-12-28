// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Retain detailed cold shadows and warm pigments while allowing a finer
 * independent lavender coverage field in pale, cool daylight materials. */
final class IdealWinterLightCoverage {
 private IdealWinterLightCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=10*n&&100L*s.dark<=45*n&&100L*s.bright>=20*n&&100L*s.bright<=70*n
    &&100L*s.neutral>=12*n&&100L*s.muted>=50*n&&100L*s.cyan>=15*n&&100L*s.blue>=15*n
    &&100L*s.gold<=5*n&&100L*s.red<=10*n&&100L*s.green<=10*n&&100L*s.skin<=12*n&&100L*s.warmDark<=6*n;
 }
 static byte[] render(int[]p,byte[]base){
  int w=FrameTools.width(p),h=p.length/w;byte[]raw=IdealMixedInk.rasterLavender(p.clone());
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b),old=Vision.ink(base,i),v=Vision.ink(raw,i);
   if(old==v)continue;
   int family=IdealMixedInkProof.family(c),pf=IdealPastelHueProof.family(c);
   boolean preserve=l<125||l>235&&span<15&&old==1||l<105&&v==1||l>180&&v==0
     ||(pf==5||pf==6||pf==3)&&v==2
     ||(family==5||family==6||family==7||family==9||family==12);
   if(preserve)IdealMoonlitCoverage.put(raw,i,old);
  }}
  // If a locally varying cool/neutral source block became a single
  // pigment, keep its original detailed coverage instead of flattening it.
  int step=Math.max(4,Math.round(w*9/1200f));
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int n=0,cool=0,neutral=0,min=255,max=0,first=-1,firstOld=-1,same=0,sameOld=0;
   for(int yy=y;yy<Math.min(h,y+step);yy++)for(int xx=x;xx<Math.min(w,x+step);xx++){
    int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(raw,i),old=Vision.ink(base,i);n++;
    if(b-r>8&&l>=125&&l<235)cool++;
    if(Cartoon.spread(r,g,b)<=25&&l>=125&&l<235)neutral++;
    min=Math.min(min,l);max=Math.max(max,l);if(first<0){first=k;firstOld=old;}if(k==first)same++;if(old==firstOld)sameOld++;
   }
   if(max-min>=10&&same==n&&sameOld<n&&Math.max(cool,neutral)*4>=n*3)
    for(int yy=y;yy<Math.min(h,y+step);yy++)for(int xx=x;xx<Math.min(w,x+step);xx++){
     int i=yy*w+xx;IdealMoonlitCoverage.put(raw,i,Vision.ink(base,i));
    }
  }}
  return raw;
 }
 static double[][] inspect(int[]p,byte[]raw){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*9/1200f));double[][]s=new double[2][8];
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int n=0,cool=0,neutral=0,min=255,max=0,first=-1,same=0;double src=0,dst=0;
   for(int yy=y;yy<Math.min(h,y+step);yy++)for(int xx=x;xx<Math.min(w,x+step);xx++){
    int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(raw,i);n++;
    if(b-r>8&&l>=125&&l<235)cool++;
    if(Cartoon.spread(r,g,b)<=25&&l>=125&&l<235)neutral++;
    src+=l;dst+=Quality.luma(Studio.PAPER[k]);min=Math.min(min,l);max=Math.max(max,l);
    if(first<0)first=k;if(k==first)same++;
   }
   for(int f=0;f<2;f++){if((f==0?cool:neutral)*4<n*3)continue;double a=src/n,b=dst/n;double[]z=s[f];z[0]++;z[1]+=a;z[2]+=b;z[3]+=a*a;z[4]+=b*b;z[5]+=a*b;if(max-min>=10){z[6]++;if(same==n)z[7]++;}}
  }}
  double[][]ret=new double[2][4];for(int i=0;i<2;i++){double[]a=s[i];double n=a[0];if(n<12){ret[i][0]=n;continue;}double x=a[1]/n,y=a[2]/n,vx=a[3]/n-x*x,vy=a[4]/n-y*y;ret[i]=new double[]{n,(a[5]/n-x*y)/Math.sqrt(Math.max(.0001,vx*vy)),Math.sqrt(vy/Math.max(.0001,vx)),a[7]/Math.max(1,a[6])};}return ret;
 }
 static boolean structure(int[]p,byte[]base,byte[]a){
  double[][]before=inspect(p,base),after=inspect(p,a);
  for(int i=0;i<2;i++){double[]b=before[i],z=after[i];if(b[0]<12)continue;if(!Double.isFinite(z[1])||!Double.isFinite(z[2])||z[1]<b[1]-.012||z[2]<b[2]*.94||z[3]>b[3]+.01)return false;}return true;
 }
 static boolean improved(int[]p,byte[]base,byte[]a){
  if(Arrays.equals(base,a))return false;
  IdealProofContext proof=new IdealProofContext(p,base,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,base,a)!=null
     ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null||!structure(p,base,a)||!IdealBlueShadowGradient.structurePreserved(p,base,a))return false;
  int w=FrameTools.width(p),h=p.length/w;return IdealLuminousGlass.glints(p,a,w,h)>=IdealLuminousGlass.glints(p,base,w,h);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]base=parent.render(pixels),a=render(p,base);
  if(!improved(p,base,a))return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
