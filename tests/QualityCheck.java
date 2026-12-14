package org.openreflection.handoff;
import java.util.Arrays;
class QualityCheck {
 public static void main(String[] args){
  int[] pixels=Quality.resize(2,1,(y,r)->{r[0]=0xffff0000;r[1]=0xff0000ff;},600,800.5,1,true);
  assert pixels[800*1200+599]==0xff0000ff;
  assert pixels[800*1200+600]==0xffff0000;
  assert pixels[800*1200+601]==-1;
  int[] samples=new int[100];
  for(int i=0;i<100;i++)samples[i]=(i%2==0)?-1:0xff000000;
  int m=new Quality.Tap(100,50,.25).apply(samples,0,1)&255;
  assert Math.abs(m-128)<=1;
  Arrays.fill(pixels,0xff808080);
  Quality.enhance(pixels,0,0,1200,1600,65,20);
  for(int c:pixels)assert c==0xff808080;
  pixels[2405]=0xff909090;
  Quality.enhance(pixels,0,0,10,10,65,0);
  assert (pixels[2405]&255)>144;
  int prev=pixels[2405]&255;
  Quality.enhance(pixels,0,0,10,10,0,20);
  assert (pixels[2405]&255)>prev;
  assert Quality.gate(-1,0xff000000,70)==30;
  assert Quality.gate(-1,-1,70)==100;
  int[] palette=new int[16];
  for(int i=0;i<6;i++)palette[Photo.codes[i]]=Photo.palette[i];
  for(int mode=0;mode<6;mode++){
   for(int i=0;i<pixels.length;i++)pixels[i]=0xff000000|(i*78543&0xffffff);
   byte[] raw=Render.raster(pixels,mode,100,70);
   for(int i=0;i<pixels.length;i++)assert pixels[i]==palette[(raw[i/2]>>((i%2==0)?4:0))&15];
  }
  System.out.println("Resize, detail, edge gate and six full raster preview checks passed");
 }
}
