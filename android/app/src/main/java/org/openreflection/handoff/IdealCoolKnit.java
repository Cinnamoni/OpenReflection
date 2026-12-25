// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Blue-dominant material with cool violet shadows, rose accents and
 * softly illuminated near-neutral detail. Adapt existing independent
 * Ideal pigment rays per local source color; never use image identity. */
final class IdealCoolKnit {
 private IdealCoolKnit(){}
 static boolean accepts(int[] pixels,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,coolDark=0,rose=0,violet=0,red=0,gold=0,green=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int c=pixels[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(l<100&&b-r>8&&b-g>3)coolDark++;
   if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
   if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
   if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;if(g-r>8&&g-b>12&&l>40)green++;
  }}
  if(n==0||100L*dark<8L*n||100L*dark>38L*n||100L*deep>=12L*n||100L*bright<2L*n||100L*bright>25L*n
    ||100L*muted<30L*n||100L*muted>85L*n||100L*blue<40L*n||100L*blue>80L*n
    ||100L*cyan<10L*n||100L*cyan>48L*n||100L*coolDark<14L*n||100L*rose<5L*n||100L*rose>35L*n
    ||100L*violet<5L*n||100L*violet>35L*n||100L*red>=15L*n||100L*gold>=5L*n||100L*green>=5L*n)return false;
  int flat=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
    int i=y*w+x,c=pixels[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);if(l<=45||l>=240)continue;
    int gap=0;for(int j=0;j<4;j++){int v=pixels[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];gap=Math.max(gap,Math.max(Math.abs(r-(v>>16&255)),Math.max(Math.abs(g-(v>>8&255)),Math.abs(b-(v&255)))));}
    if(gap<10)flat++;
  }}
  return 100L*flat>=25L*n;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static float darkMask(int c){int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);float cool=ramp((b-r+6)/18f),neu=ramp((30-Cartoon.spread(r,g,b))/20f);return Math.max(cool,neu)*ramp((132-y)/45f);}
 static int darkGuard(int ink,int c,float[]rgb,int[][]pal,float m){
  if(m<=0||(ink!=2&&ink!=5))return ink;
  int y=Quality.luma(c);float best=Float.MAX_VALUE;int chosen=ink;
  for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+m*(k==2?26000:k==5?18000:k==1?18000*ramp((115-y)/45f):k==3?3000:0);if(d<best){best=d;chosen=k;}}
  return chosen;
 }
 static byte[] raster(int[]p,Panel ideal){return raster(p,ideal,false);}
 static byte[] raster(int[]p,Panel ideal,boolean vivid){return raster(p,ideal,vivid,false,0,false,0f);}
 static byte[] watercolorRaster(int[]p,Panel ideal){return raster(p,ideal,true,true,0,false,0f);}
 static byte[] paleVividRaster(int[]p,Panel ideal,int route){return raster(p,ideal,true,false,route,false,0f);}
 /** Blue/white shoulder with less opposing red ink in genuinely saturated
  * source blues. Violet retains a continuous, source-referred red component. */
 static int paleBlueRay(int t,int c,int[][]pal,float m,int route){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),h=Math.max(-.6f,Math.min(2.5f,(r-g)/Math.max(1,b-g)));
  float red=Math.max(0,Math.min(.65f,(24+40*h)/(136+40*h)));
  float vividBlue=ramp((b-r-20)/50f)*ramp((b-g-15)/45f)*ramp((y-45)/45f)*ramp((245-y)/40f);
  float vividViolet=ramp((b-g-25)/45f)*ramp((b-r+10)/40f)*ramp((y-60)/40f)*ramp((240-y)/40f);
  red*=1-(route==1?.6f:.9f)*Math.max(vividBlue,vividViolet*.65f);
  float blue=1-red,ly=86f+2f*red;
  float sat=ramp((b-r-15)/45f)*ramp((b-g-10)/35f)*ramp((240-y)/40f)*ramp((y-65)/50f);
  float yy=y-(route==1?0f:2f)*sat;
  float wh=Math.max(0,Math.min(1,(yy-ly)/136f)),bk=Math.max(0,Math.min(1,(ly-yy)/38f));
  int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,v=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(red*pal[3][k]+blue*pal[4][k]);z=(z<<8)|Render.clip(Math.round(u+(v-u)*m));}
  return z|0xff000000;
 }
 /** Small per-render cache of source-only target and masks. No diffusion
  * state, palette decision or accumulated error is cached. Exact RGB keys,
  * a validity bit and render-local ownership bound memory and avoid aliases. */
 private static final class PaleSourceCache{
  private static final int SIZE=16384,STRIDE=10;
  private final int[]keys=new int[SIZE],targets=new int[SIZE];
  private final boolean[]valid=new boolean[SIZE];
  private final float[]values=new float[SIZE*STRIDE];
  int index(int c,Panel ideal,int[][]pal,int route){
   int hash=c*0x9e3779b9;hash^=hash>>>16;int slot=hash&(SIZE-1);
   if(valid[slot]&&keys[slot]==c)return slot;
   int yy=Quality.luma(c),t=ideal.mapped(IdealLight.target(c));
   float m=IdealLight.coolLanternMask(c),warm=IdealLight.lanternWarmMask(c);
   if(m>0)t=paleBlueRay(t,c,pal,m,route);
   if(warm>0)t=IdealLight.lanternWarmTarget(t,c,pal,warm);
   float glint=IdealLight.warmGlintMask(c);if(glint>0)t=IdealLight.warmGlintTarget(t,c,pal,glint);if(glint>warm)warm=glint;
   float skin=IdealWarmToneInk.mask(c)*.8f,rose=IdealLight.rainRoseMask(c)*.15f,neutral=IdealNeutralPigment.mask(c)*.5f,dm=darkMask(c);
   if(skin>0)t=IdealWarmToneInk.target(t,c,pal,skin);
   if(rose>0)t=IdealLight.rainRoseTarget(t,c,pal,rose);
   float blush=IdealBrightMixed.rubyBlushMask(c)*.6f;if(blush>0)t=IdealBrightMixed.rubyTarget(t,c,pal,0,blush);
   if(neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutral);
   float vm=IdealHighKeyVivid.violet(c)*.7f,cm=IdealHighKeyVivid.cyan(c)*.6f;
   if(vm>0)t=paleBlueRay(t,c,pal,vm,route);
   if(cm>0)t=IdealLight.rainBlueTarget(t,c,pal,cm,.1f,0);
   float cool=ramp(((c&255)-(c>>16&255)-7)/24f)*ramp(((c&255)-(c>>8&255)-8)/20f)*ramp(((c>>8&255)-(c>>16&255)+8)/22f);
   float teal=route==3?ramp(((c>>8&255)-(c>>16&255)-8)/26f)*ramp(((c&255)-(c>>16&255)-10)/26f)*ramp((112-yy)/28f):0;
   int q=slot*STRIDE;values[q]=m;values[q+1]=warm;values[q+2]=skin;values[q+3]=rose;values[q+4]=neutral;values[q+5]=dm;values[q+6]=vm;values[q+7]=cm;values[q+8]=cool;values[q+9]=teal;
   targets[slot]=t;keys[slot]=c;valid[slot]=true;return slot;
  }
 }
 /** Muted warm/skin-toned palette with pale blue opposing material.
  * Deeply saturated gold and cyan-dominant material retain existing routes. */
 static int softPortraitRoute(int[]p,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,skin=0,blush=0,cyan=0,blue=0,green=0,red=0,gold=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
   if(r-g>14&&r-g<65&&g-b>-12&&g-b<25&&l>90&&l<236)blush++;
   if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>8&&g-b>12&&l>40)green++;
   if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
  }}
  if(n==0||100L*dark>12L*n||100L*bright<30L*n||100L*bright>75L*n||100L*muted<45L*n
      ||(100L*skin<15L*n&&(100L*muted<80L*n||100L*skin<10L*n))||100L*blush<10L*n
      ||100L*cyan<3L*n||100L*cyan>20L*n||100L*blue<5L*n||100L*blue>35L*n
      ||100L*green>=8L*n||100L*red<5L*n||100L*red>22L*n||100L*gold>15L*n)return 0;
  int texture=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int i=y*w+x,c=p[i],l=Quality.luma(c);if(l<=25||l>=240)continue;
   int gap=0;for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,p[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));
   if(gap>25)texture++;
  }}
  return 100L*texture<20L*n?0:100L*muted>=75L*n?2:1;
 }
 static boolean acceptsSoftPortrait(int[]p,int w,int h){return softPortraitRoute(p,w,h)>0;}
 static byte[] softPortraitRaster(int[]p,Panel ideal){int w=FrameTools.width(p);return softPortraitRaster(p,ideal,softPortraitRoute(p,w,p.length/w));}
 static byte[] softPortraitRaster(int[]p,Panel ideal,int route){return raster(p,ideal,true,false,0,true,route==2?.15f:0f);}
 private static byte[] raster(int[]p,Panel ideal,boolean vivid,boolean watercolor,int paleVivid,boolean softPortrait,float softJitter){
  final float skinS=softPortrait?.9f:watercolor?.75f:vivid?.8f:.6f,darkS=1,roseS=.15f,neutralS=softPortrait?1.1f:watercolor?1f:.5f,compactS=(softPortrait||watercolor)?1f:.8f,blueS=1;
  int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];int[][]pal=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
  int[]fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
  PaleSourceCache cache=paleVivid>0?new PaleSourceCache():null;
  float[]pure=softJitter>0?new float[3]:null;int radius=Math.max(2,Math.round(w*8/1200f));
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),key=0,t;
   float m,warm,skin,rose,neutral,dm,vm,cm,gr=0,cool=0,teal=0;
   if(cache!=null){
     int slot=cache.index(c,ideal,pal,paleVivid),n=slot*PaleSourceCache.STRIDE;float[]v=cache.values;
     t=cache.targets[slot];m=v[n];warm=v[n+1];skin=v[n+2];rose=v[n+3];neutral=v[n+4];dm=v[n+5];vm=v[n+6];cm=v[n+7];cool=v[n+8];teal=v[n+9];
   }else{
   t=ideal.mapped(IdealLight.target(c));
   m=IdealLight.coolLanternMask(c);warm=IdealLight.lanternWarmMask(c);
   if(m>0)t=IdealLight.coolLanternTarget(t,c,pal,m*blueS);
   if(warm>0)t=IdealLight.lanternWarmTarget(t,c,pal,warm);
   float glint=IdealLight.warmGlintMask(c);if(glint>0)t=IdealLight.warmGlintTarget(t,c,pal,glint);if(glint>warm)warm=glint;
   skin=IdealWarmToneInk.mask(c)*skinS;rose=IdealLight.rainRoseMask(c)*roseS;neutral=IdealNeutralPigment.mask(c)*neutralS;dm=darkMask(c)*darkS;
   if(skin>0)t=IdealWarmToneInk.target(t,c,pal,skin);
   if(rose>0)t=IdealLight.rainRoseTarget(t,c,pal,rose);
   if(neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutral);
   vm=vivid?IdealHighKeyVivid.violet(c)*.7f:0;cm=vivid?IdealHighKeyVivid.cyan(c)*.6f:0;
   if(vm>0)t=IdealLight.coolLanternTarget(t,c,pal,vm);
   if(cm>0)t=IdealLight.rainBlueTarget(t,c,pal,cm,.1f,0);
   gr=(softPortrait||watercolor)?IdealLight.clearGreenMask(c)*(softPortrait?.3f:.5f):0;if(gr>0)t=IdealLight.clearGreenTarget(t,c,pal,gr,5,0.1f);
   float warmRay=(softPortrait||watercolor)?IdealLight.rainWarmMask(c)*(softPortrait?.1f:.2f):0;if(warmRay>0)t=IdealLight.rainWarmTarget(t,c,pal,warmRay,3);
   }
   float jitter=0;int pigment=4;
   if(softJitter>0){
    // Near-neutral dominant scenes expose long, smooth source areas.
    // Perturb only their threshold; keep the original accumulated error.
    int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
    int longGap=255;if(x>=radius&&x<w-radius&&y>=radius&&y<h-radius)longGap=Math.max(Math.max(Cartoon.distance(c,p[i-radius]),Cartoon.distance(c,p[i+radius])),Math.max(Cartoon.distance(c,p[i-radius*w]),Cartoon.distance(c,p[i+radius*w])));
    int hash=x*0x9e3779b9+y*0x85ebca6b;hash=(hash^(hash>>>16))*0x7feb352d;hash=(hash^(hash>>>15))*0x846ca68b;hash^=hash>>>16;
    jitter=softJitter*((hash&65535)/32767.5f-1)*ramp((17-longGap)/15f)*ramp((20-gap)/17f)*ramp((yy-30)/30f)*ramp((245-yy)/30f);
    pigment=(c>>16&255)>(c&255)+8?3:4;
   }
   for(int k=0;k<3;k++){
    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
    if(softJitter>0){pure[k]=rgb[k];float axis=yy<105?pal[pigment][k]-pal[0][k]:pal[1][k]-pal[pigment][k];rgb[k]=Math.max(0,Math.min(255,rgb[k]+jitter*axis));}
    key=key<<6|((int)rgb[k]>>2);
   }
   int ink=IdealTone.protectWhite(IdealLight.protectLantern(ideal.choose(key),c,rgb,pal,m,warm),yy,rgb,pal,16);
   if(skin>0)ink=IdealWarmToneInk.choose(ink,c,rgb,pal,skin);if(neutral>0)ink=IdealNeutralPigment.choose(ink,c,rgb,pal,neutral);
   if(dm>0)ink=IdealTone.protectWhite(darkGuard(ink,c,rgb,pal,dm),yy,rgb,pal,16);
   if(vm>0||cm>0)ink=IdealTone.protectWhite(IdealHighKeyVivid.guard(ink,c,rgb,pal,vm,cm,.1f),yy,rgb,pal,16);
   if(gr>0)ink=IdealTone.protectWhite(IdealLight.protectClearGrass(ink,c,rgb,pal,gr,16000),yy,rgb,pal,16);
   if(softPortrait){
      float cmask=ramp((Math.min(c>>8&255,c&255)-(c>>16&255)+8)/18f)*ramp((125-yy)/35f);
      if((ink==1&&yy<115)||(cmask>0&&(ink==2||ink==3||ink==5))){
       float best=Float.MAX_VALUE;int chosen=ink;
       for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==1?85000f*ramp((115-yy)/35f):k==2?65000f*cmask:k==3?65000f*.55f*cmask:k==5?100000f*cmask*ramp(((c&255)-(c>>8&255)+8)/22f):0);if(d<best){best=d;chosen=k;}}
       ink=IdealTone.protectWhite(chosen,yy,rgb,pal,16);
      }
      if(yy<105&&ink==2){
       float nn=ramp((30-Cartoon.spread(c>>16&255,c>>8&255,c&255))/20f)*ramp((105-yy)/30f);
       if(nn>0){float best=Float.MAX_VALUE;int pick=ink;for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+60000f*nn*(k==2?1:k==5?.6f:k==1?.7f:0);if(d<best){best=d;pick=k;}}ink=IdealTone.protectWhite(pick,yy,rgb,pal,16);}
      }
      if(yy>100)ink=IdealNeutralPigment.choose(ink,c,rgb,pal,neutral*1.3f);
      ink=IdealWarmToneInk.choose(ink,c,rgb,pal,skin*1.2f);
   }else if(watercolor){
      float cmask=ramp((Math.min(c>>8&255,c&255)-(c>>16&255)+8)/18f)*ramp((125-yy)/35f);
      if((ink==1&&yy<112)||(cmask>0&&(ink==2||ink==3))){
         float best=Float.MAX_VALUE;int chosen=ink;
         for(int k=0;k<6;k++){
            float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==1?65000f*ramp((112-yy)/35f):k==2?45000f*cmask:k==3?24750f*cmask:k==5?6750f*cmask*ramp(((c&255)-(c>>8&255)+5)/22f):0);
            if(d<best){best=d;chosen=k;}
         }
         ink=IdealTone.protectWhite(chosen,yy,rgb,pal,16);
      }
   }
   if(paleVivid>0){
    if(cool>0&&(ink==2||ink==3||ink==5||ink==1&&yy<108)){
     float best=Float.MAX_VALUE;int pick=ink;
     for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+45000f*cool*(k==2?1:k==3?.8f:k==5?.65f:k==1?.5f*ramp((108-yy)/35f):0);if(d<best){best=d;pick=k;}}
     ink=IdealTone.protectWhite(pick,yy,rgb,pal,16);
    }
    if(paleVivid==3){
     if(teal>0&&ink==1){
      float best=Float.MAX_VALUE;int pick=ink;
      for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+100000f*teal*(k==1?1:k==2?.8f:k==3?.6f:k==5?.2f:0);if(d<best){best=d;pick=k;}}
      ink=IdealTone.protectWhite(pick,yy,rgb,pal,16);
     }
    }
   }
   if(softJitter>0)for(int k=0;k<3;k++)rgb[k]=pure[k];
   raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
   int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(p[i-w],p[i+w]);
   float f=paleVivid>0?Math.min(1,Math.max(.95f,Math.max(Math.max(Math.max(m,warm),Math.max(rose,dm*.5f)),Math.max(vm,cm)))*ramp((110-Math.max(g1,g2))/105f)):softPortrait?Math.min(1,Math.max(.85f,compactS*Math.max(Math.max(Math.max(m,warm),Math.max(rose,dm*.5f)),Math.max(Math.max(vm,cm),gr)))*ramp((100-Math.max(g1,g2))/95f)):watercolor?Math.min(1,Math.max(.75f,compactS*Math.max(Math.max(Math.max(m,warm),Math.max(rose,dm*.5f)),Math.max(Math.max(vm,cm),gr)))*ramp((90-Math.max(g1,g2))/85f)):compactS*Math.max(Math.max(Math.max(m,warm),Math.max(rose,dm*.5f)),Math.max(vm,cm))*ramp((35-Math.max(g1,g2))/30f);
   for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale*(k==0?1:1-.08f*dm);}
   if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale*(k==0?1:1-.08f*dm);}
  }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
  for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];
  return raw;
 }
}
