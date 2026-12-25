// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import static org.openreflection.handoff.IdealLight.*;
/** Source-referred cool, muted low-key scenes. Select the alternative
 * only if the actual prepared source, pigment counts and proof scores
 * support it; preserve the existing specialist route otherwise. */
final class IdealTexturedDusk{
 private IdealTexturedDusk(){}
 static boolean accepts(int[]src,int w,int h){
 int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,cyan=0,gold=0,green=0,red=0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
 int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
 if(l<65)dark++;if(l>185)bright++;if(span<12)neutral++;if(span<38)muted++;
 if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
 if(r-g>7&&g-b>17&&l>100)gold++;if(g-r>8&&g-b>12&&l>40)green++;
 if(r-g>32&&r-b>35&&l>48)red++;
 }}
 return n>0&&100L*dark>=30L*n&&100L*dark<=70L*n&&100L*bright<=30L*n
 &&100L*neutral>=20L*n&&100L*muted>=65L*n&&100L*cyan>=10L*n
 &&100L*gold<=8L*n&&100L*green<8L*n&&100L*red<20L*n;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static byte[] raster(int[]pixels,Panel ideal){
 final float liftS=17,yellow=65000,red=50000,green=1500,white=110000,compactS=.65f,jitterS=.1f,neutralS=.5f,blueS=.75f,retain=.3f;
 int w=FrameTools.width(pixels),h=pixels.length/w,radius=Math.max(2,Math.round(w*8/1200f));
 byte[]raw=new byte[pixels.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];
 int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);
 int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
 final int size=16384,stride=13;int[]keys=new int[size],targets=new int[size];boolean[]valid=new boolean[size];float[]values=new float[size*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
 for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t;
 int hash=c*0x9e3779b9;hash^=hash>>>16;int at=hash&(size-1),off=at*stride;
 float lift,m,rose,deep,neutral,sage,cool,dark,jitA,jitB,first,whiteCost,baseFactor;
 // Memoise only exact per-colour terms; spatial masks, threshold and diffusion remain local.
 if(valid[at]&&keys[at]==c){t=targets[at];lift=values[off];m=values[off+1];rose=values[off+2];deep=values[off+3];neutral=values[off+4];sage=values[off+5];cool=values[off+6];dark=values[off+7];jitA=values[off+8];jitB=values[off+9];first=values[off+10];whiteCost=values[off+11];baseFactor=values[off+12];}
 else {
 t=ideal.mapped(target(c));
 float sh=ramp((95-yy)/50f);lift=liftS*ramp((yy-8)/22f)*ramp((100-yy)/35f);
 m=rainBlueMask(c)*blueS;rose=rainRoseMask(c)*.25f;float warm=rainWarmMask(c)*.4f;
 if(m>0)t=rainBlueTarget(t,c,pal,m,.1f,0f);if(rose>0)t=rainRoseTarget(t,c,pal,rose);if(warm>0)t=rainWarmTarget(t,c,pal,warm,6f);
 deep=duskBlueMask(c)*ramp((110-yy)/45f)*.65f;if(deep>0)t=duskBlueTarget(t,c,pal,deep,10f);
 neutral=IdealNeutralPigment.mask(c)*neutralS;sage=stormSageMask(c)*.3f;if(sage>0)t=stormSageTarget(t,c,pal,sage);
 if(neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutral);
 // Dark, weakly chromatic blue-black material needs a local tonal ray
 // so shadow fold contrast survives without bright or warm pigment dots.
 float ray=.55f*ramp((34-Cartoon.spread(r,g,b))/28f)*ramp((b-r+5)/12f)*ramp((90-yy)/30f)*ramp((yy-12)/25f);
 if(ray>0)t=duskBlueTarget(t,c,pal,ray,0);
 cool=Math.max(ramp((20-Cartoon.spread(r,g,b))/18f),ramp((b-r+4)/14f)*ramp((g-r+7)/15f))*ramp((130-yy)/35f);
 dark=darkDuskCoatMask(c)*.9f;jitA=ramp((yy-12)/25f);jitB=ramp((246-yy)/35f);
 first=1-retain*sh;whiteCost=white*ramp((126-yy)/38f);baseFactor=Math.max(.85f*Math.max(Math.max(Math.max(m,deep),rose),.45f*neutral),.8f*dark);
 keys[at]=c;targets[at]=t;valid[at]=true;values[off]=lift;values[off+1]=m;values[off+2]=rose;values[off+3]=deep;values[off+4]=neutral;values[off+5]=sage;values[off+6]=cool;values[off+7]=dark;values[off+8]=jitA;values[off+9]=jitB;values[off+10]=first;values[off+11]=whiteCost;values[off+12]=baseFactor;
 }
 int g1=x>0&&x<w-1?Cartoon.distance(pixels[i-1],pixels[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(pixels[i-w],pixels[i+w]):0,lg=255;
 if(x>=radius&&x<w-radius&&y>=radius&&y<h-radius)lg=Math.max(Math.max(Cartoon.distance(c,pixels[i-radius]),Cartoon.distance(c,pixels[i+radius])),Math.max(Cartoon.distance(c,pixels[i-radius*w]),Cartoon.distance(c,pixels[i+radius*w])));
 float flat=ramp((65-Math.max(g1,g2))/55f),local=ramp((35-lg)/31f),jit=jitterS*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*jitA*jitB;
 for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]+(k==0?lift:0)));float axis=yy<110?pal[4][k]-pal[0][k]:pal[1][k]-pal[4][k];rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*axis));key=(key<<6)|((int)rgb[k]>>2);}
 int ink=IdealTone.protectWhite(protectRain(ideal.choose(key),c,rgb,pal,m,rose,65000f),yy,rgb,pal,16);
 ink=IdealNeutralPigment.choose(ink,c,rgb,pal,neutral);if(sage>0)ink=protectStormSage(ink,rgb,pal,sage);
 ink=IdealTone.protectWhite(protectDarkDuskCoat(ink,c,rgb,pal,dark),yy,rgb,pal,16);
 if((cool>0&&(ink==2||ink==3||ink==5))||(ink==1&&yy<128)){
  float best=Float.MAX_VALUE;int pick=ink;
  for(int k=0;k<6;k++){if(k==1&&yy<68)continue;float cost=IdealCoolShadowInk.distance(rgb,pal[k])+cool*(k==2?yellow:k==3?red:k==5?green:0)+(k==1?whiteCost:0);if(cost<best){best=cost;pick=k;}}
  ink=pick;
 }
 raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
 float base=baseFactor*ramp((35-Math.max(g1,g2))/30f),f=Math.max(base,compactS*flat);
 for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-f);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1-.1f*dark);}
 if(f>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*f;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1-.1f*dark);}
 }float[]a=row;row=next;next=a;Arrays.fill(next,0);}
 for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }
}
