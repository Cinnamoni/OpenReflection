// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Mixed golden daylight: independent warm coverage with coherent cool-material
 * retention, dark-white and opposing-pigment guards. A second local repair
 * is considered only if the simpler candidate fails existing structure proof. */
final class IdealMixedGoldenDaylight {
 private IdealMixedGoldenDaylight(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=20*n&&100L*s.bright<=65*n&&100L*s.dark<=20*n
   &&100L*s.gold>=15*n&&100L*s.red>=18*n&&100L*s.cyan>=7*n&&100L*s.blue>=4*n
   &&100L*s.skin>=5*n&&100L*s.green<=14*n&&100L*s.violet<=8*n&&100L*s.muted>=15*n&&100L*s.muted<=75*n;
 }
 static byte[] repair(int[]p,byte[]base,byte[]donor,int rad,int mode,int speck,int cut){
  int w=FrameTools.width(p),h=p.length/w,s=w+1;byte[]a=donor.clone();int[]mask=new int[s*(h+1)];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int n=0;for(int x=0;x<w;x++){
   int c=p[y*w+x],f=IdealMixedInkProof.family(c),g=IdealPastelHueProof.family(c);
   if(f==10||g==5||mode>=1&&(f==11||g==6)||mode>=2&&(f==12||g==7))n++;
   int j=(y+1)*s+x+1;mask[j]=mask[j-s]+n;
  }}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,old=Vision.ink(base,i),now=Vision.ink(a,i),f=IdealPastelHueProof.family(c),m=IdealMixedInkProof.family(c);
   if(old==now)continue;
   int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1);
   int n=mask[y1*s+x1]-mask[y1*s+x0]-mask[y0*s+x1]+mask[y0*s+x0];
   // Entire locally coherent cool region uses the matched existing raster.
   if((cut==0?n>0:n*4>=(x1-x0)*(y1-y0)*cut)||l<64&&now==1||l<105&&now==1||l>238&&old==1){IdealMoonlitCoverage.put(a,i,old);continue;}
   boolean coolDark=l<108&&b>=r-3&&g>=r-5,blue=l>=108&&b-r>10&&b-g>4,neutral=l>=108&&l<235&&Cartoon.spread(r,g,b)<=18;
   boolean warmDark=l<108&&r-b>10&&g-b>3,skin=l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38;
   boolean bad=(coolDark||blue||neutral)&&(now==2||now==5)||coolDark&&(now==1||now==3)||(warmDark||skin)&&(now==4||now==5);
   if(speck>=1)bad|=l>180&&now==0||f==4&&now==5;
   if(speck>=2)bad|=warmDark&&now==1||l>175&&Cartoon.spread(r,g,b)<20&&now==0;
   if(bad)IdealMoonlitCoverage.put(a,i,old);
  }}return a;
 }
 static byte[] local(int[]p,byte[]base,byte[]a,int step,int mode){
  int w=FrameTools.width(p),h=p.length/w;byte[]z=a.clone();
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int x1=Math.min(w,x+step),y1=Math.min(h,y+step),n=(x1-x)*(y1-y),cool=0,old=0,now=0,src=0,mn=255,mx=0,bc=0;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),q=Vision.ink(z,i);
    if(b-r>5&&g-r>0||b-r>9&&b-g>2||g-r>7&&g-b>8)cool++;
    src+=l;old+=Quality.luma(Studio.PAPER[Vision.ink(base,i)]);now+=Quality.luma(Studio.PAPER[q]);mn=Math.min(mn,l);mx=Math.max(mx,l);if(q==4)bc++;
   }
   if(cool*4<n*(mode>=2?1:3))continue;
   if(mode==0&&!(mx-mn>=10&&bc==n)&&Math.abs(now-src)<=Math.abs(old-src)+3*n)continue;
   for(int yy=y;yy<y1;yy++)for(int xx=x;xx<x1;xx++){int i=yy*w+xx;IdealMoonlitCoverage.put(z,i,Vision.ink(base,i));}
  }
  }return z;
 }

 static boolean improved(int[]p,byte[]base,byte[]a){
  if(Arrays.equals(base,a))return false;IdealProofContext proof=new IdealProofContext(p,base,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,base,a)!=null
     ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null
     ||!IdealWarmMaterialBuffer.safe(p,base,a)||!IdealBlueShadowGradient.structurePreserved(p,base,a)||!IdealCobaltReflection.gradientSafe(p,base,a))return false;
  int w=FrameTools.width(p),h=p.length/w,n=IdealLuminousGlass.glints(p,base,w,h),z=IdealLuminousGlass.glints(p,a,w,h);
  return z>=n-Math.max(10,100*p.length/1920000f)-.015f*n;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]base=parent.render(pixels),donor=IdealDaylightCoverage.renderAutumnWash(p.clone());
  int w=FrameTools.width(p);
  byte[]a=repair(p,base,donor,Math.max(1,Math.round(w*9/1200f)),0,0,1);
  if(!improved(p,base,a)){
    a=local(p,base,repair(p,base,donor,Math.max(1,Math.round(w*14/1200f)),2,1,1),Math.max(4,Math.round(w*16/1200f)),0);
    if(!improved(p,base,a))return base;
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
