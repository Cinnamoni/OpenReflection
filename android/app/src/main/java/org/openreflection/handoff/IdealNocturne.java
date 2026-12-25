// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Very low-key complementary illumination: saturated cool shadow detail
 * and small warm accents. A calibrated black/blue/green ray protects the
 * teal-to-navy gradient; joint opposing pigment costs keep bright specks
 * out of shadows. Local selection-only noise leaves residuals unchanged. */
final class IdealNocturne {
 private IdealNocturne(){}
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static boolean accepts(int[]p,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,neutral=0,cyan=0,blue=0,red=0,green=0,texture=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
    int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
    if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<12)neutral++;
    if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
    if(b-r>20&&b-g>12&&l>35)blue++;
    if(r-g>32&&r-b>35&&l>48)red++;
    if(g-r>8&&g-b>12&&l>40)green++;
  }}
  if(n==0||100L*dark<68L*n||100L*deep<47L*n||100L*bright>6L*n||100L*neutral<10L*n||100L*neutral>48L*n
    ||100L*cyan<12L*n||100L*cyan>55L*n||100L*blue<10L*n||100L*blue>50L*n||1000L*red<12L*n||100L*red>12L*n||100L*green>5L*n)return false;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
    int i=y*w+x,c=p[i],l=Quality.luma(c),gap=Math.max(Math.max(Cartoon.distance(c,p[i-step]),Cartoon.distance(c,p[i+step])),Math.max(Cartoon.distance(c,p[i-step*w]),Cartoon.distance(c,p[i+step*w])));
    if(gap>25&&l>25&&l<240)texture++;
  }}
  return 100L*texture>=12L*n&&100L*texture<=40L*n;
 }
 static byte[] raster(int[]p,Panel ideal){
 final float lift=8,compact=1,yellow=600000,green=4000,white=160000,mix=.8f,jitter=.25f,redLift=12,greenMix=.55f,gain=1.3f,redPen=200000;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);
 int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
 // Exact source-only render-local memo; collisions only recompute.
 final int size=16384,stride=6;
 int[] keys=new int[size],targets=new int[size];boolean[] valid=new boolean[size];float[] values=new float[size*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t;
 int hash=c*0x9e3779b9;hash^=hash>>>16;int at=hash&(size-1),off=at*stride;
 float cool,teal,mask,lift0,first,whiteCost;
 if(valid[at]&&keys[at]==c){t=targets[at];cool=values[off];teal=values[off+1];mask=values[off+2];lift0=values[off+3];first=values[off+4];whiteCost=values[off+5];}
 else {
 t=ideal.mapped(IdealLight.target(c));
 cool=ramp((b-r+4)/14f)*ramp((g-r+7)/15f)*ramp((130-yy)/35f);float blue=ramp((b-g+4)/25f);teal=ramp((g-r-5)/25f)*ramp((b-r-5)/25f);float red=ramp((r-g-8)/25f)*ramp((r-b-5)/25f);
 mask=ramp((yy-4)/18f)*ramp((110-yy)/40f);
 lift0=lift*mask+redLift*red*ramp((210-yy)/70f);
 float m=mix*cool*mask;
 if(m>0){float greenRatio=greenMix*teal*(1-.65f*blue),s=Math.max(0,Math.min(1,(yy-7)/85f*gain+.1f*teal)),f= m;int z=0;
 for(int k=0;k<3;k++){float base=t>>(16-8*k)&255,v=pal[0][k]+s*((1-greenRatio)*pal[4][k]+greenRatio*pal[5][k]-pal[0][k]);z=z<<8|Render.clip(Math.round(base+(v-base)*f));}t=z|0xff000000;}

 first=1-.18f*ramp((95-yy)/50f);whiteCost=white*ramp((125-yy)/40f);
 keys[at]=c;targets[at]=t;valid[at]=true;values[off]=cool;values[off+1]=teal;values[off+2]=mask;values[off+3]=lift0;values[off+4]=first;values[off+5]=whiteCost;
 }
 int g1=x>0&&x<w-1?Cartoon.distance(p[i-1],p[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(p[i-w],p[i+w]):0;
 float flat=ramp((65-Math.max(g1,g2))/55f),jit=jitter*IdealMintGrain.blueNoiseThreshold(x,y)*flat*mask;
 for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]+(k==0?lift0:0)));rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*(pal[4][k]-pal[0][k])));key=key<<6|((int)rgb[k]>>2);}
 int ink=ideal.choose(key);float best=Float.MAX_VALUE;int pick=ink;
 if((ink==1&&yy<128)||(cool>0&&(ink==2||ink==3||(ink==5&&green>0)))){for(int k=0;k<6;k++){
 if(k==1&&yy<68)continue;float cost=IdealCoolShadowInk.distance(rgb,pal[k])+cool*(k==2?yellow:k==3?redPen:k==5?green*(1-.7f*teal):0)+(k==1?whiteCost:0);
 if(cost<best){best=cost;pick=k;}}ink=pick;}
 raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));float f=compact*flat;
 for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-f);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1);}
 if(f>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*f;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1);}
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];
 return raw;}
}
