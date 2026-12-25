// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Golden and cyan energy separation for bright mixed-pigment artwork.
 * Preserve the Ideal LUT, true highlights and local edges. Compact
 * residual transport reduces coarse grain in smooth metal, skin and light. */
final class IdealBrightMixed{
 private IdealBrightMixed(){}
 static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,blue=0,gold=0,red=0,green=0,skin=0;
  for(int y=top+step;y<bottom-step;y+=step){
   FrameTools.checkpoint(y-top);
   for(int x=left+step;x<right-step;x+=step){
    int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
    if(l<65)dark++;
    if(l>185)bright++;
    if(Cartoon.spread(r,g,b)<38)muted++;
    if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
    if(b-r>20&&b-g>12&&l>35)blue++;
    if(r-g>7&&g-b>17&&l>100)gold++;
    if(r-g>32&&r-b>35&&l>48)red++;
    if(g-r>8&&g-b>12&&l>40)green++;
    if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
   }
  }
  if(n==0||100L*dark>18L*n||100L*bright<20L*n||100L*bright>65L*n||100L*muted<30L*n||100L*muted>75L*n
   ||100L*cyan<2L*n||100L*cyan>28L*n||100L*blue<6L*n||100L*gold<5L*n||100L*gold>28L*n
   ||100L*red<8L*n||100L*red>35L*n||100L*green>8L*n||100L*skin<5L*n)return false;
  int texture=0;
  for(int y=top+step;y<bottom-step;y+=step){
   FrameTools.checkpoint(y-top);
   for(int x=left+step;x<right-step;x+=step){
    int i=y*w+x,c=src[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
    if(l<=25||l>=240)continue;
    int gap=0;
    for(int j=0;j<4;j++){
     int z=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
     gap=Math.max(gap,Math.max(Math.abs(r-(z>>16&255)),Math.max(Math.abs(g-(z>>8&255)),Math.abs(b-(z&255)))));
    }
    if(gap>25)texture++;
   }
  }
  return 100L*texture>=25L*n&&100L*texture<=65L*n;
 }
 /** Substantial cool shaded fabric against warmer decorated material.
  * Unlike the bright mixed route, local blue midtone compensation and
  * compact transport preserve muted cool color without visible yellow
  * dots. Real gold florals, neutral highlights and other routes remain. */
 static boolean acceptsCoolFabric(int[] src,int w,int left,int top,int right,int bottom){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,blue=0,gold=0,red=0,green=0,skin=0,coolDark=0;
  for(int y=top+step;y<bottom-step;y+=step){
   FrameTools.checkpoint(y-top);
   for(int x=left+step;x<right-step;x+=step){
    int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
    if(l<65)dark++;
    if(l>185)bright++;
    if(Cartoon.spread(r,g,b)<38)muted++;
    if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
    if(b-r>20&&b-g>12&&l>35)blue++;
    if(r-g>7&&g-b>17&&l>100)gold++;
    if(r-g>32&&r-b>35&&l>48)red++;
    if(g-r>8&&g-b>12&&l>40)green++;
    if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
    if(l<100&&b-r>8&&b-g>3)coolDark++;
   }
  }
  if(n==0||100L*dark>25L*n||100L*bright<5L*n||100L*bright>32L*n||100L*muted<35L*n||100L*muted>75L*n
   ||100L*cyan<3L*n||100L*cyan>38L*n||100L*blue<1L*n||100L*blue>30L*n||100L*gold<8L*n||100L*gold>40L*n
   ||100L*red<10L*n||100L*red>35L*n||100L*green>12L*n||100L*skin<4L*n||100L*coolDark<10L*n)return false;
  int flat=0,texture=0;
  for(int y=top+step;y<bottom-step;y+=step){
   FrameTools.checkpoint(y-top);
   for(int x=left+step;x<right-step;x+=step){
    int i=y*w+x,c=src[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
    if(l<=25||l>=240)continue;
    int gap=0;
    for(int j=0;j<4;j++){
     int z=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
     gap=Math.max(gap,Math.max(Math.abs(r-(z>>16&255)),Math.max(Math.abs(g-(z>>8&255)),Math.abs(b-(z&255)))));
    }
    if(gap<10&&l>45)flat++;
    if(gap>25)texture++;
   }
  }
  return 100L*flat>=30L*n&&100L*texture>=10L*n&&100L*texture<=45L*n;
 }
 /** High-key rose/violet illustrations with small dark details. */
 static boolean acceptsFestivalViolet(int[] src,int w,int left,int top,int right,int bottom){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,rose=0,violet=0,gold=0,red=0,green=0,cyan=0;
  for(int y=top+step;y<bottom-step;y+=step){
   FrameTools.checkpoint(y-top);
   for(int x=left+step;x<right-step;x+=step){
    int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
    if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
    if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
    if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
    if(r-g>7&&g-b>17&&l>100)gold++;
    if(r-g>32&&r-b>35&&l>48)red++;
    if(g-r>8&&g-b>12&&l>40)green++;
    if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   }
  }
  return n>0&&100L*dark<=12L*n&&100L*bright>=42L*n&&100L*bright<=82L*n&&100L*muted>=30L*n&&100L*muted<=80L*n
   &&100L*rose>=12L*n&&100L*violet>=5L*n&&100L*gold>=2L*n&&100L*gold<=20L*n&&100L*red>=8L*n&&100L*red<=45L*n
   &&100L*green<8L*n&&100L*cyan<18L*n;
 }
 static float festivalVioletMask(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  return ramp((r-g-2)/16f)*ramp((b-g-5)/24f)*ramp((b-r+10)/20f)*ramp((y-30)/30f)*ramp((242-y)/28f);
 }
 static int festivalVioletTarget(int t,int c,int[][]pal,float m){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  // Red/blue opponent-ray intersection in the simulated reflective palette.
  float h=Math.max(0,r-g)/Math.max(1,b-g);
  float red=Math.max(.08f,Math.min(.97f,(24+40*h)/(136+40*h)+-0.015f));
  float blue=1-red, lum=86.0f+2*red;
  float white=Math.max(0,Math.min(1,(y-lum+1f)/136f));
  float black=Math.max(0,Math.min(1,(lum-y-1f)/38f));
  float f=0.42f*m;
  int z=0;for(int k=0;k<3;k++){
   float v=t>>(16-8*k)&255, p=black*pal[0][k]+white*pal[1][k]+(1-black-white)*(red*pal[3][k]+blue*pal[4][k]);
   z=(z<<8)|Render.clip(Math.round(v+(p-v)*f));
  }return z|0xff000000;
 }
 static int protectFestivalViolet(int ink,int c,float[]rgb,int[][]pal,float m){
  if(m<=0||ink==1||ink==3||ink==4)return ink;
  float best=Float.MAX_VALUE;int p=ink;int y=Quality.luma(c);
  for(int k=0;k<6;k++){
   float d=IdealWarmToneInk.distance(rgb,pal[k])+((k==2||k==5)?65000f*m*(1+1.5f*ramp((y-120)/60f)):k==0?45000f*m*ramp((y-85)/45f):0);
   if(d<best){best=d;p=k;}
  }return p;
 }
 /** Mixed rose/violet high-key illustrations with substantial pale
  * material. Keep strongly monochromatic pink or violet scenes on the
  * existing route; only source palette statistics drive the choice. */
 static boolean acceptsFormalViolet(int[]src,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,rose=0,violet=0,gold=0,muted=0,red=0,green=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
   if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
   if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
  }}
  return n>0&&100L*dark<14L*n&&100L*bright>=40L*n&&100L*bright<=80L*n&&100L*rose>=18L*n
   &&100L*violet>=9L*n&&100L*violet<24L*n&&100L*rose<40L*n&&100L*gold<=13L*n&&100L*muted>=40L*n&&100L*red<35L*n&&100L*green<5L*n;
 }
 static float formalVioletMask(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  return ramp((r-g+1)/16f)*ramp((b-g-3)/18f)*ramp((b-r+13)/22f)*ramp((y-15)/25f)*ramp((247-y)/32f);
 }
 // Use a continuous red/blue paper ray and exclusive black/white
 // luminance shoulders. Taper correction in pale material to preserve
 // the established high-key shading; avoid white specks in dark fabric.
 static int formalVioletTarget(int t,int c,int[][]pal,float m){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  float h=Math.max(0,r-g)/Math.max(1,b-g);
  float red=Math.max(.04f,Math.min(.92f,(24+40*h)/(136+40*h)+-0.04f)),blue=1-red,ly=86+2*red;
  y+=4f*m;
  float white=Math.max(0,Math.min(1,(y-ly)/136f)),black=Math.max(0,Math.min(1,(ly-y)/38f));
  white*=1-.85f*(1-ramp((y-80)/45f));
  float f=m*(1-0.65f*ramp((Quality.luma(c)-120)/55f));int z=0;
  for(int k=0;k<3;k++){
   float u=t>>(16-8*k)&255,p=white*pal[1][k]+black*pal[0][k]+(1-white-black)*(red*pal[3][k]+blue*pal[4][k]);
   z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));
  }return z|0xff000000;
 }
 static int protectFormalViolet(int ink,int c,float[]rgb,int[][]pal,float m){
  if(m<=0||ink==3||ink==4)return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
  for(int k=0;k<6;k++){
   float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?25000f*m:k==5?25000f*m:k==0?8000f*m*ramp((y-90)/60f):k==1?40000f*m*ramp((132-y)/45f):0);
   if(d<best){best=d;p=k;}
  }return p;
 }
 /** Preserve true rose material rather than pushing it toward brown. */
 static float formalRoseMask(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  return ramp((r-g-9)/18f)*ramp((b-g-1)/15f)*ramp((r-b+5)/20f)
    *ramp((y-40)/35f)*ramp((245-y)/32f);
 }
 static int formalRoseTarget(int t,int c,int[][]pal,float m){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  float h=Math.max(0,r-g)/Math.max(1,b-g);
  float red=Math.max(.12f,Math.min(.97f,(24+40*h)/(136+40*h)+-0.02f)),blue=1-red,ly=86+2*red;
  y+=5f*m;
  float white=Math.max(0,Math.min(1,(y-ly)/136f)),black=Math.max(0,Math.min(1,(ly-y)/38f));
  float f=0.5f*m;int z=0;
  for(int k=0;k<3;k++){
   float u=t>>(16-8*k)&255,p=white*pal[1][k]+black*pal[0][k]+(1-white-black)*(red*pal[3][k]+blue*pal[4][k]);
   z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));
  }return z|0xff000000;
 }
 /** Bright warm-neutral fabric against substantial cool cyan. Select
  * only from source palette statistics, not the artwork identity. */
 static boolean acceptsSnowCloth(int[]src,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,blue=0,skin=0,red=0,gold=0,green=0,rose=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(b-r>20&&b-g>12&&l>35)blue++;
   if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
   if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;if(g-r>8&&g-b>12&&l>40)green++;
   if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
  }}
  return n>0&&100L*dark<18L*n&&100L*bright>=25L*n&&100L*bright<=65L*n&&100L*muted>=55L*n&&100L*muted<=85L*n
   &&100L*cyan>=10L*n&&100L*cyan<=35L*n&&100L*blue>=9L*n&&100L*blue<=32L*n
   &&100L*skin>=8L*n&&100L*red>=4L*n&&100L*red<=22L*n&&100L*gold<17L*n&&100L*green<5L*n&&100L*rose>=6L*n;
 }
 static float snowIceMask(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  return ramp((g-r-5)/22f)*ramp((b-r-8)/25f)*ramp((b-g+17)/24f)*ramp((y-35)/32f)*ramp((242-y)/35f);
 }
 static int snowIceTarget(int t,int c,int[][]pal,float m){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  float ratio=Math.max(.6f,(g-r)/Math.max(1,b-g)),green=Math.max(0,Math.min(.60f,(40*ratio-24)/(80*ratio+24)))*0.25f,blue=1-green;
  float ly=86+14*green,wh=Math.max(0,Math.min(1,(y-ly)/136f)),bk=Math.max(0,Math.min(1,(ly-y)/38f)),f=0.35f*m;int z=0;
  for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=bk*pal[0][k]+wh*pal[1][k]+(1-wh-bk)*(blue*pal[4][k]+green*pal[5][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));}
  return z|0xff000000;
 }
 static float snowWarmLight(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  return ramp((r-g-6)/9f)*ramp((g-b+5)/12f)*ramp((y-130)/30f)*ramp((252-y)/24f);
 }
 // Constrain pale cool neutrals while leaving warm midtones alone.
 static int protectSnowCloth(int ink,int c,float[]rgb,int[][]pal,float ice,float pale){
  if(ice<=0&&pale<=0)return ink;
  float skin=snowWarmLight(c)*pale;
  int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
  for(int k=0;k<6;k++){
   float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?12000f*ice+35000*pale:k==3?12000f*.7f*ice:k==5?12000f*.35f*ice+40000*skin:k==4?40000*skin:k==0?3000f*ice*ramp((y-90)/65f)+85000f*pale:0);
   if(d<best){best=d;p=k;}
  }return p;
 }
 /** Fit pale neutral reflections without isolated black pigment. */
 static float snowPaleMask(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),span=Cartoon.spread(r,g,b);
  return ramp((28-span)/17f)*ramp((y-140)/42f)*ramp((254-y)/24f)*ramp((23-r+g)/13f)*ramp((21-g+b)/13f)*(1-snowWarmLight(c));
 }
 static int snowPaleTarget(int t,int c,int[][]pal,float m){
  float r=(c>>16&255)-224,g=(c>>8&255)-224,b=(c&255)-224;
  float red=Math.max(0,.00631107f*r-.00570033f*g-.002443f*b);
  float blue=Math.max(0,-.00407166f*r-.01164495f*g+.01286645f*b);
  float green=Math.max(0,-.00407166f*r+.01335505f*g-.01213355f*b);
  float norm=Math.max(1,red+blue+green);red/=norm;blue/=norm;green/=norm;float wh=1-red-blue-green,f=0.35f*m;int z=0;
  for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+red*pal[3][k]+blue*pal[4][k]+green*pal[5][k];z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));}
  return z|0xff000000;
 }
 /** Substantial cool-violet material in an already accepted bright mixed
  * scene. Sparse accents should retain the established transport. */
 static boolean acceptsMixedViolet(int[] pixels,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),total=0,violet=0;
  for(int y=step;y<h-step;y+=step){
   FrameTools.checkpoint(y);
   for(int x=step;x<w-step;x+=step){
    int c=pixels[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);total++;
    if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
   }
  }
  return total>0&&100L*violet>=10L*total;
 }
 // Blend a calibrated violet ray into the existing target. Keep the
 // local mask continuous and preserve the Ideal LUT and other routes.
 static int mixedVioletTarget(int t,int c,int[][]palette,float mask){
  int v=formalVioletTarget(t,c,palette,mask);
  return Ultra.rgb(Render.clip(Math.round((t>>16&255)+((v>>16&255)-(t>>16&255))*.55f)),
    Render.clip(Math.round((t>>8&255)+((v>>8&255)-(t>>8&255))*.55f)),
    Render.clip(Math.round((t&255)+((v&255)-(t&255))*.55f)));
 }
 static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
 /** Bright red/rose material against neutral pale fabric and skin.
  * Use source palette proportions rather than character or file identity.
  * Existing gold, violet and cool-fabric specialists retain their base
  * behavior and receive only the local ruby refinement when eligible. */
 static boolean acceptsRubyPortrait(int[] src,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,red=0,rose=0,green=0,skin=0,gold=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(r-g>32&&r-b>35&&l>48)red++;
   if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
   if(g-r>8&&g-b>12&&l>40)green++;
   if(r-g>7&&g-b>17&&l>100)gold++;
   if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
  }}
  return n>0&&100L*dark<15L*n&&100L*bright>=38L*n&&100L*bright<=80L*n&&100L*muted>=30L*n&&100L*muted<=80L*n
      &&100L*red>=20L*n&&100L*red<=55L*n&&100L*rose>=12L*n&&100L*green<8L*n&&100L*gold<20L*n&&100L*skin>=5L*n;
 }
 static float rubyScarletMask(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  return ramp((r-g-55)/45f)*ramp((r-b-15)/35f)*ramp((y-32)/28f)*ramp((225-y)/40f);
 }
 static float rubyBlushMask(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  return ramp((r-g-10)/20f)*ramp((75-r+g)/30f)*ramp((b-g+12)/25f)*ramp((y-140)/30f)*ramp((240-y)/30f);
 }
 static int rubyTarget(int t,int c,int[][] palette,float scarlet,float blush){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
  float strength=Math.max(.65f*scarlet,.5f*blush);
  float cool=Math.max(0,Math.min(.15f,(b-g)/(float)Math.max(1,r-g)*.25f));
  float ry=y+5f*scarlet,pale=Math.max(0,Math.min(1,(ry-88f)/136f)),bk=Math.max(0,Math.min(1,(88f-ry)/40f)),color=1-pale-bk;int z=0;
  for(int k=0;k<3;k++){float a=t>>(16-8*k)&255,p=pale*palette[1][k]+bk*palette[0][k]+color*((1-cool)*palette[3][k]+cool*palette[4][k]);z=(z<<8)|Render.clip(Math.round(a+(p-a)*strength));}
  return z|0xff000000;
 }
  /** Blue-dominant painted portraits with substantial pale warm material
   * and detailed cool shading. The same palette/texture family can occur
   * in hair, feather, textile, sky, and painted metal. */
  static boolean acceptsBluePortrait(int[] src,int w,int h){
   int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,blue=0,skin=0,green=0,gold=0,red=0,coolDark=0,texture=0;
   for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
    int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
    if(l<65)dark++;if(l>185)bright++;
    if(b-r>20&&b-g>12&&l>35)blue++;
    if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
    if(g-r>8&&g-b>12&&l>40)green++;if(r-g>7&&g-b>17&&l>100)gold++;
    if(r-g>32&&r-b>35&&l>48)red++;
    if(l<100&&b-r>8&&b-g>3)coolDark++;
   }}
   if(!(n>0&&100L*dark<23L*n&&100L*bright>=24L*n&&100L*bright<=62L*n&&100L*blue>=45L*n
       &&100L*skin>=12L*n&&100L*green<4L*n&&100L*gold<15L*n&&100L*red<30L*n&&100L*coolDark>=7L*n))return false;
   for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
    int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
    if(l<=25||l>=240)continue;int gap=0;
    for(int j=0;j<4;j++){int v=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];gap=Math.max(gap,Math.max(Math.abs(r-(v>>16&255)),Math.max(Math.abs(g-(v>>8&255)),Math.abs(b-(v&255)))));}
    if(gap>25)texture++;
   }}
   return 100L*texture>=25L*n;
  }
  static float paintedBlueMask(int c){
   int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
   return ramp((b-r-9)/25f)*ramp((b-g-5)/18f)*ramp((y-17)/32f)*ramp((245-y)/35f);
  }
  static int paintedBlueTarget(int t,int c,int[][]pal,float m){
   float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
   float green=Math.max(0,Math.min(.25f,((g-r)/Math.max(1,b-g)-.65f)*.22f)),red=Math.max(0,Math.min(.18f,(r-g+7)/Math.max(1,b-g)*.22f));
   float blue=1-green-red,ly=86+14*green+2*red;
   float wh=Math.max(0,Math.min(1,(y-ly+5f)/136f)),bk=Math.max(0,Math.min(1,(ly-y-5f)/38f));
   float f=0.85f*m;int z=0;
   for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+bk*pal[0][k]+(1-bk-wh)*(blue*pal[4][k]+green*pal[5][k]+red*pal[3][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));}
   return z|0xff000000;
  }
  static int protectPaintedBlue(int ink,int c,float[]rgb,int[][]pal,float m,float skin){
   if(m<=0&&skin<=0)return ink;
   int y=Quality.luma(c);float best=Float.MAX_VALUE;int chosen=ink;
   for(int k=0;k<6;k++){
    float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?35000f*m:k==3?35000f*.65f*m:k==5?35000f*.65f*m+12000f*skin:k==4?12000f*skin:k==1?35000f*.7f*m*ramp((90-y)/45f):0);
    if(d<best){best=d;chosen=k;}
   }return chosen;
  }
  static byte[] rasterBluePortrait(int[] pixels,Panel ideal){
   int w=FrameTools.width(pixels),h=pixels.length/w;
   byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
   int[][] palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
   int[] fs=Render.kernels[0];
   for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
    for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
     int i=y*w+x,q=(x+1)*3,c=pixels[i],r=c>>16&255,g=c>>8&255,b=c&255,yy=Quality.luma(c),key=0;
     int t=ideal.mapped(IdealLight.target(c));
     float m=paintedBlueMask(c),skin=ramp((r-g-7)/15f)*ramp((48-r+g)/15f)*ramp((g-b+7)/18f)*ramp((38-g+b)/20f)*ramp((yy-105)/40f)*ramp((250-yy)/30f);
     if(m>0)t=paintedBlueTarget(t,c,palette,m);
     float warm=IdealWarmToneInk.mask(c)*0.8f;
     if(warm>0){
      t=IdealWarmToneInk.target(t,c,palette,warm);
      // Preserve warm skin/blush separation while keeping the blue ray separate.
      float gold=.12f*warm*ramp((g-b-8)/24f);
      int l=t>>16&255,u=t>>8&255,v=t&255;
      t=Ultra.rgb(Render.clip(Math.round(l+2f*warm)),Render.clip(Math.round(u+(palette[2][1]-u)*gold)),Render.clip(Math.round(v+(palette[2][2]-v)*gold)));
     }
     float pale=snowPaleMask(c)*0.3f;
     if(pale>0)t=snowPaleTarget(t,c,palette,pale);
     for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));key=(key<<6)|((int)rgb[k]>>2);}
     int ink=IdealTone.protectWhite(protectPaintedBlue(ideal.choose(key),c,rgb,palette,m,skin),yy,rgb,palette,16);
     if(pale>0){
      float best=Float.MAX_VALUE;int pick=ink;
      for(int k=0;k<6;k++){float cost=IdealWarmToneInk.distance(rgb,palette[k])+pale*(k==0?22000f:k==5?18000f:k==2?50000f:k==4?10000f*skin:0);
       if(cost<best){best=cost;pick=k;}}
      ink=pick;
     }
     raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
     int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
     float neutral=ramp((28-Cartoon.spread(r,g,b))/20f)*ramp((yy-85)/45f);
     float f=0.7f*Math.max(m,Math.max(.65f*skin,0.4f*neutral))*ramp((38-Math.max(g1,g2))/33f);
     for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
     if(f>0)for(int j=0;j<COMPACT.length;j+=3){int dx=dir*COMPACT[j],dy=COMPACT[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=COMPACT[j+2]/4f*f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
    }
    float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);
   }
   for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];return raw;
  }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static byte[] raster(int[] pixels,Panel ideal){return raster(pixels,ideal,false);}
 static byte[] raster(int[] pixels,Panel ideal,boolean coolFabric){return raster(pixels,ideal,coolFabric,false,false);}
 static byte[] rasterSnowCloth(int[] pixels,Panel ideal){return raster(pixels,ideal,false,false,true,true);}
 static byte[] raster(int[] pixels,Panel ideal,boolean coolFabric,boolean festivalViolet,boolean baseOnly){
  return raster(pixels,ideal,coolFabric,festivalViolet,baseOnly,false);
 }
 private static byte[] raster(int[] pixels,Panel ideal,boolean coolFabric,boolean festivalViolet,boolean baseOnly,boolean forceSnow){
  int w=FrameTools.width(pixels),h=pixels.length/w;
  if(!coolFabric&&!festivalViolet&&!baseOnly&&!forceSnow&&acceptsBluePortrait(pixels,w,h))return rasterBluePortrait(pixels,ideal);
  boolean formal=festivalViolet&&acceptsFormalViolet(pixels,w,h);
  boolean snow=forceSnow||!festivalViolet&&!coolFabric&&acceptsSnowCloth(pixels,w,h);
  boolean mixedViolet=!coolFabric&&!festivalViolet&&!baseOnly&&!snow&&acceptsMixedViolet(pixels,w,h);
  boolean ruby=!coolFabric&&!snow&&acceptsRubyPortrait(pixels,w,h);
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
    float f=(.12f+.04f*2)*gold,f2=(.09f+.055f*2)*cyan;
    float blue=ramp((b-r-7)/35f)*ramp((b-g-3)/30f)*ramp((yy-55)/40f)*ramp((248-yy)/35f);
    
    float coolBlue=coolFabric?ramp((b-r+1)/25f)*ramp((b-g+2)/20f)*ramp((172-yy)/75f):0;
    if(coolFabric)f2=Math.max(f2,(.035f+.045f*2)*coolBlue);
    if(!baseOnly)t=Ultra.rgb(Render.clip(Math.round(l+4f*gold+12f*cyan+2f*coolBlue)),Render.clip(Math.round(u+(palette[2][1]-u)*f+(palette[4][1]-u)*f2)),Render.clip(Math.round(z+(palette[2][2]-z)*f+(palette[4][2]-z)*f2)));
    float scarlet=ruby?rubyScarletMask(c)*(1-gold):0;
    float blush=ruby?rubyBlushMask(c):0;
    if(scarlet>0||blush>0)t=rubyTarget(t,c,palette,scarlet,blush);
    float porcelain=ruby?IdealNeutralPigment.mask(c)*.5f:0;
    if(porcelain>0)t=IdealNeutralPigment.target(t,c,palette,porcelain);
    float vr=mixedViolet?formalVioletMask(c):0;
    if(vr>0)t=mixedVioletTarget(t,c,palette,vr);
    float violet=festivalViolet?festivalVioletMask(c):0;
    if(formal){violet=formalVioletMask(c);if(violet>0)t=formalVioletTarget(t,c,palette,violet);}else if(violet>0)t=festivalVioletTarget(t,c,palette,violet);
    float rose=formal?formalRoseMask(c):0;if(rose>0)t=formalRoseTarget(t,c,palette,rose);
    float ice=snow?snowIceMask(c):0;
    if(ice>0)t=snowIceTarget(t,c,palette,ice);
    float snowPale=snow?snowPaleMask(c):0;if(snowPale>0)t=snowPaleTarget(t,c,palette,snowPale);
    for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));key=(key<<6)|((int)rgb[k]>>2);}
    int ink=ideal.choose(key);if(!baseOnly)ink=IdealShadow.protectWarmFabric(ink,c,rgb,palette);
    float cool=ramp((g-r+7)/20f)*ramp((b-r+5)/24f)*ramp((142-yy)/60f);
    float leaf=ramp((g-r-4)/15f)*ramp((g-b-1)/14f);
    cool*=1-.95f*leaf;
    if(!baseOnly&&(ink==3||ink==5||coolFabric&&ink==2)&&cool>0){
     float best=Float.MAX_VALUE;int chosen=ink;
     for(int k=0;k<6;k++)if(k!=1){
      float dis=0;for(int j=0;j<3;j++){float d=rgb[j]-palette[k][j];dis+=d*d;}
      dis+=(k==2?(coolFabric?35000:22000):k==3||k==5?(coolFabric?9000:10000):0)*cool;
      if(dis<best){best=dis;chosen=k;}
     }
     ink=chosen;
    }
    if(festivalViolet){ink=formal?protectFormalViolet(ink,c,rgb,palette,Math.max(violet,rose)):protectFestivalViolet(ink,c,rgb,palette,violet);ink=IdealTone.protectWhite(ink,yy,rgb,palette,16);}
    if(snow)ink=IdealTone.protectWhite(protectSnowCloth(ink,c,rgb,palette,ice,snowPale),yy,rgb,palette,16);
    if(porcelain>0)ink=IdealNeutralPigment.choose(ink,c,rgb,palette,porcelain);
    if(ruby)ink=IdealTone.protectWhite(ink,yy,rgb,palette,16);
    raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
    int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
    float skin=ramp((r-g-5)/16f)*ramp((45-r+g)/15f)*ramp((g-b+8)/20f)*ramp((42-g+b)/22f)*ramp((yy-80)/40f)*ramp((250-yy)/32f);
    float neutral=ramp((30-Cartoon.spread(r,g,b))/24f)*ramp((yy-55)/45f)*ramp((250-yy)/25f);
    float m=Math.max(Math.max(Math.max(gold,cyan),Math.max(blue,ramp((150-yy)/75f))),Math.max(skin,neutral));
    float ff=baseOnly?0:(coolFabric?(.35f+.15f*2):(.25f+.20f))*m*ramp((35-Math.max(g1,g2))/30f);
    // More local error transport in violet and neutral smooth material
    // reduces coarse chromatic patches; edge confidence protects contours.
    if(mixedViolet){
     float fm=Math.max(vr,neutral);
     ff=ff*(1-fm)+(.65f*vr+.65f*neutral*(1-vr))*ramp((35-Math.max(g1,g2))/30f);
    }
    ff=Math.max(ff,.65f*Math.max(scarlet,blush)*ramp((35-Math.max(g1,g2))/30f));
    ff=Math.max(ff,(formal?0.45f:0.15f)*Math.max(violet,rose)*ramp((35-Math.max(g1,g2))/30f));
    if(snow)ff=Math.max(ff,0.35f*ice*ramp((35-Math.max(g1,g2))/30f));
    if(snowPale>0)ff=Math.max(ff,0.6f*snowPale*ramp((35-Math.max(g1,g2))/30f));
    float atten=formal?.08f*violet*ramp((135-yy)/45f):0;
    for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-ff);float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(1-atten)*(k==0||baseOnly?1:1-(coolFabric?(.025f+.025f*2):.025f)*m);}
    if(ff>0)for(int j=0;j<COMPACT.length;j+=3){int dx=dir*COMPACT[j],dy=COMPACT[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=COMPACT[j+2]/4f*ff;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(1-atten)*(k==0||baseOnly?1:1-(coolFabric?(.025f+.025f*2):.025f)*m);}
   }
   float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
  return raw;
 }

}
