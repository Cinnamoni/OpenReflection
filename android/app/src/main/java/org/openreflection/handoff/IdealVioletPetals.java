// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Independent Ideal spectral rendering of low-key, textured blue-violet
 * material. Retain a source-local red/blue mixture for genuine purple,
 * distinguish green foliage, and avoid conspicuous bright opposing ink. */
final class IdealVioletPetals{
 private IdealVioletPetals(){}
 static boolean accepts(int[] p,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,violet=0,green=0,red=0,gold=0,texture=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(b-r>20&&b-g>12&&l>35)blue++;if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
   if(g-r>8&&g-b>12&&l>40)green++;if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
   int gap=Math.max(Math.max(Cartoon.distance(c,p[i-step]),Cartoon.distance(c,p[i+step])),Math.max(Cartoon.distance(c,p[i-step*w]),Cartoon.distance(c,p[i+step*w])));
   if(l>25&&l<240&&gap>25)texture++;
  }}
  return n>0&&100L*dark>=30L*n&&100L*dark<=70L*n&&100L*deep<=35L*n&&100L*bright<=6L*n
    &&100L*muted<=30L*n&&100L*blue>=50L*n&&100L*violet>=20L*n&&100L*violet<=65L*n
    &&100L*green<=15L*n&&100L*red<=10L*n&&100L*gold<=10L*n&&100L*texture>=25L*n;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static float violet(int c){int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);return ramp((r-g-2)/25f)*ramp((b-g-8)/26f)*ramp((b-r+9)/30f)*ramp((y-10)/25f)*ramp((250-y)/28f);}
 static int violetTarget(int t,int c,int[][]pal,float m,float redS,float lift,float whiteShift,float redBase){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c)+lift;
  float ratio=Math.max(0,(r-g)/Math.max(1,b-g)),red=Math.max(.015f,Math.min(.65f,redBase+redS*ratio)),blue=1-red;
  float amount=Math.max(0,Math.min(1,(y-20f)/67f)),white=Math.max(0,Math.min(.85f,(y-92+whiteShift)/135f));
  float bk=(1-amount)*(1-white),bl=amount*(1-white);int z=0;
  for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,v=bk*pal[0][k]+bl*(blue*pal[4][k]+red*pal[3][k])+white*pal[1][k];z=z<<8|Render.clip(Math.round(u+(v-u)*m));}return z|0xff000000;
 }
 static byte[] raster(int[]p,Panel ideal){
 final float violetS=.75f,redS=.55f,violetLift=12,whiteShift=5,blueS=1,blueLift=0,greenS=.25f,compactS=.7f,spread=65,jitter=.22f,whiteP=125000,coolP=100000,nearP=800000,greenP=75000,glintLift=8,brightLift=0,nearGreen=150000,whiteLimit=120,redBase=.18f,vRedGuard=1;
 int w=FrameTools.width(p),h=p.length/w;byte[] raw=new byte[p.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int i=0;i<6;i++)for(int k=0;k<3;k++)pal[i][k]=ideal.component(i,k);
 int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),key=0,t=ideal.mapped(IdealLight.target(c)),r=c>>16&255,g=c>>8&255,b=c&255;
  float v=violet(c),m=IdealShadow.blueTwilightMask(c)*blueS,leaf=IdealLight.clearGreenMask(c)*greenS,star=0;
  if(x>1&&x<w-2&&y>1&&y<h-2){float around=(Quality.luma(p[i-2])+Quality.luma(p[i+2])+Quality.luma(p[i-2*w])+Quality.luma(p[i+2*w]))*.25f;star=ramp((yy-around-9)/32f)*ramp((yy-35)/30f);}
  if(m>0)t=IdealShadow.blueTwilightTarget(t,c,pal,m*(1-.4f*v*violetS));
  if(v>0)t=violetTarget(t,c,pal,v*violetS,redS,violetLift+glintLift*star,whiteShift,redBase);
  if(leaf>0)t=IdealLight.clearGreenTarget(t,c,pal,leaf,2,.15f);
  float lift=blueLift*m*ramp((100-yy)/55f)+brightLift*Math.max(m,v)*ramp((yy-60)/35f)*ramp((243-yy)/28f);
  if(lift!=0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+lift)),t>>8&255,t&255);
  int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
  // Threshold decorrelation is confined to locally smooth source regions;
  // the unperturbed residual is restored before transport.
  float jit=jitter*IdealMintGrain.blueNoiseThreshold(x,y)*ramp((20-gap)/17f)*ramp((yy-16)/18f)*ramp((246-yy)/30f)*Math.max(m,v);
  for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));pure[k]=rgb[k];float axis=yy<110?pal[4][k]-pal[0][k]:pal[1][k]-pal[4][k];rgb[k]=Math.max(0,Math.min(255,rgb[k]+jit*axis));key=key<<6|((int)rgb[k]>>2);}
  int ink=IdealShadow.protectBlueTwilight(ideal.choose(key),c,rgb,pal,m*(1-.6f*v*violetS));
  float cool=ramp((b-r-4)/24f)*ramp((130-yy)/40f),near=ramp((b-r+7)/12f)*ramp((g-r+10)/16f)*ramp((137-yy)/28f);
  float bluish=ramp((b-g-2)/28f)*ramp((b-r+12)/35f)*ramp((150-yy)/35f);
  // Keep forbidden deep-white and source hue penalties in one decision.
  if(ink==1&&yy<whiteLimit||((ink==2||ink==3||ink==5)&&(cool>0||near>0||bluish>0))||leaf>0&&(ink==3||ink==4)){
   float best=Float.MAX_VALUE;int pick=ink;
   for(int k=0;k<6;k++){if(k==1&&yy<=68)continue;float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==1?whiteP*ramp((whiteLimit-yy)/36f)*(1-.65f*star):0)+(k==2?nearP*Math.max(Math.max(near,bluish),ramp((b-r+7)/12f)*ramp((145-yy)/22f)):k==3?coolP*cool*(1-vRedGuard*v)+nearP*near*.6f*(1-vRedGuard*v):k==5?greenP*bluish+nearGreen*near*ramp((b-g+7)/20f):0)+(k==3||k==4?50000*leaf:0);if(d<best){best=d;pick=k;}}
   ink=pick;
  }
  for(int k=0;k<3;k++)rgb[k]=pure[k];raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
  float f=Math.min(1,compactS*Math.max(m,v)*ramp((spread-gap)/(spread-5)));
  for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[] dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
  if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
 }float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }
}
