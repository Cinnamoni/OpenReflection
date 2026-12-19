// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Photo-derived ordered screens. All buffers belong to one render. */
final class Fractal {
 static final int ADAPTIVE=44, MINIATURE=45;
 static final String[] names={"Fractal Adaptive","Fractal Miniature"};
 static boolean valid(int mode){return mode==ADAPTIVE||mode==MINIATURE;}

 private final int width,height;
 private final boolean adaptive;
 private final int[] source;
 private final byte[] ranks;
 private final int[] thumb=new int[64*64];
 private final int[][] masks=new int[33*33][];

 static byte[] screen(int[] pixels,int mode,int size){
  return new Fractal(pixels,mode,Math.max(4,Math.min(32,size))).ranks;
 }

 private Fractal(int[] pixels,int mode,int size){
  source=pixels;width=FrameTools.width(source);height=source.length/width;
  adaptive=mode==ADAPTIVE;
  ranks=new byte[source.length];
  // Area average the framed, calibrated photo before any ink replaces it.
  int[] count=new int[thumb.length];
  for(int y=0;y<height;y++){
   FrameTools.checkpoint(y);
   int row=(64*y/height)*64;
   for(int x=0;x<width;x++){
    int bin=row+64*x/width;
    thumb[bin]+=Quality.luma(source[y*width+x]);
    count[bin]++;
   }
  }
  for(int i=0;i<thumb.length;i++)thumb[i]/=Math.max(1,count[i]);
  for(int y=0;y<height;y+=size){
   FrameTools.checkpoint(0);
   for(int x=0;x<width;x+=size)
    tile(x,y,Math.min(size,width-x),Math.min(size,height-y));
  }
 }

 // A binary silhouette partitions dark and light ink ranks. Order within
 // each half retains tonal detail. Flat photos fall back to dispersed dots.
 private int[] mask(int w,int h){
  int key=w*33+h;
  if(masks[key]!=null)return masks[key];
  int n=w*h,sum=0,low=255,high=0;
  int[] tone=new int[n];
  for(int i=0;i<n;i++){
   int x=i%w,y=i/w,total=0,samples=0;
   for(int v=64*y/h;v<64*(y+1)/h;v++)
    for(int u=64*x/w;u<64*(x+1)/w;u++){total+=thumb[v*64+u];samples++;}
   int l=tone[i]=total/samples;
   low=Math.min(low,l);high=Math.max(high,l);sum+=l;
  }
  long[] order=new long[n];
  for(int i=0;i<n;i++){
   int x=i%w,y=i/w;
   int spread=ScreenTone.rank(x,y);
   int bit=tone[i]*n<sum?0:1;
   int score=spread;
   if(high-low>=8){
    int shape=bit*256+tone[i];
    score=adaptive?4*spread+shape:shape*16+spread;
   }
   // Break ties in cells larger than the 16 x 16 dispersion matrix.
   order[i]=((long)score<<24)|((long)ScreenTone.rank(x>>4,y>>4)<<12)|i;
  }
  Arrays.sort(order);
  int[] out=new int[n];
  for(int i=0;i<n;i++)out[(int)order[i]&4095]=i;
  return masks[key]=out;
 }

 // Stop subdividing at fine detail. RGB range catches equal-luma edges.
 private boolean split(int x,int y,int w,int h){
  int threshold=Math.max(w,h)>8?26:Math.max(w,h)>4?48:85;
  int r0=255,g0=255,b0=255,r1=0,g1=0,b1=0;
  for(int v=y;v<y+h;v++)for(int u=x;u<x+w;u++){
   int c=source[v*width+u],r=c>>16&255,g=c>>8&255,b=c&255;
   r0=Math.min(r0,r);g0=Math.min(g0,g);b0=Math.min(b0,b);
   r1=Math.max(r1,r);g1=Math.max(g1,g);b1=Math.max(b1,b);
   if(r1-r0>threshold||g1-g0>threshold||b1-b0>threshold)return true;
  }
  return false;
 }

 private void tile(int x,int y,int w,int h){
  if(adaptive&&w>=4&&h>=4&&split(x,y,w,h)){
   int a=w/2,b=h/2;
   tile(x,y,a,b);tile(x+a,y,w-a,b);
   tile(x,y+b,a,h-b);tile(x+a,y+b,w-a,h-b);
   return;
  }
  int[] order=mask(w,h);
  int orientation=adaptive?((x*73856093)^(y*19349663))>>>29:0;
  // Distribute fractional coverage across neighbouring small cells so
  // e.g. 2 x 2 cells aren't limited to five apparent tones.
  int phase=ScreenTone.rank(x/w,y/h);
  for(int v=0;v<h;v++)for(int u=0;u<w;u++){
   int a=(orientation&1)==0?u:w-1-u,b=(orientation&2)==0?v:h-1-v;
   int index=w==h&&(orientation&4)!=0?a*w+b:b*w+a;
   ranks[(y+v)*width+x+u]=(byte)((256*order[index]+phase)/(w*h));
  }
 }
}
