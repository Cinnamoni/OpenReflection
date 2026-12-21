// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Edge-confined cel smoothing and a calibrated, non-diffusing ink screen. */
final class CelShade {
 private static int ridge(int[] p,int i,int step,int lum){
  int a=Quality.luma(p[i-step])-lum,b=Quality.luma(p[i+step])-lum;
  return lum<128?Math.min(a,b):Math.min(-a,-b);
 }

 static void prepare(int[] p,int left,int top,int right,int bottom,int sharp,int clarity){
  prepare(p,left,top,right,bottom,sharp,clarity,0);
 }
 static void prepare(int[] p,int left,int top,int right,int bottom,int sharp,int clarity,int shadowCutoff){
  int w=FrameTools.width(p);
  int[] src=p.clone();
  for(int y=top;y<bottom;y++){
   FrameTools.checkpoint(y);
   for(int x=left;x<right;x++){
    int i=y*w+x,c=src[i],lum=Quality.luma(c);
    int r=c>>16&255,g=c>>8&255,b=c&255;
    int chroma=Cartoon.spread(r,g,b);
    int margin=Math.min(Math.min(x-left,right-1-x),Math.min(y-top,bottom-1-y));
    if(margin<1){p[i]=violet(r,g,b);continue;}
    // Opposite-side contrast distinguishes a stroke or glint from a step edge.
    if(lum<122||lum>218){
     int rise=Math.max(Math.max(ridge(src,i,1,lum),ridge(src,i,w,lum)),
                       Math.max(ridge(src,i,w-1,lum),ridge(src,i,w+1,lum)));
     if(lum>218&&chroma<=30&&rise>=42){p[i]=-1;continue;}
     if(lum<122&&rise>=32){
      boolean connected=Math.min(Math.min(Cartoon.distance(c,src[i-w]),Cartoon.distance(c,src[i+w])),
          Math.min(Cartoon.distance(c,src[i-1]),Cartoon.distance(c,src[i+1])))<20;
      if(lum<88&&chroma<46&&rise>=(connected?44:58))p[i]=0xff000000;
      else{
       int scale=256-Math.min(chroma>65?48:98,rise);
       p[i]=Ultra.rgb(r*scale>>8,g*scale>>8,b*scale>>8);
      }
      continue;
     }
    }
    // Admit second-ring samples only across matching inner neighbours.
    // This keeps the filter from crossing single-pixel outlines.
    boolean flat=margin>=2;
    int rr=0,gg=0,bb=0,total=0;
    for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
     int q=src[i+dy*w+dx],distance=Cartoon.distance(c,q);
     if(distance>16)flat=false;
     int weight=24-distance;
     if(weight<=0)continue;
     rr+=(q>>16&255)*weight;gg+=(q>>8&255)*weight;bb+=(q&255)*weight;total+=weight;
    }
    if(flat){
     for(int dy=-2;dy<=2;dy++)for(int dx=-2;dx<=2;dx++){
      if(Math.abs(dx)<2&&Math.abs(dy)<2)continue;
      int q=src[i+dy*w+dx],weight=12-Cartoon.distance(c,q);
      if(weight<=0)continue;
      rr+=(q>>16&255)*weight;gg+=(q>>8&255)*weight;bb+=(q&255)*weight;total+=weight;
     }
    }
    r=(rr+total/2)/total;g=(gg+total/2)/total;b=(bb+total/2)/total;
    // Smoothly boost red-blue chroma without tinting neutrals or peach.
    p[i]=violet(r,g,b);
   }
  }
  Quality.enhance(p,left,top,right,bottom,sharp/2,clarity/3,true,shadowCutoff);
 }

 private static int violet(int r,int g,int b){
  int amount=Math.min(64,Math.max(0,Math.min(r,b)-g));
  return Ultra.rgb(r+amount/8,g-amount/10,b+amount/8);
 }

 static void separate(int c,int[] weights){
  int r=c>>16&255,g=c>>8&255,b=c&255;
  InkModel.separate(c,weights);
  if(r>g+6&&r>b&&g>=b&&r>145){
   // Warm light fills. Shift a small fraction of yellow and black to
   // white, fading the adjustment near the boundary of the warm range.
   int soft=Math.min(64,Math.min(r-145,r-g-6));
   weights[1]+=weights[4];weights[4]=0;
   weights[2]+=weights[5];weights[5]=0;
   int lift=Math.min(weights[0],soft/5);
   int yellow=Math.min(weights[2]/4,soft/6);
   weights[0]-=lift;weights[2]-=yellow;weights[1]+=lift+yellow;
  }else if(Math.min(r,b)>g+6){
   // Pink and violet need only red, blue, white and black.
   weights[1]+=weights[2]+weights[5];weights[2]=weights[5]=0;
  }
 }

 static byte[] raster(int[] p,Panel table,int strength){
  Look.applyTable(p,table);
  int w=FrameTools.width(p);
  byte[] wire=new byte[p.length/2];
  int[] weights=new int[6];
  for(int i=0;i<p.length;i++){
   int x=i%w,y=i/w;
   if(x==0)FrameTools.checkpoint(y);
   separate(p[i],weights);
   // Fixed phase keeps flat fills even and never transports error across a line.
   int ink=Tetrahedral.ink(weights,ScreenTone.rank(x,y),strength);
   p[i]=Photo.palette[ink];
   wire[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
  }
  return wire;
 }
}
