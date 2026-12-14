package org.openreflection.handoff;

// Ordered thresholds select individual physical pigments, never blended output pixels.
final class ScreenTone {
 static final int DOT=17,BAYER=18;
 static final int[] dots={14,9,7,12, 6,1,3,10, 8,2,0,5, 13,4,11,15};
 static int rank(int x,int y){
  return 4*Render.bayer[(y&7)*8+(x&7)]+((y&8)==0?((x&8)==0?0:3):((x&8)==0?2:1));
 }
 static int mix(int r,int g,int b){
  int best=0;double min=Double.MAX_VALUE;
  boolean gray=Cartoon.spread(r,g,b)<10;
  for(int i=0;i<(gray?1:5);i++)for(int j=i+1;j<(gray?2:6);j++){
   int a=Photo.palette[i],c=Photo.palette[j];
   int x=r-(a>>16&255),y=g-(a>>8&255),z=b-(a&255);
   int u=(c>>16&255)-(a>>16&255),v=(c>>8&255)-(a>>8&255),w=(c&255)-(a&255);
   double f=Math.max(0,Math.min(1,(3.*x*u+4.*y*v+2.*z*w)/(3*u*u+4*v*v+2*w*w)));
   double dr=x-f*u,dg=y-f*v,db=z-f*w;
   double cost=3*dr*dr+4*dg*dg+2*db*db;
   if(cost<min){min=cost;best=i|(j<<3)|((int)Math.round(f*65536)<<6);}
  }
  return best;
 }
 static byte[] raster(int[] p,int mode,int strength,boolean mono){
  return raster(p,mode,strength,mono,16);
 }
 static byte[] raster(int[] p,int mode,int strength,boolean mono,int size){
  Geometry tile=Geometry.valid(mode)?new Geometry(mode,size):null;
  int width=FrameTools.width(p);
  int[] cache=new int[65536],keys=new int[65536];
  byte[] raw=new byte[p.length/2];
  for(int i=0;i<p.length;i++){
   int c=p[i],x=i%width,y=i/width,win;
   if(mode==5)win=Quality.luma(c)>=128?1:0;
   else{
    int key=(c^(c>>>12))&65535;
    if(cache[key]==0||keys[key]!=c){
     int l=Quality.luma(c);
     cache[key]=1+(mono?mix(l,l,l):mix(c>>16&255,c>>8&255,c&255));keys[key]=c;
    }
    int m=cache[key]-1,a=m&7,b=m>>3&7;
    int threshold=tile!=null?tile.at(x,y):PrintDither.valid(mode)?PrintDither.threshold(mode,x,y):mode>=ExtraDither.LINES?ExtraDither.threshold(mode,x,y):mode==DOT?16*dots[(y&3)*4+(x&3)]+8:rank(x,y);
    // Grow the darker pigment from the centre of each clustered dot.
    if((mode==DOT||mode>=ExtraDither.LINES)&&Quality.luma(Photo.palette[a])<Quality.luma(Photo.palette[b]))threshold=255-threshold;
    win=(m>>6)*200>256*(25600+(2*threshold-255)*strength)?b:a;
   }
   p[i]=Photo.palette[win];raw[i/2]|=(byte)(Photo.codes[win]<<((i&1)==0?4:0));
  }
  return raw;
 }
}
