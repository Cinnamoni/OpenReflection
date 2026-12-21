package org.openreflection.handoff;

final class Scene {
 static int ramp(int v,int range){return Math.min(100,Math.max(0,v*100/range));}
 static int mix(int a,int b,int weight){return a+(b-a)*weight/100;}
 static int blend(int a,int b,int weight){
  int result=0xff000000;
  for(int k=0;k<=16;k+=8)result|=mix(a>>k&255,b>>k&255,weight)<<k;
  return result;
 }
 static int tone(int c,boolean portrait){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  int chroma=Cartoon.spread(r,g,b);
  int warm=ramp(r-b,32)*ramp(r-g+8,20)*ramp(g-b+14,22)/10000;
  int green=ramp(g-Math.max(r,b),40),blue=ramp(b-r,60)*ramp(b-g+8,25)/100;
  int room=ramp(255-chroma,110)*ramp(chroma,36)/100;
  int sat=portrait?mix(106,96,warm):110+(green*8+blue*6-warm*8)/100;
  int lift=portrait?Math.min(l,255-l)*10/100:Math.min(l,Math.max(0,128-l))/12;
  if(portrait)lift=lift*(160-l/2)/100;
  // Preserve the channel ratios near highlights by limiting the lift.
  lift=Math.min(lift,255-Math.max(r,Math.max(g,b)));
  return Render.adjust(c,100+(sat-100)*room/100,100,lift);
 }
 static void prepare(int[] p,int left,int top,int right,int bottom,int sharp,int clarity,boolean portrait){
  prepare(p,left,top,right,bottom,sharp,clarity,portrait,0);
 }
 static void prepare(int[] p,int left,int top,int right,int bottom,int sharp,int clarity,boolean portrait,int shadowCutoff){
  int w=FrameTools.width(p);
  for(int y=top;y<bottom;y++)for(int x=left;x<right;x++){
   int i=y*w+x;p[i]=tone(p[i],portrait);
  }
  int[] base=p.clone();
  Quality.enhance(p,left,top,right,bottom,portrait?sharp:sharp*6/5,portrait?clarity/2:clarity*3/2,false,shadowCutoff);
  for(int y=top+1;y<bottom-1;y++)for(int x=left+1;x<right-1;x++){
   int i=y*w+x,c=base[i],peak=0;
   int rr=0,gg=0,bb=0,sum=0;
   for(int dy=-w;dy<=w;dy+=w)for(int j=i+dy-1;j<=i+dy+1;j++){
    int q=base[j],d=Cartoon.distance(c,q);
    peak=Math.max(peak,d);
    int weight=Math.max(0,20-d);
    rr+=weight*(q>>16&255);gg+=weight*(q>>8&255);bb+=weight*(q&255);sum+=weight;
   }
   int smooth=0xff000000|(rr+sum/2)/sum<<16|(gg+sum/2)/sum<<8|(bb+sum/2)/sum;
   int texture=ramp(peak-4,portrait?30:18);
   int softened=blend(c,smooth,portrait?65:38);
   // Keep flat regions quiet and reserve sharpening for real transitions.
   p[i]=blend(softened,p[i],texture);
  }
 }
 static byte[] raster(int[] p,Panel panel,int strength,int edge){
  return panel==null?Render.raster(p,1,strength,edge):panel.raster(p,strength,edge);
 }
}
