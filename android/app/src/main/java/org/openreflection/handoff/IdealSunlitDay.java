// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Independent Ideal daylight correction for golden warm material and cyan
 * in bright outdoor illustrations with genuinely green foliage. Keep the
 * original LUT, existing scene routes and calibrated warm/cool separation. */
final class IdealSunlitDay {
 private IdealSunlitDay(){}
 private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,gold=0,red=0,green=0,skin=0;
  for(int y=top+step;y<bottom-step;y+=step){
   FrameTools.checkpoint(y-top);
   for(int x=left+step;x<right-step;x+=step){
    int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
    n++;
    if(l<65)dark++;
    if(l>185)bright++;
    if(Cartoon.spread(r,g,b)<38)muted++;
    if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
    if(r-g>7&&g-b>17&&l>100)gold++;
    if(r-g>32&&r-b>35&&l>48)red++;
    if(g-r>8&&g-b>12&&l>40)green++;
    if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
   }
  }
  return n>0&&100L*dark<=10L*n&&100L*bright>=30L*n&&100L*gold>=10L*n&&100L*green>=7L*n&&100L*green<=25L*n
      &&100L*cyan>=12L*n&&100L*red<=40L*n&&100L*skin>=3L*n&&100L*muted>=22L*n&&100L*muted<=70L*n;
 }
 static byte[] raster(int[] pixels,Panel ideal){
  int w=FrameTools.width(pixels),h=pixels.length/w;
  byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
  int[][] palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
  int[] fs=Render.kernels[0];
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
   for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,q=(x+1)*3,c=pixels[i],r=c>>16&255,g=c>>8&255,b=c&255,yy=Quality.luma(c),key=0;
    int t=ideal.mapped(IdealLight.target(c)),l=t>>16&255,u=t>>8&255,z=t&255;
    float gold=ramp((g-b-12)/35f)*ramp((r-g-2)/14f)*ramp((100-(r-g))/35f)*ramp((yy-88)/45f)*ramp((254-yy)/25f);
    float cyan=ramp((g-r-5)/20f)*ramp((b-r-8)/25f)*ramp((b-g+7)/20f)*ramp((yy-65)/40f)*ramp((249-yy)/30f);
    float f=.16f*gold,f2=.035f*cyan;
    t=Ultra.rgb(Render.clip(Math.round(l+4f*gold+8f*cyan)),Render.clip(Math.round(u+(palette[2][1]-u)*f+(palette[4][1]-u)*f2)),Render.clip(Math.round(z+(palette[2][2]-z)*f+(palette[4][2]-z)*f2)));
    for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));key=(key<<6)|((int)rgb[k]>>2);}
    int ink=ideal.choose(key);
    raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
    for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
   }
   float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
  return raw;
 }
}
