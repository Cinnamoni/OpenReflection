package org.openreflection.handoff;

final class Colour {
 static final int LAB=9;
 static final String[] bands={"Red","Yellow","Green","Cyan","Blue","Purple","Shadows","Highlights"};
 static int tune(int c,int[] bands){
  int r=c>>16&255,g=c>>8&255,b=c&255;
  int hi=Math.max(r,Math.max(g,b)),lo=Math.min(r,Math.min(g,b)),d=hi-lo;
  int l=Quality.luma(c),sat=0;
  if(d!=0){
   int hue=(hi==r?(g-b)*256/d:hi==g?512+(b-r)*256/d:1024+(r-g)*256/d);
   hue=(hue+1536)%1536;int i=hue>>8,t=hue&255;
   sat=(bands[i]*(256-t)+bands[(i+1)%6]*t)/256;
  }
  int lift=(bands[6]*(255-l)-bands[7]*l)*l*(255-l)/6502500;
  return 0xff000000|Render.clip(r+(r-l)*sat/100+lift)<<16|Render.clip(g+(g-l)*sat/100+lift)<<8|Render.clip(b+(b-l)*sat/100+lift);
 }
 static double linear(int n){double s=n/255.;return s<=.04045?s/12.92:Math.pow((s+.055)/1.055,2.4);}
 static double[] lab(int color){
  double r=linear(color>>16&255),g=linear(color>>8&255),b=linear(color&255);
  double l=Math.cbrt(.4122214708*r+.5363325363*g+.0514459929*b);
  double m=Math.cbrt(.2119034982*r+.6806995451*g+.1073969566*b);
  double s=Math.cbrt(.0883024619*r+.2817188376*g+.6299787005*b);
  return new double[]{.2104542553*l+.793617785*m-.0040720468*s,1.9779984951*l-2.428592205*m+.4505937099*s,.0259040371*l+.7827717662*m-.808675766*s};
 }
 private static final class Table {
  static final int[] cells=build(InkModel.rgb),measured=build(InkModel.dke);
  static int[] build(int[] inks){
   int[] cells=new int[32768];
   double[][] p=new double[6][];
   for(int i=0;i<6;i++)p[i]=lab(inks[i]);
   for(int i=0;i<cells.length;i++){
    int r=(i>>10)*255/31,g=(i>>5&31)*255/31,b=(i&31)*255/31;
    int c=r<<16|g<<8|b;double[] q=lab(c);
    int nearest=0;double min=10;
    for(int j=0;j<6;j++){
     double x=q[0]-p[j][0],y=q[1]-p[j][1],z=q[2]-p[j][2];
     double dist=x*x+y*y+z*z;
     if(inks==InkModel.dke)dist+=6*InkModel.residual(c,inks[j]);
     if(dist<min){nearest=j;min=dist;}
    }
    cells[i]=nearest;
   }
   return cells;
  }
 }
 static byte[] raster(int[] pixels,int mode,int strength,int edges,boolean manga){
  int w=FrameTools.width(pixels),h=pixels.length/w;
  byte[] raw=new byte[pixels.length/2];
  int[] row=new int[(w+2)*3],next=row.clone(),rgb=new int[3],k=Render.kernels[0];
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   int dir=y%2==0?1:-1;
   for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,c=pixels[i],pos=(x+1)*3,win=0;
    int rank=Render.bayer[(y&7)*8+(x&7)]*64+32;
    if(manga){
     int lum=Quality.luma(c);
     int level=Render.clip((lum-128)*125/100+128);
     win=level*4096>255*(2048+(rank-2048)*strength/100)?1:0;
    }else{
     int key=0;
     for(int a=0;a<3;a++){
      rgb[a]=Render.clip((c>>(16-a*8)&255)+row[pos+a]/1600);
      key=key<<5|(rgb[a]>>3);
     }
     win=InkModel.protect(c,rgb,(InkModel.useDke()?Table.measured:Table.cells)[key]&7);
     {
      int ink=InkModel.inks()[win];
      for(int j=0;j<12;j+=3){
       int dx=k[j]*dir,dy=k[j+1];
       if(x+dx<0||x+dx>=w||y+dy>=h)continue;
       int gate=Quality.gate(c,pixels[i+dy*w+dx],edges);
       int[] dest=dy==0?row:next;
       for(int a=0;a<3;a++)dest[pos+3*dx+a]+=(rgb[a]-(ink>>(16-8*a)&255))*strength*gate*k[j+2]/100;
      }
     }
    }
    pixels[i]=Photo.palette[win];raw[i/2]|=(byte)(Photo.codes[win]<<((i&1)==0?4:0));
   }
   int[] t=row;row=next;next=t;java.util.Arrays.fill(next,0);
  }
  return raw;
 }
}
