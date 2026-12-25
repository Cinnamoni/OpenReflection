// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import static org.openreflection.handoff.IdealLight.*;

/** Warm diffuse illumination with complementary cool shadows. Source-local
 * warm and cool spectral targets keep shallow shadows and skin distinct;
 * original residual transport and local grain preserve texture. */
final class IdealDiffuseWarm {
 private IdealDiffuseWarm(){}
 static boolean accepts(int[]p,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,neutral=0,warmDark=0,blue=0,cyan=0,violet=0,green=0,gold=0,red=0,flat=0,texture=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
   if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(span<38)muted++;if(span<12)neutral++;
   if(l<105&&r-b>9&&g-b>3)warmDark++;if(b-r>20&&b-g>12&&l>35)blue++;
   if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
   if(g-r>8&&g-b>12&&l>40)green++;if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;
  }}
  if(n==0||100L*dark<15L*n||100L*dark>46L*n||100L*deep>6L*n||100L*bright>8L*n||100L*muted<45L*n||100L*muted>90L*n
    ||100L*neutral<10L*n||100L*neutral>45L*n||100L*warmDark<25L*n||100L*blue>12L*n||100L*cyan>20L*n||100L*violet>4L*n
    ||100L*green>6L*n||100L*gold<6L*n||100L*gold>30L*n||100L*red<3L*n||100L*red>35L*n)return false;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
    int i=y*w+x,c=p[i],l=Quality.luma(c),gap=Math.max(Math.max(Cartoon.distance(c,p[i-step]),Cartoon.distance(c,p[i+step])),Math.max(Cartoon.distance(c,p[i-step*w]),Cartoon.distance(c,p[i+step*w])));
    if(gap>25&&l>25&&l<240)texture++;if(gap<10&&l>45&&l<240)flat++;
  }}
  return 100L*flat>=45L*n&&100L*flat<=80L*n&&100L*texture>=5L*n&&100L*texture<=25L*n;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static int mixWarmDark(int t,int c,int[][]pal,float f){int y=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;float gold=ramp((g-b-3)/18f),red=1-gold,ly=gold*155+red*85;float black=Math.max(0,Math.min(1,(ly-y)/Math.max(1,ly-48)));int z=0;for(int k=0;k<3;k++){float v=t>>(16-8*k)&255,m=black*pal[0][k]+(1-black)*(gold*pal[2][k]+red*pal[3][k]);z=z<<8|Render.clip(Math.round(v+(m-v)*f));}return z|0xff000000;}
 static byte[] raster(int[]p,Panel ideal){
 final float blueS=.75f,lift=3,compactS=.75f,floor=.4f,spread=65,jitter=.08f,yellow=60000,warm=22000,white=110000,green=35000,skinS=0,warmS=0,skinPen=9000,coolTarget=.5f,neutralTarget=.3f,warmTarget=.35f,redPen=180000;
 int w=FrameTools.width(p),h=p.length/w,rad=Math.max(2,Math.round(w*8/1200f));byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);
 int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t=ideal.mapped(target(c));
  float m=mixedSnowBlueMask(c)*blueS;if(m>0)t=mixedSnowBlueTarget(t,c,pal,m);
  float cg=ramp((b-r+4)/14f)*ramp((g-r+7)/15f)*ramp((135-yy)/35f),ng=ramp((22-Cartoon.spread(r,g,b))/17f)*ramp((120-yy)/40f);
  if(cg>0&&coolTarget>0)t=mixedSnowBlueTarget(t,c,pal,cg*coolTarget);
  if(ng>0&&neutralTarget>0)t=IdealPaperMix.target(t,c,pal,ng,neutralTarget);
  float wg0=ramp((r-b-6)/22f)*ramp((g-b-1)/16f)*ramp((130-yy)/45f);
  if(wg0>0&&warmTarget>0)t=mixWarmDark(t,c,pal,wg0*warmTarget);
  float skin=IdealWarmToneInk.mask(c)*skinS;if(skin>0)t=IdealWarmToneInk.target(t,c,pal,skin);
  float wm=rainWarmMask(c)*warmS;if(wm>0)t=rainWarmTarget(t,c,pal,wm,3);
  float dark=darkDuskCoatMask(c)*ramp((b-r+5)/15f),f1=ramp((95-yy)/50f)*(1-m),l=lift*ramp((yy-8)/22f)*ramp((100-yy)/35f)*(1-m);
  int g1=0,g2=0,lg=255;if(x>0&&x<w-1)g1=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(p[i-w],p[i+w]);if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
  float flat=ramp((spread-Math.max(g1,g2))/Math.max(1,spread-10)),local=.12f+.88f*ramp((30-lg)/26f),jit=jitter*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*ramp((yy-10)/30f)*ramp((246-yy)/30f);
  float wg=ramp((r-b-6)/22f)*ramp((g-b-1)/16f),wd=wg*ramp((115-yy)/35f),cd=ramp((b-r+4)/14f)*ramp((g-r+7)/15f)*ramp((135-yy)/35f);
  for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));if(k==0)pure[k]=Math.max(0,Math.min(255,pure[k]+l));float pigment=pal[4][k]+wg*(pal[2][k]-pal[4][k]);float axis=yy<110?pigment-pal[0][k]:pal[1][k]-pigment;rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*axis));key=key<<6|((int)rgb[k]>>2);}
  int ink=IdealTone.protectWhite(mixedSnowProtect(ideal.choose(key),c,rgb,pal,m,55000f),yy,rgb,pal,16);ink=IdealTone.protectWhite(protectDarkDuskCoat(ink,c,rgb,pal,dark),yy,rgb,pal,16);
  if(skin>0)ink=IdealWarmToneInk.choose(ink,c,rgb,pal,skin);
  float skinGuard=IdealWarmToneInk.mask(c)*skinPen;
  if((ink==1&&yy<112)||(cd>0&&(ink==2||ink==3||ink==5))||((wd>0||skinGuard>0)&&(ink==4||ink==5))){
   float best=Float.MAX_VALUE;int pick=ink;
   for(int k=0;k<6;k++){if(k==1&&yy<=68)continue;float cost=IdealWarmToneInk.distance(rgb,pal[k])+cd*(k==2?yellow:k==3?redPen:k==5?green:0)+wd*(k==4?warm:k==5?.7f*warm:0)+skinGuard*(k==4?1:k==5?.6f:0)+(k==1?white*ramp((114-yy)/30f):0);if(cost<best){best=cost;pick=k;}}
   ink=pick;
  }
  raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
  float f=Math.min(1,Math.max(floor,Math.max(compactS*m,.35f*dark))*flat),first=1-.22f*f1;
  for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*scale*(k==0?first:1);}
  if(f>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=co[j+2]/4f*f;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*scale*(k==0?first:1);}
 }float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }

}
