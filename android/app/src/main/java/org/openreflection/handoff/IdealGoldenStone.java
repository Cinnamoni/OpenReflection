// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Warm painterly daylight with yellow-orange illumination and relatively
 * muted neutral stone. Local gold, warm-shadow and neutral spectral targets
 * distinguish bright leaves and sunlight from brown walls and cool stone.
 * Joint ink constraints and source-only grain preserve texture and edges. */
final class IdealGoldenStone {
 private IdealGoldenStone(){}
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static boolean accepts(int[]p,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,gold=0,red=0,warmDark=0,blue=0,cyan=0,green=0,texture=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(l<105&&r-b>9&&g-b>3)warmDark++;
   if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(g-r>8&&g-b>12&&l>40)green++;
  }}
  if(n==0||100L*blue>5L*n||100L*cyan>5L*n||100L*green>5L*n)return false;
  boolean sunlit=100L*dark<=22L*n&&100L*deep<=6L*n&&band(bright,n,10,36)&&band(gold,n,25,65)&&band(red,n,35,60)&&100L*warmDark>=22L*n&&band(muted,n,15,55);
  // Golden architecture in deeper, indirect light retains warm stone.
  boolean architecture=band(dark,n,15,25)&&band(bright,n,5,15)&&band(gold,n,45,65)&&band(red,n,20,35)&&band(warmDark,n,35,55)&&band(muted,n,8,25);
  if(architecture)return true;if(!sunlit)return false;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){int i=y*w+x,c=p[i],l=Quality.luma(c),gap=Math.max(Math.max(Cartoon.distance(c,p[i-step]),Cartoon.distance(c,p[i+step])),Math.max(Cartoon.distance(c,p[i-step*w]),Cartoon.distance(c,p[i+step*w])));if(gap>25&&l>25&&l<240)texture++;}}
  return band(texture,n,15,65);
 }
 static boolean band(int c,int n,int lo,int hi){return 100L*c>=1L*lo*n&&100L*c<=1L*hi*n;}
 static byte[] raster(int[]p,Panel ideal){return raster(p,ideal,35000,.2f,.4f,6,.85f,1);}
 static byte[] refined(int[]p,Panel ideal){return IdealWarmArmorProof.select(p,q->raster(q,ideal),(q,b)->raster(q,ideal,35000+7000*ramp((IdealWarmArmorProof.warmBlueFraction(q,b)-.01f)/.02f),.28f,.30f,4,.85f,1));}
 private static byte[] raster(int[]p,Panel ideal,float warmPen,float stoneWarm,float brightGold,float liftS,float compact,float blueS){
 final float goldS=.20f,redPen=150000,yellowPen=400000,jitter=.24f,violetS=0,whitePen=100000,skinPen=40000,greenPen=50000,roseS=.25f,warmS=.1f,neutralS=.35f,goldWhite=0,neutralGuard=.05f;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
 final int rad=Math.max(2,Math.round(w*8/1200f)),size=16384,stride=12;
 int[] keys=new int[size],targets=new int[size];boolean[] valid=new boolean[size];float[] values=new float[size*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t;
 int hash=c*0x9e3779b9;hash^=hash>>>16;int at=hash&(size-1),off=at*stride;
 float gold,cool,warm,skin,wj,localA,localB,jitA,jitB,first,whiteCost,gg;
 // Exact source-referred target cache; never memoize spatial context.
 if(valid[at]&&keys[at]==c){t=targets[at];gold=values[off];cool=values[off+1];warm=values[off+2];skin=values[off+3];wj=values[off+4];localA=values[off+5];localB=values[off+6];jitA=values[off+7];jitB=values[off+8];first=values[off+9];whiteCost=values[off+10];gg=values[off+11];}
 else {
 t=ideal.mapped(IdealLight.target(c));
 gold=ramp((g-b-8)/27f)*ramp((r-g-3)/15f)*ramp((120-(r-g))/48f)*ramp((yy-65)/45f)*ramp((254-yy)/25f);
 float water=ramp((g-r-4)/20f)*ramp((b-r-4)/22f)*ramp((b-g+18)/24f)*ramp((yy-35)/35f)*ramp((230-yy)/35f);
 float f=goldS*gold,f2=.16f*water;int u=t>>8&255,v=t&255;
 float lift=liftS*ramp((yy-8)/22f)*ramp((100-yy)/35f);
 t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+lift+8*(gold+water))),Render.clip(Math.round(u+(pal[2][1]-u)*f+(pal[4][1]-u)*f2)),Render.clip(Math.round(v+(pal[2][2]-v)*f+(pal[4][2]-v)*f2)));
 float blueMask=IdealLight.duskBlueMask(c)*ramp((150-yy)/45f)*blueS;if(blueMask>0)t=IdealLight.duskBlueTarget(t,c,pal,blueMask,10f);
 float rose=IdealLight.rainRoseMask(c)*roseS;if(rose>0)t=IdealLight.rainRoseTarget(t,c,pal,rose);float wt=IdealLight.rainWarmMask(c)*warmS;if(wt>0)t=IdealLight.rainWarmTarget(t,c,pal,wt,4);
 float wd=ramp((r-b-5)/19f)*ramp((g-b-1)/18f)*ramp((135-yy)/45f)*stoneWarm;if(wd>0)t=IdealDiffuseWarm.mixWarmDark(t,c,pal,wd);float nt=ramp((28-Cartoon.spread(r,g,b))/24f)*ramp((185-yy)/60f);if(nt>0)t=IdealPaperMix.target(t,c,pal,nt,neutralS);
 gg=ramp((g-b-18)/55f)*ramp((r-g+10)/14f)*ramp((150-(r-g))/65f)*ramp((yy-100)/55f);
 if(gg>0)t=IdealLight.rainWarmTarget(t,c,pal,gg*brightGold,0);
 float violet=IdealBrightMixed.festivalVioletMask(c)*violetS;
 if(violet>0)t=IdealPrismaticMaterial.lavenderTarget(t,c,pal,violet,.08f);
 cool=Math.max(ramp((b-r+3)/15f)*ramp((g-r+5)/11f)*ramp((130-yy)/30f),neutralGuard*ramp((22-Cartoon.spread(r,g,b))/19f)*ramp((155-yy)/45f));warm=ramp((r-b-7)/18f)*ramp((g-b-2)/16f)*ramp((125-yy)/35f);skin=IdealWarmToneInk.mask(c);
 wj=ramp((r-b+4)/25f);localA=ramp((b-r+12)/25f);localB=ramp((142-yy)/48f);jitA=ramp((yy-12)/25f);jitB=ramp((248-yy)/25f);first=1-.22f*ramp((95-yy)/50f);whiteCost=whitePen*ramp((114-yy)/30f)+goldWhite*gg;
 keys[at]=c;targets[at]=t;valid[at]=true;values[off]=gold;values[off+1]=cool;values[off+2]=warm;values[off+3]=skin;values[off+4]=wj;values[off+5]=localA;values[off+6]=localB;values[off+7]=jitA;values[off+8]=jitB;values[off+9]=first;values[off+10]=whiteCost;values[off+11]=gg;
 }
 int g1=x>0&&x<w-1?Cartoon.distance(p[i-1],p[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(p[i-w],p[i+w]):0;
 int lg=255;if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
 float flat=ramp((65-Math.max(g1,g2))/55f),local=ramp((24-lg)/20f)*localA*localB,jit=jitter*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*jitA*jitB;
 for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));float pigment=pal[4][k]+wj*(pal[3][k]-pal[4][k]);pigment+=gold*(pal[2][k]-pigment);float axis=yy<115?pigment-pal[0][k]:pal[1][k]-pigment;rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*axis));key=key<<6|((int)rgb[k]>>2);}
 int ink=ideal.choose(key);float least=Float.MAX_VALUE;
 if((ink==1&&(yy<125||gg>0))||(cool>0&&(ink==2||ink==3||ink==5))||((warm>0||skin>0)&&(ink==4||ink==5))){int pick=ink;for(int k=0;k<6;k++){if(k==1&&yy<68)continue;
 float cost=IdealCoolShadowInk.distance(rgb,pal[k])+cool*(k==2?yellowPen:k==3?redPen:k==5?greenPen:0)+warm*(k==4?warmPen:k==5?warmPen*.7f:0)+skin*(k==4?skinPen:k==5?skinPen*1.5f:0)+(k==1?whiteCost:0);
 if(cost<least){least=cost;pick=k;}}ink=pick;}
 raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));float m=compact*flat;
 for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-m);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1);}
 if(m>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*m;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1);}
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }
}
