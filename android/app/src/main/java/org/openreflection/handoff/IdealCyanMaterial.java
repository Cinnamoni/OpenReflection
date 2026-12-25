// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Source-referred transport for cyan-rich artwork with independently
 * substantial green material. Keep blue-only skies, muted images and
 * deep night scenes on their existing routes. */
final class IdealCyanMaterial {
 private IdealCyanMaterial(){}
 static boolean accepts(int[] pixels,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,cyan=0,green=0,blue=0,muted=0,dark=0,bright=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
    int c=pixels[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c); n++;
    if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
    if(g-r>8&&g-b>12&&l>40)green++;
    if(b-r>20&&b-g>12&&l>35)blue++;
    if(Cartoon.spread(r,g,b)<38)muted++;
    if(l<65)dark++;
    if(l>185)bright++;
  }}
  return n>0&&100L*cyan>=45L*n&&100L*green>=8L*n&&100L*green<=45L*n
    &&100L*blue<75L*n&&100L*muted<30L*n&&100L*dark<=35L*n
    &&100L*bright>=3L*n&&100L*bright<=45L*n;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static float orangeMask(int c){int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);return ramp((r-g-14)/45f)*ramp((g-b-10)/35f)*ramp((y-70)/40f)*ramp((250-y)/35f);}
 static int orangeTarget(int t,int c,int[][]pal,float m){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  float yellow=Math.max(0,Math.min(.8f,(g-b)/128f));float red=Math.max(0,Math.min(1-yellow,(r-g-20*yellow)/112f));
  float rem=1-yellow-red,white=Math.max(0,Math.min(rem,(y-48-143*yellow-40*red)/176f)),black=rem-white;int z=0;
  for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,v=black*pal[0][k]+white*pal[1][k]+yellow*pal[2][k]+red*pal[3][k];z=z<<8|Render.clip(Math.round(u+(v-u)*m));}return z|0xff000000;
 }
 static byte[] raster(int[] p,Panel ideal){
  final float strength=.65f,lower=.75f,greenMax=.3f,lift=-15,pen=18000,grassS=.6f,orangeS=.2f,compactS=1.1f;
  int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];int[][]pal=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
  int[]fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};int radius=Math.max(2,Math.round(w*12/1200f));
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),key=0,t=ideal.mapped(IdealLight.target(c));float m=Math.max(IdealLight.clearCyanMask(c),lower*IdealAqua.aquaMask(c))*strength;
   if(m>0)t=IdealLight.clearCyanTarget(t,c,pal,m,greenMax,lift);float grass=IdealLight.clearGreenMask(c)*grassS;if(grass>0)t=IdealLight.clearGreenTarget(t,c,pal,grass,8,0);
   float orange=orangeMask(c)*orangeS;if(orange>0)t=orangeTarget(t,c,pal,orange);
   float beam=IdealLight.clearHighlightMask(p,w,h,x,y,radius,c,yy);if(beam>0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+12f*beam)),t>>8&255,t&255);
   for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));key=key<<6|((int)rgb[k]>>2);}
   int ink=IdealTone.protectWhite(IdealLight.protectClearGrass(IdealLight.protectClearCyan(ideal.choose(key),c,rgb,pal,m,pen),c,rgb,pal,grass,18000f),yy,rgb,pal,16);
   int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
   ink=IdealHighKeySilk.streakGuard(ink,raw,x,y,dir,w,Math.min(1,4*m*ramp((18-gap)/15f)),rgb,pal);
   float cool=ramp((Math.min(c>>8&255,c&255)-(c>>16&255)+5)/22f)*ramp((117-yy)/28f);
   if((ink==1&&yy<98)||((ink==2||ink==3)&&cool>0)){
      float best=Float.MAX_VALUE;int chosen=ink;float penalty=150000*ramp((98-yy)/20f);
      for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==1?penalty:k==2?26000*cool:k==3?22000*cool:0);if(d<best){best=d;chosen=k;}}
      ink=chosen;
   }
   raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));float f=Math.min(1,compactS*Math.max(m,.6f*grass)*ramp((35-gap)/30f));
   for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
   if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
  }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
  for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }
}
