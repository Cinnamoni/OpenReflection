package org.openreflection.handoff;
import java.util.Arrays;
final class Photo {
 static final int W=1200,H=1600,PART=60000;
 static final int[] palette={0xff000000,0xffffffff,0xffffff00,0xffff0000,0xff0000ff,0xff00ff00};
 static final int[] codes={0,1,2,3,5,6};
 static byte[] raster(int[] pixels){
  if(pixels.length!=W*H)throw new IllegalArgumentException();
  byte[] raw=new byte[W*H/2];
  int[] row=new int[(W+2)*3],next=row.clone(),rgb=new int[3];
  for(int y=0,i=0;y<H;y++){
   FrameTools.checkpoint(y);
   for(int x=0;x<W;x++,i++){
    int pos=3*x+3;
    for(int a=0;a<3;a++)rgb[a]=Math.max(0,Math.min(255,((pixels[i]>>(16-8*a))&255)+row[pos+a]/16));
    int best=Integer.MAX_VALUE,k=0;
    for(int n=0;n<6;n++){
     int color=palette[n],r=rgb[0]-((color>>16)&255),g=rgb[1]-((color>>8)&255),b=rgb[2]-(color&255);
     int score=r*r+g*g+b*b;
     if(score<best){best=score;k=n;}
    }
    pixels[i]=palette[k];raw[i/2]|=(byte)(codes[k]<<((i&1)==0?4:0));
    for(int a=0;a<3;a++){
     int q=pos+a,e=rgb[a]-((pixels[i]>>(16-8*a))&255);
     row[q+3]+=7*e;next[q-3]+=3*e;next[q]+=5*e;next[q+3]+=e;
    }
   }
   int[] t=row;row=next;next=t;Arrays.fill(next,0);
  }
  return raw;
 }
 private byte[] out;
 private int bits;
 private void emit(int v,int n){
  for(int b=n-1;b>=0;b--){out[bits/8]|=(byte)(((v>>>b)&1)<<(7-(bits&7)));bits++;}
 }
 private static int key(byte[] a,int i){return ((a[i]&255)<<8)|(a[i+1]&255);}
 static int crc(byte[] raw){
  int c=0;for(byte b:raw){c^=b&255;for(int j=0;j<8;j++)c=(c>>>1)^((c&1)==1?0x8408:0);}
  return c;
 }
 // Heatshrink with a 2048-byte history and up to 16 bytes per match.
 byte[] encode(byte[] raw){
  int end=2048+raw.length;
  byte[] data=new byte[end+1];System.arraycopy(raw,0,data,2048,raw.length);
  int[] head=new int[65536],prev=new int[end];Arrays.fill(head,-1);
  for(int i=0;i<2048;i++){int k=key(data,i);prev[i]=head[k];head[k]=i;}
  bits=0;out=new byte[(raw.length*9+7)/8+2];
  for(int i=2048;i<end;){
   int max=Math.min(16,end-i),best=1,distance=0;
   if(max>=3)for(int j=head[key(data,i)];j>=i-2048;j=prev[j]){
    int n=2;while(n<max&&data[j+n]==data[i+n])n++;
    if(n>best&&n>=3){best=n;distance=i-j;}
    if(n==max)break;
   }
   if(best==1)emit(256|(data[i]&255),9);
   else emit(((distance-1)<<4)|(best-1),16);
   while(best-->0){int k=key(data,i);prev[i]=head[k];head[k]=i++;}
  }
  int c=crc(raw),size=(bits+7)/8;out[size]=(byte)(c>>8);out[size+1]=(byte)c;
  return Arrays.copyOf(out,size+2);
 }
 static int count(byte[] data){return (data.length+PART-1)/PART;}
 static byte[] message(byte[] data,int part){
  if(part<0||part>count(data))throw new IllegalArgumentException();
  if(part==count(data))return new byte[]{5,4,1,2,0,10};
  int start=part*PART,n=Math.min(PART,data.length-start);
  int h=n<128?8:n<256?9:10;
  byte[] msg=Arrays.copyOf(new byte[]{5,4,1,2,0,6,6},h+n);
  if(n<128)msg[7]=(byte)n;
  else{msg[7]=(byte)(n<256?129:130);if(n>=256)msg[8]=(byte)(n>>8);msg[h-1]=(byte)n;}
  System.arraycopy(data,start,msg,h,n);return msg;
 }
 static byte[] fragment(byte[] msg,int index,int limit){
  int size=limit-1,off=index*size,n=Math.min(size,msg.length-off);
  if(n<=0||off<0)throw new IllegalArgumentException();
  byte[] p=new byte[n+1];p[0]=(byte)((index&7)|(off+n<msg.length?32:0));
  System.arraycopy(msg,off,p,1,n);return p;
 }
}
