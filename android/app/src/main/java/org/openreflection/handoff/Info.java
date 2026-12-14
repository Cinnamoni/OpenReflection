package org.openreflection.handoff;
// Bounded protobuf reader. Only selected numeric fields are displayed.
final class Info {
 private final byte[] b;
 private final int end;
 private int pos;
 private Info(byte[] bytes,int start,int n){
  if(start<0||n<0||start>bytes.length-n)throw new IllegalArgumentException();
  b=bytes;pos=start;end=start+n;
 }
 private long var(){
  long x=0;
  for(int j=0;j<10&&pos<end;j++){
   int oct=b[pos++]&255;
   if(j==9&&oct>1)break;
   x|=(long)(oct&127)<<(7*j);
   if(oct<128)return x;
  }
  throw new IllegalArgumentException();
 }
 private int uint(){
  long v=var();if(v<0||v>Integer.MAX_VALUE)throw new IllegalArgumentException();
  return (int)v;
 }
 private final int[] number=new int[17];
 private final Info[] child=new Info[17];
 private Info parse(){
  java.util.Arrays.fill(number,-1);
  while(pos<end){
   int key=uint(),id=key>>>3,wire=key&7;
   if(id==0)throw new IllegalArgumentException();
   if(wire==0){
    long val=var();
    if(id<17&&val>=0&&val<=Integer.MAX_VALUE)number[id]=(int)val;
    continue;
   }
   int len;
   switch(wire){
    case 1:len=8;break;
    case 2:len=uint();break;
    case 5:len=4;break;
    default:throw new IllegalArgumentException();
   }
   if(len>end-pos)throw new IllegalArgumentException();
   if(wire==2&&id<17)child[id]=new Info(b,pos,len);
   pos+=len;
  }
  return this;
 }
 private String component(int n){return number[n]<0?"?":Integer.toString(number[n]);}
 private String version(int id){
  Info v=child[id];if(v==null)return "not supplied";
  v.parse();return v.component(1)+"."+v.component(2)+"."+v.component(3);
 }
 static boolean eligible(byte[] bytes,int start,int len){
  try{
   Info d=new Info(bytes,start,len).parse().child[1];
   if(d==null)return false;
   d.parse();
   return d.number[1]==3 && d.number[5]==0 && (d.number[9]==-1||d.number[9]==3);
  }catch(IllegalArgumentException e){return false;}
 }
 static String describe(byte[] bytes,int start,int len){
  try {
   Info root=new Info(bytes,start,len).parse(),d=root.child[1];
   if(d==null)return "Device information absent.";
   d.parse();
   StringBuilder s=new StringBuilder("Device information");
   if(d.number[1]>=0)s.append("\nDevice type code: ").append(d.number[1]);
   int state=d.number[9],personal=d.number[5];
   String lock=state==2?"locked":state==3?"unlocked":state==1?"undefined":state<0?"not supplied":"unknown";
   s.append("\nFrame state: ").append(lock);
   if(state>=0)s.append(" (").append(state).append(")");
   s.append("\nPersonalized: ").append(personal==1?"yes":personal==0?"no":personal<0?"not supplied":"unknown");
   if(d.number[15]>=0)s.append("\nPanel code: ").append(d.number[15]);
   s.append("\nFrame firmware: ").append(d.version(3));
   s.append("\nBootloader: ").append(d.version(4));
   if(d.child[7]!=null){
    int percent=d.child[7].parse().number[2];
    if(percent>=0&&percent<=100)s.append("\nBattery: ").append(percent).append("%");
   }
   if(d.child[14]!=null){
    Info header=d.child[14].parse().child[1];
    s.append("\nColour table header: ").append(header==null?"not supplied":(header.end-header.pos)+" bytes");
   }else s.append("\nColour table information absent.");
   return s.toString();
  }catch(IllegalArgumentException e){return "Device information format unrecognized.";}
 }
}
