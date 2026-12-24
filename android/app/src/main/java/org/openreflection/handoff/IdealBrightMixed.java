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
 static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static byte[] raster(int[] pixels,Panel ideal){return raster(pixels,ideal,false);}
 static byte[] raster(int[] pixels,Panel ideal,boolean coolFabric){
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
    float f=(.12f+.04f*2)*gold,f2=(.09f+.055f*2)*cyan;
    float blue=ramp((b-r-7)/35f)*ramp((b-g-3)/30f)*ramp((yy-55)/40f)*ramp((248-yy)/35f);
    
    float coolBlue=coolFabric?ramp((b-r+1)/25f)*ramp((b-g+2)/20f)*ramp((172-yy)/75f):0;
    if(coolFabric)f2=Math.max(f2,(.035f+.045f*2)*coolBlue);
    t=Ultra.rgb(Render.clip(Math.round(l+4f*gold+12f*cyan+2f*coolBlue)),Render.clip(Math.round(u+(palette[2][1]-u)*f+(palette[4][1]-u)*f2)),Render.clip(Math.round(z+(palette[2][2]-z)*f+(palette[4][2]-z)*f2)));
    for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));key=(key<<6)|((int)rgb[k]>>2);}
    int ink=ideal.choose(key);ink=IdealShadow.protectWarmFabric(ink,c,rgb,palette);
    float cool=ramp((g-r+7)/20f)*ramp((b-r+5)/24f)*ramp((142-yy)/60f);
    float leaf=ramp((g-r-4)/15f)*ramp((g-b-1)/14f);
    cool*=1-.95f*leaf;
    if((ink==3||ink==5||coolFabric&&ink==2)&&cool>0){
     float best=Float.MAX_VALUE;int chosen=ink;
     for(int k=0;k<6;k++)if(k!=1){
      float dis=0;for(int j=0;j<3;j++){float d=rgb[j]-palette[k][j];dis+=d*d;}
      dis+=(k==2?(coolFabric?35000:22000):k==3||k==5?(coolFabric?9000:10000):0)*cool;
      if(dis<best){best=dis;chosen=k;}
     }
     ink=chosen;
    }
    raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
    int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
    float skin=ramp((r-g-5)/16f)*ramp((45-r+g)/15f)*ramp((g-b+8)/20f)*ramp((42-g+b)/22f)*ramp((yy-80)/40f)*ramp((250-yy)/32f);
    float neutral=ramp((30-Cartoon.spread(r,g,b))/24f)*ramp((yy-55)/45f)*ramp((250-yy)/25f);
    float m=Math.max(Math.max(Math.max(gold,cyan),Math.max(blue,ramp((150-yy)/75f))),Math.max(skin,neutral));
    float ff=(coolFabric?(.35f+.15f*2):(.25f+.20f))*m*ramp((35-Math.max(g1,g2))/30f);
    for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-ff);float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1:1-(coolFabric?(.025f+.025f*2):.025f)*m);}
    if(ff>0)for(int j=0;j<COMPACT.length;j+=3){int dx=dir*COMPACT[j],dy=COMPACT[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=COMPACT[j+2]/4f*ff;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1:1-(coolFabric?(.025f+.025f*2):.025f)*m);}
   }
   float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
  return raw;
 }

}
