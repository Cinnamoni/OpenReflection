package org.openreflection.handoff;

// Half-scale radius-one Kuwahara with a shared quadrant for all channels.
final class Kuwahara {
 static int average(int a,int b,int c,int d){
  int rb=(a&0xff00ff)+(b&0xff00ff)+(c&0xff00ff)+(d&0xff00ff)+0x20002;
  int g=(a&0xff00)+(b&0xff00)+(c&0xff00)+(d&0xff00)+0x200;
  return 0xff000000|(rb>>2&0xff00ff)|(g>>2&0xff00);
 }
 static int block(int[] p,int i,int w){
  return average(p[i],p[i+1],p[i+w],p[i+w+1]);
 }
 static int quadrant(int[] small,int x,int y,int w,int h){
  int i=y*w+x,a=small[i],best=a,min=Integer.MAX_VALUE;
  for(int dy=-1;dy<=1;dy+=2)for(int dx=-1;dx<=1;dx+=2){
   if(x+dx<0||x+dx>=w||y+dy<0||y+dy>=h)continue;
   int b=small[i+dx],c=small[i+dy*w],d=small[i+dy*w+dx],score=0;
   for(int k=0;k<24;k+=8){
    int u=a>>k&255,v=b>>k&255,s=c>>k&255,t=d>>k&255;
    int sum=u+v+s+t;
    score+=4*(u*u+v*v+s*s+t*t)-sum*sum;
   }
   if(score<min){best=average(a,b,c,d);min=score;}
  }
  return best;
 }
 static void filter(int[] p,int l,int t,int r,int b){
  int stride=FrameTools.width(p);
  l=(l+1)&~1;t=(t+1)&~1;
  int w=(r-l)/2,h=(b-t)/2;
  if(w<=0||h<=0)return;
  int[] small=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)
   small[y*w+x]=block(p,(t+y*2)*stride+l+x*2,stride);
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=(t+y*2)*stride+l+x*2;
   p[i]=p[i+1]=p[i+stride]=p[i+stride+1]=quadrant(small,x,y,w,h);
  }
 }
 // Three levels per channel, then approximate each tone with a pair of panel inks.
 static int level(int v,int rank,int strength){
  int n=(v*2*100+12750+(63-2*rank)*strength*2)/25500;
  return (255*n+1)/2;
 }
 static byte[] render(int[] p,Panel map,int strength){
  int w=FrameTools.width(p),h=p.length/w;
  int[] pairs=new int[27];
  for(int i=0;i<27;i++)pairs[i]=ScreenTone.mix((i/9*255+1)/2,(i/3%3*255+1)/2,(i%3*255+1)/2);
  byte[] raw=new byte[p.length/2];
  for(int y=0;y<h;y+=2)for(int x=0;x<w;x+=2){
   int i=y*w+x,c=block(p,i,w);
   if(map!=null)c=map.mapped(c);
   int rank=Render.bayer[(y/2&7)*8+(x/2&7)];
   int r=level(c>>16&255,rank,strength),g=level(c>>8&255,rank,strength),b=level(c&255,rank,strength);
   int pair=pairs[(r+1)/128*9+(g+1)/128*3+(b+1)/128];
   int threshold=Render.bayer[(x/2&7)*8+((y/2+3)&7)];
   int win=(pair>>6)*100>3276800+(2*threshold-63)*512*strength?pair>>3&7:pair&7;
   p[i]=p[i+1]=p[i+w]=p[i+w+1]=Photo.palette[win];
   raw[i/2]=raw[(i+w)/2]=(byte)(Photo.codes[win]*17);
  }
  return raw;
 }
}
