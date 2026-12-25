// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Bright textured washes with multiple warm and green pigment families.
 * Reject single-colour washes, strongly blue/violet art and dark material. */
final class IdealWatercolorWash {
 private IdealWatercolorWash(){}
 static boolean accepts(int[]src,int w,int h){return route(src,w,h)>0;}
 static int route(int[]src,int w,int h){
    int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,neutral=0,violet=0,red=0,gold=0,green=0,cyan=0,blue=0;
    for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
        int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
        if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;if(Cartoon.spread(r,g,b)<12)neutral++;
        if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
        if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
        if(g-r>8&&g-b>12&&l>40)green++;
        if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(b-r>20&&b-g>12&&l>35)blue++;
    }}
    if(n==0)return 0;
    boolean vivid=100L*dark<=6L*n&&100L*bright>=40L*n&&100L*bright<=65L*n&&100L*muted>=20L*n&&100L*muted<=65L*n
        &&100L*red>=10L*n&&100L*red<=32L*n&&100L*gold>=10L*n&&100L*gold<=30L*n
        &&100L*green>=10L*n&&100L*green<=35L*n&&100L*cyan>=3L*n&&100L*cyan<=40L*n&&100L*blue<=20L*n;
    // Pale warm paper washes: mostly muted colors, little dark material,
    // enough texture to distinguish true painted detail from flat art.
    boolean pale=100L*dark<=5L*n&&100L*bright>=45L*n&&100L*bright<=85L*n&&100L*muted>=70L*n&&100L*muted<=98L*n
        &&100L*neutral>=3L*n&&100L*neutral<=45L*n&&100L*gold>=10L*n&&100L*gold<=30L*n
        &&100L*red<=5L*n&&100L*blue<=5L*n&&100L*green<=7L*n&&100L*cyan<=10L*n&&100L*violet<=3L*n;
    if(!vivid&&!pale)return 0;
    int texture=0;
    for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
      int i=y*w+x,c=src[i],l=Quality.luma(c);if(l<=25||l>=240)continue;int gap=0;
      for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));
      if(gap>25)texture++;
    }}
    if(vivid&&100L*texture>=35L*n)return 1;
    return pale&&100L*texture>=15L*n&&100L*texture<=40L*n?2:0;
 }
 static byte[] raster(int[]p,Panel ideal){return raster(p,ideal,1);}
 static byte[] raster(int[]p,Panel ideal,int route){return route==2?mutedRaster(p,ideal):IdealCoolKnit.watercolorRaster(p,ideal);}
 private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static int mix(int a,int b,float f){int z=0;for(int k=0;k<3;k++){int sh=16-8*k;float u=a>>sh&255,v=b>>sh&255;z=z<<8|Render.clip(Math.round(u+(v-u)*f));}return z|0xff000000;}
 /** Source-tapered neutral ink costs and local luminance-axis blue-noise.
  * Diffuse the original coordinates, not the perturbed selection target. */
 static byte[] mutedRaster(int[]p,Panel ideal){
 final float baseMix=.3f,neutralS=.45f,yellowPen=30000,coolPenalty=100000,compact=.95f,floor=.7f,jitter=.03f,longLimit=24,lightLift=4,grass=.4f,greenRatio=1.5f,redRatio=.45f,warmBlue=4000;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);
 int[]fs=Render.kernels[0];int rad=Math.max(2,Math.round(w*8/1200f));
 // Exact render-local cache of source-only targets, costs, and masks.
 // Error transport, source gradients, and threshold selection stay per pixel.
 final int cacheSize=16384,stride=7;int[]keys=new int[cacheSize],targets=new int[cacheSize];boolean[]valid=new boolean[cacheSize];float[]masks=new float[cacheSize*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,span=Cartoon.spread(r,g,b),key=0;
  int hash=c*0x9e3779b9;hash^=hash>>>16;int slot=hash&(cacheSize-1),a=slot*stride,t;
  float neu,cool,warm,mixFloor,jitLo,jitHi,whiteCost;
  if(valid[slot]&&keys[slot]==c){t=targets[slot];neu=masks[a];cool=masks[a+1];warm=masks[a+2];mixFloor=masks[a+3];jitLo=masks[a+4];jitHi=masks[a+5];whiteCost=masks[a+6];}
  else{
  int t0=ideal.mapped(IdealLight.target(c));t=IdealWarmWood.target(IdealGold.target(t0,c,2,pal[2][1],pal[2][2]),c,pal[2][1],pal[2][2],pal[4][1],pal[4][2]);
  t=mix(t,t0,baseMix);neu=IdealNeutralPigment.mask(c)*neutralS;
  if(neu>0)t=IdealNeutralPigment.target(t,c,pal,neu);
  float gr=IdealLight.clearGreenMask(c)*grass;if(gr>0)t=IdealLight.clearGreenTarget(t,c,pal,gr,5,.1f);
  t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+lightLift*ramp((yy-100)/45f)*ramp((250-yy)/35f))),t>>8&255,t&255);
  cool=ramp((Math.min(g,b)-r+7)/15f)*ramp((155-yy)/45f);warm=ramp((r-b-3)/22f)*ramp((g-b-1)/17f);
  mixFloor=Math.max(floor,compact*IdealNeutralWash.mask(c));jitLo=ramp((yy-30)/40f);jitHi=ramp((250-yy)/30f);whiteCost=180000*ramp((112-yy)/30f);
  keys[slot]=c;targets[slot]=t;valid[slot]=true;masks[a]=neu;masks[a+1]=cool;masks[a+2]=warm;masks[a+3]=mixFloor;masks[a+4]=jitLo;masks[a+5]=jitHi;masks[a+6]=whiteCost;
  }
  int g1=0,g2=0,lg=255;if(x>0&&x<w-1)g1=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(p[i-w],p[i+w]);if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
  float local=.12f+.88f*ramp((longLimit-lg)/Math.max(1,longLimit-4)),flat=ramp((35-Math.max(g1,g2))/30f),jit=jitter*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*jitLo*jitHi;
  for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*(pal[1][k]-pal[0][k])));key=key<<6|((int)rgb[k]>>2);}
  int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,pal,16);
  if(((ink==2||ink==3||ink==5)&&(neu>0||cool>0))||(ink==4&&warmBlue>0&&warm>0)||(ink==1&&yy<112)){float best=Float.MAX_VALUE;int chosen=ink;
   for(int k=0;k<6;k++){if(k==1&&yy<=68)continue;float cost=IdealWarmToneInk.distance(rgb,pal[k])+neu*(k==2?yellowPen:k==3?yellowPen*redRatio:k==5?yellowPen*greenRatio:0)+cool*(k==2?coolPenalty:k==3?coolPenalty*.5f:k==5?coolPenalty*.15f:0)+(k==4?warmBlue*warm:0)+(k==1?whiteCost:0);if(cost<best){best=cost;chosen=k;}}
   ink=chosen;}
  raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
  float f=Math.min(1,mixFloor*flat);
  for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*scale;}
  if(f>0)for(int j=0;j<COMPACT.length;j+=3){int dx=dir*COMPACT[j],dy=COMPACT[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=COMPACT[j+2]/4f*f;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*scale;}
 }float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }

}
