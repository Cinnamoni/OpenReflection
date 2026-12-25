// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Muted, neutral-rich layered material and pale formal illustrations.
 * Local paper-neutral spectral mixture and bounded source luma lift
 * reveal grey cloth folds without reinstating dark paper-white dots.
 * Warm/gold accents and cool-tinted strands retain separate targets.
 * The complementary mixed-light route also uses a stronger cool-yellow
 * constraint, bounded shadow lift and neutral mixture for blue/rose scenes. */
final class IdealTailoredNeutral {
 private IdealTailoredNeutral(){}
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static int route(int[]p,int w,int h){
 int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,neutral=0,muted=0,skin=0,gold=0,red=0,blue=0,cyan=0,violet=0,green=0,texture=0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
 int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
 if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(span<12)neutral++;if(span<38)muted++;
 if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;if(r-g>7&&g-b>17&&l>100)gold++;
 if(r-g>32&&r-b>35&&l>48)red++;if(b-r>20&&b-g>12&&l>35)blue++;
 if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
 if(g-r>8&&g-b>12&&l>40)green++;
 }}
 if(n==0)return 0;
 boolean pale=100L*dark<=5L*n&&100L*deep<=3L*n&&band(bright,n,40,60)&&band(neutral,n,35,60)&&band(muted,n,80,96)&&band(skin,n,8,22)&&band(gold,n,5,15)&&band(red,n,5,18)&&100L*blue<=3L*n&&100L*cyan<=3L*n&&100L*violet<=3L*n&&100L*green<=3L*n;
 if(pale)return 2;
 boolean complementary=band(dark,n,20,40)&&band(deep,n,8,24)&&band(bright,n,9,32)&&band(neutral,n,3,20)&&band(muted,n,34,62)&&band(skin,n,8,28)&&band(red,n,16,40)&&band(blue,n,5,35)&&band(cyan,n,7,28)&&100L*green<=4L*n&&100L*gold<=30L*n;
 if(complementary)return 100L*bright>27L*n?4:3;
 boolean formal=band(dark,n,20,45)&&band(deep,n,4,25)&&band(bright,n,12,35)&&band(neutral,n,18,45)&&band(muted,n,58,85)&&band(skin,n,8,30)&&band(gold,n,4,28)&&band(red,n,3,25)&&100L*blue<=10L*n&&100L*cyan<=12L*n&&100L*violet<=18L*n&&100L*green<=5L*n;
 if(!formal)return 0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){int i=y*w+x,c=p[i],l=Quality.luma(c),gap=Math.max(Math.max(Cartoon.distance(c,p[i-step]),Cartoon.distance(c,p[i+step])),Math.max(Cartoon.distance(c,p[i-step*w]),Cartoon.distance(c,p[i+step*w])));if(gap>25&&l>25&&l<240)texture++;}}
 return 100L*texture>=25L*n?1:0;
 }
 static boolean band(int c,int n,int lo,int hi){return 100L*c>=1L*lo*n&&100L*c<=1L*hi*n;}
 static byte[] raster(int[]p,Panel ideal,int route){
 final boolean mixed=route>=3;
 final float goldS=mixed?.14f:.12f,redPen=mixed?450000:130000,yellowPen=route==4?700000:route==3?1200000:400000,warmPen=mixed?17000:15000,compact=mixed?.75f:.85f,jitter=mixed?.18f:.24f,violetS=mixed?.2f:0,whitePen=mixed?110000:100000,skinPen=mixed?18000:20000,greenPen=mixed?14000:15000,blueS=1,liftS=route==4?8:route==3?5:10,roseS=mixed?.12f:.25f,warmS=mixed?.12f:.1f,neutralS=mixed?.55f:.9f,neutralLift=mixed?8:route==2?26:32;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
 final int rad=Math.max(2,Math.round(w*8/1200f)),size=16384,stride=11;
 int[] keys=new int[size],targets=new int[size];boolean[] valid=new boolean[size];float[] values=new float[size*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t;
 int hash=c*0x9e3779b9;hash^=hash>>>16;int at=hash&(size-1),off=at*stride;
 float gold,cool,warm,skin,wj,localA,localB,jitA,jitB,first,whiteCost;
 // Exact source-only memo for the spectral mixture; spatial grain and residual remain uncached.
 if(valid[at]&&keys[at]==c){t=targets[at];gold=values[off];cool=values[off+1];warm=values[off+2];skin=values[off+3];wj=values[off+4];localA=values[off+5];localB=values[off+6];jitA=values[off+7];jitB=values[off+8];first=values[off+9];whiteCost=values[off+10];}
 else {
 t=ideal.mapped(IdealLight.target(c));
 gold=ramp((g-b-8)/27f)*ramp((r-g-3)/15f)*ramp((120-(r-g))/48f)*ramp((yy-65)/45f)*ramp((254-yy)/25f);
 float water=ramp((g-r-4)/20f)*ramp((b-r-4)/22f)*ramp((b-g+18)/24f)*ramp((yy-35)/35f)*ramp((230-yy)/35f);
 float f=goldS*gold,f2=.16f*water;int u=t>>8&255,v=t&255;
 float lift=liftS*ramp((yy-8)/22f)*ramp((100-yy)/35f);
 t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+lift+8*(gold+water))),Render.clip(Math.round(u+(pal[2][1]-u)*f+(pal[4][1]-u)*f2)),Render.clip(Math.round(v+(pal[2][2]-v)*f+(pal[4][2]-v)*f2)));
 float blueMask=IdealLight.duskBlueMask(c)*ramp((150-yy)/45f)*blueS;if(blueMask>0)t=IdealLight.duskBlueTarget(t,c,pal,blueMask,10f);
 float rose=IdealLight.rainRoseMask(c)*roseS;if(rose>0)t=IdealLight.rainRoseTarget(t,c,pal,rose);float wt=IdealLight.rainWarmMask(c)*warmS;if(wt>0)t=IdealLight.rainWarmTarget(t,c,pal,wt,4);
 float neutral=ramp((26-Cartoon.spread(r,g,b))/20f)*ramp((yy-38)/32f);if(neutral>0){t=IdealPaperMix.target(t,c,pal,neutral,neutralS);t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+neutralLift*neutral*ramp((155-yy)/55f))),t>>8&255,t&255);}
 float violet=IdealBrightMixed.festivalVioletMask(c)*violetS;
 if(violet>0)t=IdealPrismaticMaterial.lavenderTarget(t,c,pal,violet,.08f);
 cool=ramp((b-r+3)/15f)*ramp((g-r+5)/11f)*ramp((130-yy)/30f);warm=ramp((r-b-7)/18f)*ramp((g-b-2)/16f)*ramp((125-yy)/35f);skin=IdealWarmToneInk.mask(c);
 wj=ramp((r-b+4)/25f);localA=ramp((b-r+12)/25f);localB=ramp((142-yy)/48f);jitA=ramp((yy-12)/25f);jitB=ramp((248-yy)/25f);first=1-.22f*ramp((95-yy)/50f);whiteCost=whitePen*ramp((114-yy)/30f);
 keys[at]=c;targets[at]=t;valid[at]=true;values[off]=gold;values[off+1]=cool;values[off+2]=warm;values[off+3]=skin;values[off+4]=wj;values[off+5]=localA;values[off+6]=localB;values[off+7]=jitA;values[off+8]=jitB;values[off+9]=first;values[off+10]=whiteCost;
 }
 int g1=x>0&&x<w-1?Cartoon.distance(p[i-1],p[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(p[i-w],p[i+w]):0;
 int lg=255;if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
 float flat=ramp((65-Math.max(g1,g2))/55f),local=ramp((24-lg)/20f)*localA*localB,jit=jitter*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*jitA*jitB;
 for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));float pigment=pal[4][k]+wj*(pal[3][k]-pal[4][k]);pigment+=gold*(pal[2][k]-pigment);float axis=yy<115?pigment-pal[0][k]:pal[1][k]-pigment;rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*axis));key=key<<6|((int)rgb[k]>>2);}
 int ink=ideal.choose(key);float least=Float.MAX_VALUE;
 if((ink==1&&yy<125)||(cool>0&&(ink==2||ink==3||ink==5))||((warm>0||skin>0)&&(ink==4||ink==5))){int pick=ink;for(int k=0;k<6;k++){if(k==1&&yy<68)continue;
 float cost=IdealCoolShadowInk.distance(rgb,pal[k])+cool*(k==2?yellowPen:k==3?redPen:k==5?greenPen:0)+warm*(k==4?warmPen:k==5?warmPen*.7f:0)+skin*(k==4?skinPen:k==5?skinPen*1.5f:0)+(k==1?whiteCost:0);
 if(cost<least){least=cost;pick=k;}}ink=pick;}
 raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));float m=compact*flat;
 for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-m);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1);}
 if(m>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*m;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1);}
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }
}
