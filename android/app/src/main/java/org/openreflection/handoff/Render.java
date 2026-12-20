package org.openreflection.handoff;
final class Render {
 static final String[] modes={"Floyd–Steinberg","Serpentine Floyd–Steinberg","Atkinson","Stucki","Bayer 8 × 8","No Dithering"};
 static final int[][] kernels={
  {1,0,7,-1,1,3,0,1,5,1,1,1},
  {1,0,7,-1,1,3,0,1,5,1,1,1},
  {1,0,1,2,0,1,-1,1,1,0,1,1,1,1,1,0,2,1},
  {1,0,8,2,0,4,-2,1,2,-1,1,4,0,1,8,1,1,4,2,1,2,-2,2,1,-1,2,2,0,2,4,1,2,2,2,2,1},{},{}};
 static final int[] div={16,16,8,42,1,1};
 static final int[] bayer={0,48,12,60,3,51,15,63,32,16,44,28,35,19,47,31,8,56,4,52,11,59,7,55,40,24,36,20,43,27,39,23,2,50,14,62,1,49,13,61,34,18,46,30,33,17,45,29,10,58,6,54,9,57,5,53,42,26,38,22,41,25,37,21};
 static int clip(int x){return x<0?0:Math.min(255,x);}
 static int adjust(int c,int sat,int contrast,int bright){
  if(sat==100&&contrast==100&&bright==0)return c;
  int r=c>>16&255,g=c>>8&255,b=c&255,l=(54*r+183*g+19*b+128)>>8;
  int v=0xff000000;
  for(int shift=16;shift>=0;shift-=8){
   int x=(c>>shift)&255;
   int y=128+bright+(((l-128)*100+(x-l)*sat)*contrast)/10000;
   v|=clip(y)<<shift;
  }
  return v;
 }
 static byte[] raster(int[] pixels,int mode,int strength){
  return raster(pixels,mode,strength,0);
 }
 static byte[] raster(int[] pixels,int mode,int strength,int edge){
  return raster(pixels,mode,strength,edge,false);
 }
 static byte[] raster(int[] pixels,int mode,int strength,int edge,boolean protect){
  if(!protect&&pixels.length==1920000&&edge==0&&mode==0&&strength==100)return Photo.raster(pixels);
  int width=FrameTools.width(pixels),height=pixels.length/width;
  Diffusion diffusion=new Diffusion(width,height,mode,strength,edge,protect);
  byte[] raw=new byte[pixels.length/2];
  for(int y=0;y<height;y++){
   FrameTools.checkpoint(y);
   int dir=mode>=1&&mode<=3&&(y&1)==1?-1:1;
   for(int x=dir>0?0:width-1;x>=0&&x<width;x+=dir){
    diffusion.pixel(pixels,raw,x,y,dir);
   }
   diffusion.advance();
  }
  return raw;
 }
 // Also used by Adaptive Regional for the shadow pixels only. Skipping
 // a pixel discards its incoming error, keeping the two passes isolated.
 static final class Diffusion {
  final int width,height,mode,strength,edge;
  final boolean protect;
  final int[] inks=InkModel.inks();
  final int[][] rows;
  final int[] rgb=new int[3],k;
  Diffusion(int width,int height,int mode,int strength,int edge,boolean protect){
   this.width=width;this.height=height;this.mode=mode;this.strength=strength;
   this.edge=edge;this.protect=protect;
   rows=new int[3][(width+4)*3];k=kernels[mode];
  }
  void advance(){
   int[] tmp=rows[0];rows[0]=rows[1];rows[1]=rows[2];rows[2]=tmp;java.util.Arrays.fill(tmp,0);
  }
  void pixel(int[] pixels,byte[] raw,int x,int y,int dir){
    int i=y*width+x,q=(x+2)*3;
    int bias=mode==4?(bayer[(y&7)*8+(x&7)]*2-63)*strength/50:0;
    for(int a=0;a<3;a++)rgb[a]=clip(((pixels[i]>>(16-8*a))&255)+rows[0][q+a]/(div[mode]*100)+bias);
    int win=0,min=Integer.MAX_VALUE;
    for(int j=0;j<6;j++){
     int c=protect?inks[j]:Photo.palette[j],r=rgb[0]-(c>>16&255),g=rgb[1]-(c>>8&255),b=rgb[2]-(c&255);
     int d=protect?3*r*r+5*g*g+2*b*b:r*r+g*g+b*b;if(d<min){min=d;win=j;}
    }
    if(protect)win=InkModel.protect(pixels[i],rgb,win);
    int input=pixels[i];pixels[i]=Photo.palette[win];int color=protect?inks[win]:pixels[i];raw[i>>1]|=(byte)(Photo.codes[win]<<((i&1)==0?4:0));
    for(int j=0;j<k.length;j+=3){
     int dx=dir*k[j],dy=k[j+1];
     if(x+dx<0||x+dx>=width||y+dy>=height)continue;
     // All kernel destinations are still unquantized in scan order.
     int factor=edge==0?100:Quality.gate(input,pixels[i+dy*width+dx],edge);
     for(int a=0;a<3;a++){
      int error=(rgb[a]-(color>>(16-8*a)&255))*strength;
      rows[dy][q+a+3*dx]+=error*k[j+2]*factor/100;
     }
    }
  }
 }
 // Box filter the actual quantized pixels so small previews don't alias repeating patterns.
 static int[] small(int[] pixels){
  int[] out=new int[300*400];
  for(int i=0;i<out.length;i++){
   int base=i/300*4800+i%300*4,r=0,g=0,b=0;
   for(int j=0;j<4;j++)for(int x=0;x<4;x++){
    int c=pixels[base+j*1200+x];r+=c>>16&255;g+=c>>8&255;b+=c&255;
   }
   out[i]=0xff000000|(r/16<<16)|(g/16<<8)|b/16;
  }
  return out;
 }
}
