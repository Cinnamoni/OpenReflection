package org.openreflection.handoff;
import java.io.*;
import java.util.*;
import java.util.zip.CRC32;

final class Studio {
 // OpenInk 2 synthetic RGB anchors in wire palette order. These are estimates.
 static final int[] PAPER={0xff303030,0xffe0e0e0,0xffe0c040,0xffb04040,0xff405880,0xff407048};
 static final int SIZE=1200*1600/2;
 static byte[] chart(){
  byte[] raw=new byte[SIZE];
  for(int i=0;i<SIZE;i++){
   int n=(i/600*3/1600)*2+(i%600)/300;
   raw[i]=(byte)(Photo.codes[n]*17);
  }
  return raw;
 }
 static int[] preview(byte[] raw,int[] palette){
  if(raw.length!=SIZE)throw new IllegalArgumentException();
  return unpack(raw,palette);
 }
 static int[] unpack(byte[] raw,int[] palette){
  return unpack(raw,palette,new int[2*raw.length]);
 }
 static int[] unpack(byte[] raw,int[] palette,int[] out){
  if(out.length!=2*raw.length)throw new IllegalArgumentException();
  int[] colors=new int[16];
  for(int i=0;i<6;i++)colors[Photo.codes[i]]=palette[i];
  RenderWorkers.ranges(raw.length,2L*raw.length,(start,end)->decode(raw,colors,out,start,end));
  return out;
 }
 private static void decode(byte[] raw,int[] colors,int[] out,int from,int to){
  for(int i=from;i<to;i++){
   if((i&4095)==0)FrameTools.checkpoint(0);
   int a=colors[(raw[i]&255)>>4],b=colors[raw[i]&15];
   if(a==0||b==0)throw new IllegalArgumentException();
   out[2*i]=a;out[2*i+1]=b;
  }
 }
 static int clamp(int a,int max){return Math.max(-max,Math.min(max,a));}
 static class Plan {
  Profile profile;
  int red,green,blue,light,sat,sharp,clarity,strength,contrast;
 }
 static int percentile(int[] bins,int count){
  for(int i=0;i<256;i++)if((count-=bins[i])<=0)return i;
  return 255;
 }
 // Sample a framed crop. Local colour repetition suggests cel shading.
 static Plan analyse(int[] p,int w,int h){
  int n=w*h,warm=0,flat=0,edges=0,gray=0,rSum=0,gSum=0,bSum=0;
  long chroma=0;int[] hist=new int[256];
  for(int i=0;i<n;i++){
   int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
   int d=Cartoon.spread(r,g,b);hist[l]++;chroma+=d;
   if(i%w>0&&i>=w){
    int step=Math.max(Cartoon.distance(c,p[i-1]),Cartoon.distance(c,p[i-w]));
    if(step<=3)flat++;if(step>=45)edges++;
   }
   if(l>30&&l<235&&r>g+6&&g>=b&&r-b>15&&r-b<120&&Math.abs(i%w-w/2)<w*.32)warm++;
   if(l>65&&l<235&&d<34){rSum+=r;gSum+=g;bSum+=b;gray++;}
  }
  Plan a=new Plan();
  int mid=percentile(hist,(n+1)/2),lo=percentile(hist,n/20+1),hi=percentile(hist,n*95/100);
  a.profile=flat>n*.55&&edges>n*.012?Profile.ANIME:warm>n*.105?Profile.PEOPLE:Profile.NATURE;
  if(gray>n/16){
   int mean=(rSum+gSum+bSum)/3;
   a.red=clamp((mean-rSum)/gray,12);a.green=clamp((mean-gSum)/gray,12);a.blue=clamp((mean-bSum)/gray,12);
  }
  a.light=clamp((129-mid)/3,26);
  a.sat=chroma/n<5?100:100+clamp((58-(int)(chroma/n))/3,14);
  a.contrast=100+clamp((178-(hi-lo))/5,14);
  a.sharp=(a.profile==Profile.PEOPLE?48:70)+clamp(12-edges*100/n,15);
  a.clarity=a.profile==Profile.PEOPLE?12:a.profile==Profile.ANIME?16:26;
  a.strength=a.profile==Profile.ANIME?96:edges>n/5?94:100;
  return a;
 }
 static int correct(int c,int r,int g,int b,boolean tone){
  if(!tone)return c;
  int l=Quality.luma(c);
  // Open shadows while leaving black and white endpoints fixed.
  int k=Math.min(l,255-l);
  int lift=k*(135-l)/760;
  return 0xff000000|Render.clip((c>>16&255)+lift+r*k/100)<<16|
    Render.clip((c>>8&255)+lift+g*k/100)<<8|Render.clip((c&255)+lift+b*k/100);
 }
 static final int LIMIT=12;
 static File[] list(File dir){
  File[] files=dir.listFiles((d,s)->s.endsWith(".e13"));
  if(files==null)return new File[0];
  Arrays.sort(files,(a,b)->b.getName().compareTo(a.getName()));return files;
 }
 static synchronized void pin(File dir,byte[] raw)throws Exception{
  StringBuilder id=new StringBuilder();
  for(byte b:java.security.MessageDigest.getInstance("SHA-256").digest(raw))id.append(Integer.toHexString((b&255)+256).substring(1));
  File f=new File(dir,id+".e13");
  if(!f.exists())write(dir,raw,f);
 }
 static synchronized void save(File dir,byte[] raw,long time)throws IOException{
  write(dir,raw,new File(dir,time+"-"+UUID.randomUUID()+".e13"));
  File[] all=list(dir);for(int i=LIMIT;i<all.length;i++)if(!all[i].delete())throw new IOException();
 }
 private static void write(File dir,byte[] raw,File f)throws IOException{
  if(raw.length!=SIZE)throw new IOException();
  if(!dir.isDirectory()&&!dir.mkdirs())throw new IOException();
  File tmp=File.createTempFile("photo",".part",dir);
  try{
   CRC32 crc=new CRC32();crc.update(raw);
   try(DataOutputStream out=new DataOutputStream(new BufferedOutputStream(new FileOutputStream(tmp)))){
    out.writeLong(crc.getValue());out.write(raw);
   }
   if(!tmp.renameTo(f))throw new IOException();
  }finally{tmp.delete();}
 }
 static byte[] read(File f)throws IOException{
  if(f.length()!=SIZE+8)throw new IOException();
  try(DataInputStream in=new DataInputStream(new BufferedInputStream(new FileInputStream(f)))){
   long check=in.readLong();byte[] raw=new byte[SIZE];in.readFully(raw);
   CRC32 crc=new CRC32();crc.update(raw);if(crc.getValue()!=check)throw new IOException();
   return raw;
  }
 }
}
