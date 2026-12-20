package org.openreflection.handoff;

final class PrintDither {
 static final int HALF=25,STIPPLE=26,CHECK=27,LIGHT=28,DARK=29,BAYER=30,ROTATED=31,CLUSTER=32,COARSE=33,APPROX=34;
 static final String[] names={"Halftone","Stippling","Checkerboard 50%","Triple + WHITE 70/20/10","Triple + BLACK 70/20/10","Bayer 4 × 4","Bayer Rotated","Clustered 3 colors (WHITE)","CoarseFine (dens 30)","ErrorDiffusion Approx"};
 static final String[] hints={"Round newspaper dots on an angled screen.","Irregular ink points grow denser in darker areas.","Alternate two inks evenly at full strength.","Seven primary, two secondary and one white dot per ten pixels.","Seven primary, two secondary and one black dot per ten pixels.","A compact repeating four-by-four screen.","A four-by-four screen turned through 45 degrees.","Group two inks and white into variable-size spots.","Mix 30% coarse screening with fine detail.","Fast serpentine diffusion with three integer weights."};
 static boolean valid(int m){return m>=HALF&&m<=APPROX;}
 static boolean triple(int m){return m==LIGHT||m==DARK||m==CLUSTER;}
 static final int[] spots=new int[144];
 static {
  double[] d=new double[144];
  for(int i=0;i<144;i++){
   int x=i%12,y=i/12;
   d[i]=Math.min((x-6)*(x-6)+(y-6)*(y-6),Math.min(x,12-x)*Math.min(x,12-x)+Math.min(y,12-y)*Math.min(y,12-y));
  }
  ExtraDither.rank(d,spots);
 }
 static int random(int x,int y){
  int z=x*0x9e3779b9+y*0x67ca387b+0x352e2c15;
  z=(z^(z>>>16))*0x7feb352d;z=(z^(z>>>15))*0x846ca68b;
  return (z^(z>>>16))>>>24;
 }
 static int threshold(int mode,int x,int y){
  int dot=(spots[y%12*12+x%12]*256+128)/144;
  switch(mode){
   case HALF:return dot;
   case STIPPLE:return random(x,y);
   case COARSE:return random(x/3,y/3)<77?dot:ScreenTone.rank(x,y);
   case ROTATED:
    int u=((x+y)*46341)>>16,v=((y-x)*46341)>>16;
    return 8+16*(Render.bayer[(v&3)*8+(u&3)]>>2);
   default:return 8+16*(Render.bayer[(y&3)*8+(x&3)]>>2);
  }
 }
 static int nearest(int r,int g,int b,int limit){
  int best=0,min=Integer.MAX_VALUE;
  for(int k=0;k<limit;k++){
   int c=InkModel.inks()[k],x=r-(c>>16&255),y=g-(c>>8&255),z=b-(c&255);
   int err=3*x*x+5*y*y+2*z*z;
   if(err<min){min=err;best=k;}
  }
  return best;
 }
 // Low nine bits hold the ink indices. Remaining fields hold cumulative coverage out of ten.
 static int recipe(int r,int g,int b,int mode,boolean mono){
  int limit=mono?2:6,solid=nearest(r,g,b,limit),fixed=mode==DARK?0:1;
  int best=solid|solid<<3|solid<<6|10<<9|10<<13;
  int col=InkModel.inks()[solid];
  if(Cartoon.distance(col,Ultra.rgb(r,g,b))<=8)return best;
  int min=Integer.MAX_VALUE;
  for(int i=0;i<limit;i++)for(int j=0;j<limit;j++){
   if(i==j||mode==CHECK&&j<i||mode!=CHECK&&(i==fixed||j==fixed))continue;
   int a=InkModel.inks()[i],d=InkModel.inks()[j],f=InkModel.inks()[fixed];
   int start=mode==CHECK?5:mode==CLUSTER?1:7,end=mode==CLUSTER?8:start;
   for(int m=start;m<=end;m++){
    int low=mode==CLUSTER?1:mode==CHECK?5:2,high=mode==CLUSTER?9-m:low;
    for(int n=low;n<=high;n++){
     int h=10-m-n;
     int x=r*10-(a>>16&255)*m-(d>>16&255)*n-(f>>16&255)*h;
     int y=g*10-(a>>8&255)*m-(d>>8&255)*n-(f>>8&255)*h;
     int z=b*10-(a&255)*m-(d&255)*n-(f&255)*h;
     int error=3*x*x+4*y*y+2*z*z;
     if(error<min){min=error;best=i|j<<3|fixed<<6|m<<9|(m+n)<<13;}
    }
   }
  }
  return best;
 }
 static byte[] raster(int[] p,int mode,int strength,boolean mono){
  if(mode==APPROX)return diffuse(p,strength,mono);
  if(mono&&triple(mode))mode=HALF;
  if(mode!=CHECK&&!triple(mode))return ScreenTone.raster(p,mode,strength,mono);
  int w=FrameTools.width(p);int[] cache=new int[32768];
  byte[] ids=new byte[p.length];
  for(int i=0;i<p.length;i++){
   int x=i%w,y=i/w,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255;
   if(mono)r=g=b=Quality.luma(c);
   int key=(r>>3)<<10|(g>>3)<<5|(b>>3);
   if(cache[key]==0)cache[key]=recipe((r>>3)*255/31,(g>>3)*255/31,(b>>3)*255/31,mode,mono);
   int m=cache[key],rank=mode==CHECK?((x+y)&1)*5:mode==CLUSTER?spots[y%12*12+x%12]*10/144:(3*x+7*y)%10;
   int id=rank<(m>>9&15)?m&7:rank<(m>>13&15)?m>>3&7:m>>6&7;
   if(strength<100&&ScreenTone.rank(x,y)*100>=strength*256)id=nearest(r,g,b,mono?2:6);
   ids[i]=(byte)id;
  }
  return ExtraDither.pack(p,ids);
 }
 static byte[] diffuse(int[] p,int strength,boolean mono){
  int w=FrameTools.width(p),h=p.length/w;
  int[] row=new int[(w+2)*3],next=row.clone(),rgb=new int[3];
  byte[] ids=new byte[p.length];
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   int dir=(y&1)==0?1:-1;
   for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,pos=3*(x+1),c=p[i];
    for(int j=0;j<3;j++)rgb[j]=Render.clip((mono?Quality.luma(c):c>>(16-j*8)&255)+row[pos+j]/400);
    int id=nearest(rgb[0],rgb[1],rgb[2],mono?2:6);if(!mono)id=InkModel.protect(c,rgb,id);ids[i]=(byte)id;
    for(int j=0;j<3;j++){
     int e=(rgb[j]-(InkModel.inks()[id]>>(16-j*8)&255))*strength;
     row[pos+j+dir*3]+=2*e;next[pos+j]+=e;next[pos+j-dir*3]+=e;
    }
   }
   int[] t=row;row=next;next=t;java.util.Arrays.fill(next,0);
  }
  return ExtraDither.pack(p,ids);
 }
}
