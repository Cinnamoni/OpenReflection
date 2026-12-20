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
 // Bias calibrated coverage toward warm magenta without changing
 // the combined red and blue area or introducing a second tone curve.
 static int ink(int c,int rank,int strength,int[] weights){
  InkModel.separate(c,weights);
  int r=c>>16&255,g=c>>8&255,b=c&255;
  int red=r-g,blue=b-g;
  float magenta=fade(Math.min(red,blue)-30,105)*fade(g,36)*fade(175-g,74)
      *fade(104-Math.abs(red-blue),90);
  int shift=Math.min(weights[4],Math.round((weights[3]+weights[4])*.052f*magenta));
  weights[3]+=shift;weights[4]-=shift;
  return Tetrahedral.ink(weights,rank,strength);
 }
 static byte[] raster(int[] p,Panel map,int strength){
  int width=FrameTools.width(p);
  int[] weights=new int[6];
  byte[] raw=new byte[p.length/2];
  for(int i=0;i<p.length;i++){
   int c=map==null?p[i]:map.mapped(p[i]);
   int k=ink(c,ScreenTone.rank(i%width,i/width),strength,weights);
   p[i]=Photo.palette[k];
   raw[i/2]|=(byte)(Photo.codes[k]<<((i&1)==0?4:0));
  }
  return raw;
 }
}
