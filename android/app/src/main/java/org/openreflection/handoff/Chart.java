package org.openreflection.handoff;
import java.util.Arrays;
final class Chart {
 static int ink(int n){return (n%6+n/6)%6;}
 static byte[] make(){
  byte[] out=new byte[Studio.SIZE];
  for(int y=0;y<1600;y++)for(int x=0;x<1200;x+=2){
   int u=x-60,v=y-80;
   int id=u<0||u>=1080||v<0||v>=1440?1:
     u%180<6||u%180>=174||v%360<6||v%360>=354?0:
     u%180<16||u%180>=164||v%360<16||v%360>=344?1:ink(v/360*6+u/180);
   out[y*600+x/2]=(byte)(17*Photo.codes[id]);
  }
  return out;
 }
 static int[] estimate(int[] patches){
  int[] out=new int[6],values=new int[4];
  for(int k=0;k<6;k++){
   out[k]=0xff000000;
   for(int s=0;s<=16;s+=8){
    for(int i=0;i<24;i++)if(ink(i)==k)values[i/6]=Ultra.ch(patches[i],s);
    Arrays.sort(values);
    if(values[3]-values[0]>65)throw new IllegalArgumentException("Uneven lighting or missed patches");
    out[k]|=((values[1]+values[2])/2)<<s;
   }
  }
  if(Quality.luma(out[1])-Quality.luma(out[0])<55)throw new IllegalArgumentException("Low contrast");
  for(int i=2;i<6;i++){
   int r=Ultra.ch(out[i],16),g=Ultra.ch(out[i],8),b=out[i]&255;
   if((i==2?Math.min(r,g)-b:i==3?r-Math.max(g,b):i==4?b-Math.max(r,g):g-Math.max(r,b))<5)
    throw new IllegalArgumentException("Check chart orientation and lighting");
  }
  return out;
 }
 // Bounded inverse correction for legacy colour paths. Neutral ink anchors
 // handle paper tint and the dominant channel pair selects a chromatic anchor.
 static int correct(int c,int[] inks){
  int r=Ultra.ch(c,16),g=Ultra.ch(c,8),b=c&255,l=Quality.luma(c);
  int k=r>b&&g>b&&Math.abs(r-g)<40?2:r>=g&&r>=b?3:b>=g?4:5;
  int sat=Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b)),out=0xff000000;
  for(int s=0;s<=16;s+=8){
   int neutral=(error(inks,0,s)*(255-l)+error(inks,1,s)*l)/255;
   int move=(neutral*(255-sat)+error(inks,k,s)*sat)/510;
   out|=Render.clip(Ultra.ch(c,s)+Math.max(-22,Math.min(22,move)))<<s;
  }
  return out;
 }
 static int error(int[] inks,int k,int s){return Ultra.ch(Studio.PAPER[k],s)-Ultra.ch(inks[k],s);}
}
