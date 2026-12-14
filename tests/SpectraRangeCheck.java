package org.openreflection.handoff;
import java.util.Arrays;

class SpectraRangeCheck {
 public static void main(String[] args){
  for(int i=0;i<=0xffffff;i++){
   int input=0xff000000|i,c=SpectraRange.map(input);
   int r=c>>16&255,g=c>>8&255,b=c&255;
   assert Math.abs(r-g)+b<=255;
   if(SpectraRange.neutral(input))assert r==g&&g==b;
   else if(Math.abs((i>>16)-(i>>8&255))+(i&255)<=255)assert c==input;
  }
  Panel[] tables={Panel.dawn()};
  int[] p=new int[19200];
  Look v=new Look();Look.frameDefault(v,false);v.auto=false;
  for(int mode:new int[]{0,1,2,3,4,9,20,34,11,12,13}){
   v.mode=mode;
   for(int i=0;i<p.length;i++){
    int y=i/120;
    p[i]=i%120<60?0xffd92489:y<40?0xff11171a:y<80?0xff817e81:y<120?0xfffaf6f7:-1;
   }
   v.renderColor(p,tables,Studio.PAPER);
   for(int i=0;i<p.length;i++)if(i%120>=60){
    assert p[i]==Photo.palette[0]||p[i]==Photo.palette[1]:mode;
    if(i/120>=120)assert p[i]==-1:mode;
   }
   if(v.sierra())continue;
   for(int input:new int[]{0xffff00ff,0xff00ffff}){
    Arrays.fill(p,input);
    byte[] out=v.renderColor(p,tables,Studio.PAPER);
    int blue=0;
    for(int i=0;i<p.length;i++){
     int k=p[i]==Photo.palette[4]?4:input==0xffff00ff?3:5;
     assert p[i]==Photo.palette[k]:mode;
     assert ((out[i/2]>>((1-i%2)*4))&15)==Photo.codes[k];
     if(k==4)blue++;
    }
    assert Math.abs(blue-p.length/2)<p.length/50:mode;
   }
  }
  for(int i=0;i<p.length;i++)p[i]=0xff000000|(i*235691&0xffffff);
  Look.frameDefault(v,true);
  assert Arrays.equals(v.renderColor(p.clone(),tables,Studio.PAPER),tables[0].raster(p.clone(),100,0));
  Look.frameDefault(v,false);
  assert Arrays.equals(v.renderColor(p.clone(),tables,Studio.PAPER),Render.raster(p.clone(),0,100,0));
  System.out.println("Full RGB hull, neutral boundaries, saturated ink coverage and Default routing passed");
 }
}
