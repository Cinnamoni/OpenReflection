// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Bright cel portraits with substantial smooth coral material. Preserve
 * warm pale complexion and white fabric, guard conspicuous shadow ink,
 * and decorrelate coral threshold decisions without altering residuals. */
final class IdealCoralPortrait {
 private IdealCoralPortrait(){}
 static boolean accepts(int[]p,int w,int h){
  int s=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,skin=0,red=0,gold=0,cyan=0,blue=0,green=0,flatCoral=0;
  for(int y=s;y<h-s;y+=s){FrameTools.checkpoint(y);for(int x=s;x<w-s;x+=s){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l>185)bright++;
   if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
   if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
   if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>8&&g-b>12&&l>40)green++;
   if(r-g>=55&&r-b>=50&&Math.abs(b-g)<=25&&l>=80&&l<=205){
    int gap=Math.max(Math.max(Cartoon.distance(c,p[i-s]),Cartoon.distance(c,p[i+s])),Math.max(Cartoon.distance(c,p[i-s*w]),Cartoon.distance(c,p[i+s*w])));
    if(gap<8)flatCoral++;
   }
  }}
  return n>0&&100L*dark<=10L*n&&100L*bright>=46L*n&&100L*bright<=78L*n&&100L*skin>=8L*n
    &&100L*red>=25L*n&&100L*gold<=30L*n&&100L*cyan<=10L*n&&100L*blue<=10L*n
    &&100L*green<=5L*n&&100L*flatCoral>=18L*n;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static float coralMask(int c){int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);return ramp((r-g-45)/45f)*ramp((r-b-40)/45f)*ramp((b-g+20)/25f)*ramp((35-b+g)/25f)*ramp((y-75)/35f)*ramp((240-y)/35f);}
 static float skinMask(int c){int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);return ramp((r-g-3)/11f)*ramp((65-r+g)/25f)*ramp((g-b+8)/13f)*ramp((48-g+b)/18f)*ramp((y-110)/32f)*ramp((252-y)/20f);}
 static int skinTarget(int t,int c,int[][]pal,float m,float lift,float yellowS,float redS){
  float g=c>>8&255,b=c&255;float yfrac=ramp((g-b+3)/33f),u=pal[3][1]+(pal[2][1]-pal[3][1])*yfrac,v=pal[3][2]+(pal[2][2]-pal[3][2])*yfrac;
  int l=t>>16&255,tU=t>>8&255,tV=t&255;
  return Ultra.rgb(Render.clip(Math.round(l+lift*m)),Render.clip(Math.round(tU+(u-tU)*m*yellowS)),Render.clip(Math.round(tV+(v-tV)*m*redS)));
 }
 static int coralTarget(int t,int c,int[][]pal,float m,float lift,float hue){
  int l=t>>16&255,u=t>>8&255,v=t&255;
  return Ultra.rgb(Render.clip(Math.round(l+lift*m)),Render.clip(Math.round(u+(pal[3][1]-u)*m*hue)),Render.clip(Math.round(v+(pal[3][2]-v)*m*hue)));
 }
 static byte[] raster(int[]p,Panel ideal){
  final float spring=1,coralS=1,coralShift=0,coralBlue=.05f,skinS=.3f,skinLift=2,skinYellow=.08f,skinRed=.1f,neutralS=.25f,skinPen=20000,whitePen=110000,yellowPen=65000,compactS=.55f,jitterS=.035f,nearYellow=400000,nearGreen=50000,nearRed=50000,whiteLimit=110;
  int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
  int[]fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};int rad=Math.max(2,Math.round(w*8/1200f));
  // Source-only exact memoization; never cache ink, residual or local gradient.
  final int cacheSize=16384,stride=7;
  int[]cacheKeys=new int[cacheSize],cacheTargets=new int[cacheSize];
  boolean[]cacheValid=new boolean[cacheSize];float[]cacheMasks=new float[cacheSize*stride];

  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),key=0,t,r=c>>16&255,g=c>>8&255,b=c&255;
   int hash=c*0x9e3779b9;hash^=hash>>>16;int slot=hash&(cacheSize-1),a=slot*stride;
   float warmSkin,coralBase,cool,near,neutral,goldMask,blueMask;
   if(cacheValid[slot]&&cacheKeys[slot]==c){t=cacheTargets[slot];warmSkin=cacheMasks[a];coralBase=cacheMasks[a+1];cool=cacheMasks[a+2];near=cacheMasks[a+3];neutral=cacheMasks[a+4];goldMask=cacheMasks[a+5];blueMask=cacheMasks[a+6];}
   else{
   t=ideal.mapped(IdealLight.target(c));
   if(spring>0){int target=IdealSpringCel.target(IdealHighKeySilk.target(t,c,pal[4][1],pal[4][2]),c,pal),z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,v=target>>(16-8*k)&255;z=z<<8|Render.clip(Math.round(u+(v-u)*spring));}t=z|0xff000000;}
   coralBase=coralMask(c);warmSkin=skinMask(c);float coral=coralBase*coralS,skin=warmSkin*skinS;neutral=IdealNeutralPigment.mask(c)*neutralS;
   if(coral>0)t=coralTarget(t,c,pal,coral,coralShift,coralBlue);if(skin>0)t=skinTarget(t,c,pal,skin,skinLift,skinYellow,skinRed);if(neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutral);
   cool=ramp((b-r+8)/15f)*ramp((g-r+8)/15f)*ramp((120-yy)/35f);
   near=ramp((b-r+10)/12f)*ramp((g-r+10)/12f)*ramp((135-yy)/30f);
   goldMask=IdealSpringCel.goldMask(c);blueMask=IdealSpringCel.blueMask(c);
   cacheKeys[slot]=c;cacheTargets[slot]=t;cacheValid[slot]=true;
   cacheMasks[a]=warmSkin;cacheMasks[a+1]=coralBase;cacheMasks[a+2]=cool;cacheMasks[a+3]=near;
   cacheMasks[a+4]=neutral;cacheMasks[a+5]=goldMask;cacheMasks[a+6]=blueMask;
   }
   int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
   int lg=255;if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
   float jit=jitterS*IdealMintGrain.blueNoiseThreshold(x,y)*ramp((22-lg)/18f)*ramp((20-gap)/17f)*coralBase*ramp((250-yy)/30f);
   for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));pure[k]=rgb[k];float axis=pal[1][k]-pal[3][k];rgb[k]=Math.max(0,Math.min(255,rgb[k]+jit*axis));key=key<<6|((int)rgb[k]>>2);}
   int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,pal,4);
   if(neutral>0)ink=IdealNeutralPigment.choose(ink,c,rgb,pal,neutral);
   if((ink==4||ink==5)&&warmSkin>0&&skinPen>0 || (ink==2||ink==5)&&coralBase>0&&skinPen>0 || ink==1&&yy<whiteLimit&&whitePen>0 || (ink==2||ink==3||ink==5)&&cool>0&&yellowPen>0 || (ink==2||ink==3||ink==5)&&near>0){
    float best=Float.MAX_VALUE;int pick=ink;
    for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+skinPen*(k==4?warmSkin:k==5?warmSkin*.8f+coralBase:k==2?coralBase*.8f:0)+(k==1?whitePen*ramp((whiteLimit-yy)/30f):0)+yellowPen*cool*(k==2?1:k==3?.55f:k==5?.6f:0)+near*(k==2?nearYellow:k==5?nearGreen:k==3?nearRed:0);if(d<best){best=d;pick=k;}}ink=IdealTone.protectWhite(pick,yy,rgb,pal,4);
   }
   for(int k=0;k<3;k++)rgb[k]=pure[k];raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));float f=compactS*Math.max(Math.max(coralBase,warmSkin),Math.max(goldMask,blueMask))*ramp((35-gap)/30f);
   for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
   if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
  }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
  for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }
}
