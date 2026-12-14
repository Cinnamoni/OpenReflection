package org.openreflection.handoff;

final class Orchid {
 // Smooth masks avoid a hard seam where blue-violet crosses the red/green axis.
 static float fade(int n,int span){
  if(n<=0)return 0;
  if(n>=span)return 1;
  float t=(float)n/span;return t*t*(3-2*t);
 }
 static int tone(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255;
  int blue=b-g,red=r-g,shared=Math.min(red,blue);
  if(blue<=0||red<=-12||r<=30)return c;
  // Carry some red into blue-lit lavender. Trade blue for red gradually,
  // retaining diffuse white for modelling and avoiding extra black ink.
  float violet=fade(blue-16,70)*fade(red+12,22)*fade(b-r-8,66)
      *fade(r-30,54)*(1-.65f*fade(red-20,65));
  float pink=fade(shared-5,52)*fade(r-42,90);
  if(violet+pink==0)return c;
  float gain=Math.min(32,blue*.29f)*violet;
  float rich=pink*Math.min(1,g/42f);
  return Ultra.rgb(Math.round(r+gain+8*pink),Math.round(g+gain*.08f-rich*Math.min(14,g*.12f)),
                   Math.round(b-gain*.32f+3*pink));
 }
 // Spread opposite pigments from opposite ends of the same ordered screen.
 static int ink(int c,int rank,int strength){
  int r=c>>16&255,g=c>>8&255,b=c&255;
  int t=25500+(2*rank-255)*strength;
  if(g>=Math.min(r,b)){
   int pair=ScreenTone.mix(r,g,b);
   return (pair>>6)*200>256*(t+100)?pair>>3&7:pair&7;
  }
  int red=r-g,blue=b-g,sum=red+blue;
  // Compress excess chroma proportionally, reserving the neutral floor for white.
  int scale=Math.max(255-g,sum);
  int a=(red*(255-g)*200+scale/2)/scale;
  int z=(blue*(255-g)*200+scale/2)/scale;
  // Keep the combined colour coverage fixed. Favour warm magenta in the
  // luminous midtones, tapering to the exact 50/50 native magenta endpoint.
  float magenta=fade(Math.min(red,blue)-30,105)*fade(g,36)*fade(175-g,74)
      *fade(104-Math.abs(red-blue),90);
  int shift=Math.round((a+z)*.052f*magenta);
  a+=shift;z-=shift;
  if(t<a)return 3;
  if(t>=51000-z)return 4;
  // Re-rank the remaining slots so white and black are interleaved.
  int space=51000-a-z;
  if(space<=g*200)return 1;
  int u=t-a;
  return (u*2%space)<g*200?1:0;
 }
 static byte[] raster(int[] p,Panel map,int strength){
  int width=FrameTools.width(p);
  byte[] raw=new byte[p.length/2];
  for(int i=0;i<p.length;i++){
   int c=map==null?p[i]:map.mapped(p[i]);
   int k=ink(c,ScreenTone.rank(i%width,i/width),strength);
   p[i]=Photo.palette[k];
   raw[i/2]|=(byte)(Photo.codes[k]<<((i&1)==0?4:0));
  }
  return raw;
 }
}
