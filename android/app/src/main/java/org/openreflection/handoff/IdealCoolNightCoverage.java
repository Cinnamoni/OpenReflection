// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
/** Black/blue coverage for predominantly dark, cool scenes. Feather the
 * source hue/luminance boundary and diffuse blue coverage rather than
 * brighter opposing pigments. Cyan-dominant scenes use the parent route. */
final class IdealCoolNightCoverage{
 private IdealCoolNightCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=75*n&&100L*s.deep>=45*n&&100L*s.bright<=4*n&&100L*s.muted>=75*n
      &&100L*s.cool>=30*n&&100L*s.blue>=6*n&&100L*s.warmDark<=3*n&&100L*s.cyan<=12*n;
 }
 static byte[] render(int[]p,byte[]base){
  int w=FrameTools.width(p),h=p.length/w;byte[]raw=base.clone();float[]row=new float[w+2],next=new float[w+2];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int sign=y%2==0?1:-1;for(int x=sign>0?0:w-1;x>=0&&x<w;x+=sign){
   int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
   int z=x+1;float mask=1-IdealCyanMaterial.ramp((l-65)/20f);mask*=IdealCyanMaterial.ramp((b-r-3)/16f)*IdealCyanMaterial.ramp((b-g+1)/10f);if(mask<=0||(IdealMintGrain.blueNoiseThreshold(x+17,y+39)+1)*.5f>=mask||Cartoon.spread(r,g,b)>65){
     if(l<64 && Cartoon.spread(r,g,b)<18 && b>=r-3 && b>=g-4){int old=Vision.ink(base,i);if(old==1||old==2||old==5){int sh=(i&1)==0?4:0;raw[i/2]=(byte)(raw[i/2]&~(15<<sh));}}
     row[z]=0;continue;}
   float weight=Math.min(1,Math.max(0,(l-8)*.8f/70f+(b-r)*.15f/65f));
   if(l<=5)weight=0;
   float v=weight+row[z];int ink=v+.05f*IdealMintGrain.blueNoiseThreshold(x,y)>.5f?4:0;
   if(weight==0)ink=0;
   int sh=(i&1)==0?4:0;raw[i/2]=(byte)((raw[i/2]&~(15<<sh))|(Photo.codes[ink]<<sh));float e=weight==0?0:v-(ink==4?1:0);
   if(x+sign>=0&&x+sign<w)row[z+sign]+=e*7/16;
   if(y+1<h){if(x-sign>=0&&x-sign<w)next[z-sign]+=e*3/16;next[z]+=e*5/16;if(x+sign>=0&&x+sign<w)next[z+sign]+=e/16;}
  }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
  return raw;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base);
  if(IdealMixedInkProof.rejection(source,base,a,false)!=null||IdealNightFloor.rejection(source,base,a)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
