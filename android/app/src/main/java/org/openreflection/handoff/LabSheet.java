package org.openreflection.handoff;
import java.util.Arrays;
final class LabSheet {
 // Six columns, nine rows. Last three cells repeat anchors to check lighting.
 static final int[] left=new int[54],right=new int[54],amount=new int[54];
 static {
  for(int i=0;i<6;i++)left[i]=right[i]=i;
  int n=6;
  for(int a=0;a<6;a++)for(int b=a+1;b<6;b++)for(int k=1;k<=3;k++){
   left[n]=a;right[n]=b;amount[n++]=k;
  }
  left[52]=right[52]=1;left[53]=right[53]=3;
 }
 static byte[] chart(){
  byte[] out=new byte[Studio.SIZE];
  for(int y=0;y<1600;y++)for(int x=0;x<1200;x++){
   int u=x-60,v=y-80,id=1;
   if(u>=0&&u<1080&&v>=0&&v<1440){
    int n=v/160*6+u/180;
    int margin=Math.min(Math.min(u%180,179-u%180),Math.min(v%160,159-v%160));
    if(margin<5)id=0;
    else if(margin>=12){
     int threshold=amount[n]*1024;
     if(amount[n]==2&&v%160<30)threshold=512;
     if(amount[n]==2&&v%160>=130)threshold=3584;
     id=Noise.TILE[(y&63)*64+(x&63)]<threshold?right[n]:left[n];
    }
   }
   int mx=Math.min(x,1199-x),my=Math.min(y,1599-y);
   if(mx<84&&my<92){
    int dx=2*mx-83,dy=2*my-91,r=dx*dx+dy*dy;
    id=r<=900||r>=2500&&r<=4900?0:1;
   }
   out[y*600+x/2]|=(byte)(Photo.codes[id]<<((x&1)==0?4:0));
  }
  return out;
 }
 static int[] check(int[] patches){
  if(patches.length!=54)throw new IllegalArgumentException();
  int[] anchors=new int[24];
  for(int i=0;i<24;i++)anchors[i]=patches[Chart.ink(i)];
  Chart.estimate(anchors);
  for(int i=6;i<54;i++){
   int a=patches[left[i]],b=patches[right[i]];
   for(int s=0;s<=16;s+=8){
    int expected=(Ultra.ch(a,s)*(4-amount[i])+Ultra.ch(b,s)*amount[i])/4;
    if(Math.abs(expected-Ultra.ch(patches[i],s))>(i>=51?44:68))throw new IllegalArgumentException();
   }
  }
  return Arrays.copyOf(patches,51);
 }
 // Odd eighths interpolate adjacent measurements. Three-ink estimates
 // combine pairwise residuals weighted by each pair's coverage.
 static double residual(int[] inks,int a,int b,int wa,int wb,int s){
  if(wa==0||wb==0||a==b)return 0;
  int base=6+3*(a*(11-a)/2+b-a-1);
  double pos=4.*wb/(wa+wb);
  int k=(int)pos;
  int l=k==0?a:base+k-1,r=k==3?b:base+k;
  return Ultra.ch(inks[l],s)*(1-pos+k)+Ultra.ch(inks[r],s)*(pos-k)
    -(Ultra.ch(inks[a],s)*wa+Ultra.ch(inks[b],s)*wb)/(double)(wa+wb);
 }
 static double pairMix(int[] inks,int i,int j,int k,int a,int b,int d,int s){
  double value=(Ultra.ch(inks[i],s)*a+Ultra.ch(inks[j],s)*b+Ultra.ch(inks[k],s)*d)/8.;
  int weight=a*b+a*d+b*d;
  if(inks.length>=51&&weight>0)value+=(a*b*residual(inks,i,j,a,b,s)+a*d*residual(inks,i,k,a,d,s)+b*d*residual(inks,j,k,b,d,s))/weight;
  return value;
 }
 static int mix(int[] inks,int i,int j,int k,int a,int b,int d,int s){
  double value=pairMix(inks,i,j,k,a,b,d,s);
  if(inks.length==CalibrationSheet.PROFESSIONAL&&a>0&&b>0&&d>0&&i!=j&&j!=k){
   double correction=0,sum=0;
   for(int n=51;n<inks.length;n++){
    int[] r=CalibrationSheet.RECIPES[n];
    if(r[i]==0||r[j]==0||r[k]==0)continue;
    double delta=Ultra.ch(inks[n],s)-pairMix(inks,i,j,k,r[i],r[j],r[k],s);
    double distance=(a-r[i])*(a-r[i])+(b-r[j])*(b-r[j])+(d-r[k])*(d-r[k]);
    if(distance==0)return Ultra.ch(inks[n],s);
    double w=1/(distance*distance);
    correction+=w*delta;sum+=w;
   }
   if(sum>0)value+=Math.min(1,Math.min(a,Math.min(b,d))/2.)*correction/sum;
  }
  return Render.clip((int)Math.round(value));
 }
 static final int W=592,H=480;
 static int top(int tile){return 6+530*(tile/2);}
 static int start(int tile){return 6+596*(tile%2);}
 static void place(byte[] dest,byte[] src,int tile,int x,int y){
  if(tile<0||tile>=6||x<0||x+W>1200||y<0||y+H>1600||(x&1)!=0)throw new IllegalArgumentException();
  for(int r=0;r<H;r++)System.arraycopy(src,(y+r)*600+x/2,dest,(top(tile)+r)*600+start(tile)/2,W/2);
 }
}
