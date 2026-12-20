package org.openreflection.handoff;
import java.util.Arrays;

// Independent Java implementation inspired by paperlesspaper/epdoptimize.
final class Paper {
 static final String[] names={"Sierra-3 RGB","Sierra-3 Lab","Sierra-3 Chroma"};
 static final int[] kernel={1,0,5,2,0,3,-2,1,2,-1,1,4,0,1,5,1,1,4,2,1,2,-1,2,2,0,2,3,1,2,2};
 static final double[] lin=new double[256];
 static {for(int i=0;i<256;i++)lin[i]=Colour.linear(i);}
 static double f(double t){return t>216./24389?Math.cbrt(t):t*841/108+4./29;}
 static double inv(double t){return t>6./29?t*t*t:(t-4./29)*108/841;}
 static int gamma(double x){return Render.clip((int)Math.round(255*(x<=.0031308?12.92*x:1.055*Math.pow(x,1./2.4)-.055)));}
 static int channel(int c,int k){return c>>(16-8*k)&255;}
 static void lab(int c,double[] out){
  double r=lin[channel(c,0)],g=lin[channel(c,1)],b=lin[c&255];
  double x=f((.4124564*r+.3575761*g+.1804375*b)/.95047);
  double y=f(.2126729*r+.7151522*g+.072175*b);
  double z=f((.0193339*r+.119192*g+.9503041*b)/1.08883);
  out[0]=116*y-16;out[1]=500*(x-y);out[2]=200*(y-z);
 }
 static int rgb(double l,double a,double b){
  double y=(l+16)/116,x=.95047*inv(y+a/500),z=1.08883*inv(y-b/200);y=inv(y);
  return Ultra.rgb(gamma(3.2404542*x-1.5371385*y-.4985314*z),gamma(-.969266*x+1.8760108*y+.041556*z),gamma(.0556434*x-.2040259*y+1.0572252*z));
 }
 static void tone(int[] p,Look v,int[] inks){
  if(v.ev==0&&v.curve==0&&v.range==0)return;
  double[] q=new double[3];lab(inks[0],q);double low=q[0];lab(inks[1],q);double high=q[0];
  double gain=Math.pow(2,v.ev/10.);
  int[] table=new int[256];
  for(int i=0;i<256;i++)table[i]=gamma(lin[i]*gain);
  for(int i=0;i<p.length;i++){
   int c=p[i];if(v.ev!=0)c=Ultra.rgb(table[channel(c,0)],table[channel(c,1)],table[c&255]);
   if(v.curve!=0||v.range!=0){
    lab(c,q);double t=q[0]/100;
    t+=v.curve*.01*t*(1-t)*(2*t-1);
    double l=100*t+v.range*.01*(low+(high-low)*t-100*t);
    c=rgb(l,q[1],q[2]);
   }
   p[i]=c;
  }
 }
 // Project onto the convex hull of six measured inks using line searches
 // along feasible directions. Cache bounded 5-bit RGB cells per render.
 static int project(int c,int[] inks){
  double r=channel(c,0),g=channel(c,1),b=c&255;
  double x=channel(inks[0],0),y=channel(inks[0],1),z=inks[0]&255;
  for(int step=0;step<16;step++){
   double dx=0,dy=0,dz=0,best=.01;
   for(int index=0;index<6;index++){int ink=inks[index];
    double u=channel(ink,0)-x,v=channel(ink,1)-y,w=(ink&255)-z;
    double d=u*(r-x)+v*(g-y)+w*(b-z);
    if(d>best){best=d;dx=u;dy=v;dz=w;}
   }
   if(best<=.01)break;
   double t=Math.min(1,best/(dx*dx+dy*dy+dz*dz));
   x+=t*dx;y+=t*dy;z+=t*dz;
  }
  return Ultra.rgb((int)Math.round(x),(int)Math.round(y),(int)Math.round(z));
 }
 static int key(int c){return (c>>9&31744)|(c>>6&992)|(c>>3&31);}
 static int center(int key){return Ultra.rgb((key>>10)*255/31,(key>>5&31)*255/31,(key&31)*255/31);}
 static int match(int c,int mode,int[] inks,double[][] labs,double[] q){
  if(mode!=11)lab(c,q);
  double best=Double.MAX_VALUE;int pick=0;
  for(int i=0;i<6;i++){
   double d=0;
   for(int j=0;j<3;j++){
    double delta=mode==11?channel(c,j)-channel(inks[i],j):q[j]-labs[i][j];
    d+=delta*delta*(mode==13&&j>0?1.8:1);
   }
   if(inks==InkModel.dke&&mode!=11)d+=24000*InkModel.residual(c,inks[i]);
   if(d<best){best=d;pick=i;}
  }
  return pick;
 }
 static boolean[] protect(int[] p,int w){
  boolean[] mask=new boolean[p.length];
  for(int i=0;i<p.length;i++){
   int same=0,edge=0;
   for(int j:newOffsets) {
    int n=i+(Math.abs(j)==2?j/2*w:j);
    if(n<0||n>=p.length||Math.abs(n%w-i%w)>1)continue;
    int delta=0;
    for(int k=0;k<3;k++)delta=Math.max(delta,Math.abs(channel(p[i],k)-channel(p[n],k)));
    if(delta<7)same++;if(delta>=60)edge++;
   }
   mask[i]=same>=1&&edge>=1;
  }
  return mask;
 }
 static final int[] newOffsets={-1,1,-2,2};
 static byte[] raster(int[] p,Look v,int[] inks){
  int w=FrameTools.width(p),h=p.length/w;
  int black=Quality.luma(inks[0]),white=Quality.luma(inks[1]);
  int[] gamut=new int[32768],nearest=new int[32768];
  double[][] labs=new double[6][3];for(int i=0;i<6;i++)lab(inks[i],labs[i]);
  double[] q=new double[3];float[] value=new float[3];
  float[][] rows=new float[3][3*w];
  byte[] out=new byte[p.length/2];
  boolean[] mask=v.protect?protect(p,w):null;
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   int dir=y%2==0?1:-1;
   for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,c=p[i],key=key(c);
    if(gamut[key]==0)gamut[key]=project(center(key),inks);
    boolean locked=mask!=null&&mask[i];
    int adjusted=0;
    for(int k=0;k<3;k++){
     value[k]=channel(gamut[key],k)+(locked?0:rows[0][3*x+k]);
     adjusted=adjusted<<8|Render.clip(Math.round(value[k]));
    }
    int idx=key(adjusted);
    if(nearest[idx]==0)nearest[idx]=1+match(center(idx),v.auto?13:v.mode,inks,labs,q);
    int win=nearest[idx]-1;
    boolean gray=SpectraRange.neutral(c);
    if(gray){
     int target=Math.max(black,Math.min(white,Quality.luma(c)));
     float residual=(54*rows[0][3*x]+183*rows[0][3*x+1]+19*rows[0][3*x+2])/256f;
     float grayValue=target+(locked||target==black||target==white?0:residual);
     win=2*grayValue>=white+black?1:0;
     float error=grayValue-(win==0?black:white);
     for(int k=0;k<3;k++)value[k]=channel(inks[win],k)+error;
    }
    p[i]=Photo.palette[win];out[i/2]|=(byte)(Photo.codes[win]<<((i&1)==0?4:0));
    if(locked||v.strength==0)continue;
    for(int j=0;j<kernel.length;j+=3){
     int nx=x+dir*kernel[j],dy=kernel[j+1];
     if(nx<0||nx>=w||y+dy>=h)continue;
     int dest=(y+dy)*w+nx;if(mask!=null&&mask[dest])continue;
     float weight=kernel[j+2]*v.strength*Quality.gate(c,p[dest],v.edges())/320000f;
     for(int k=0;k<3;k++)rows[dy][3*nx+k]+=(value[k]-channel(inks[win],k))*weight;
    }
   }
   float[] first=rows[0];rows[0]=rows[1];rows[1]=rows[2];rows[2]=first;Arrays.fill(first,0);
  }
  return out;
 }
}
