package org.openreflection.handoff;

// One solid ink per connected fill. Never propagate a quantization error.
final class Pure {
 static final int MODE=19;
 final double[][] inks=new double[6][];
 final double[][] cache=new double[32768][];
 final int[] paper;
 final double bias;
 final boolean mono;
 Pure(int[] paper,int strength,boolean mono){
  this.paper=paper;this.bias=strength*.01;this.mono=mono;
  for(int i=0;i<6;i++)inks[i]=Colour.lab(paper[i]);
 }
 // Normalize document RGB into the paper's measured black/white range.
 double[] target(int c){
  int key=((c>>9)&31744)|((c>>6)&992)|((c>>3)&31);
  if(cache[key]==null){
   int value=0;
   for(int k=0;k<=16;k+=8){
    int lo=paper[0]>>k&255,hi=paper[1]>>k&255;
    value|=Render.clip(lo+(((c>>k)&255)>>3)*(hi-lo)/31)<<k;
   }
   cache[key]=Colour.lab(value);
  }
  return cache[key];
 }
 int pick(int c,int contrast){
  int r=c>>16&255,g=c>>8&255,b=c&255;
  boolean neutral=Cartoon.spread(r,g,b)<=17;
  int lum=Quality.luma(c);
  if(neutral&&lum<63)return 0;
  if(neutral&&lum>211)return 1;
  if(!mono)for(int j=0;j<6;j++)if(Cartoon.distance(c,Photo.palette[j])<10)return j;
  double[] q=target(c);
  double light=q[0]+contrast*.00085*(mono?bias:1);
  double chroma=Math.sqrt(q[1]*q[1]+q[2]*q[2]);
  int best=0;double cost=Double.MAX_VALUE;
  for(int j=0;j<(neutral||mono?2:6);j++){
   double[] t=inks[j];
   double dl=light-t[0],da=q[1]-t[1],db=q[2]-t[2];
   double distance=dl*dl+(.65+2.3*bias)*(da*da+db*db);
   if(j<2)distance+=bias*chroma*chroma*.75;
   else{
    double dot=q[1]*t[1]+q[2]*t[2];
    double hue=chroma*Math.sqrt(t[1]*t[1]+t[2]*t[2])-dot;
    distance+=(1+bias)*Math.max(0,hue);
   }
   if(distance<cost){best=j;cost=distance;}
  }
  return best;
 }
 byte[] raster(int[] p){
  int w=FrameTools.width(p),n=p.length;
  int[] queue=new int[n];
  byte[] ids=new byte[n],raw=new byte[n/2];
  int[] step={-1,1,-w,w};
  for(int seed=0;seed<n;seed++){
   if(ids[seed]!=0)continue;
   int anchor=p[seed],size=1,edges=0;
   queue[0]=seed;ids[seed]=-1;
   long red=0,green=0,blue=0,delta=0;
   // Bound both neighbour distance and distance from the original seed,
   // so gradual ramps cannot chain into one giant region.
   for(int head=0;head<size;head++){
    int i=queue[head],x=i%w,c=p[i];
    red+=c>>16&255;green+=c>>8&255;blue+=c&255;
    for(int d:step){
     int j=i+d;
     if(j<0||j>=n||d==-1&&x==0||d==1&&x==w-1)continue;
     int gap=Cartoon.distance(c,p[j]);
     if(gap>18){
      int diff=Quality.luma(c)-Quality.luma(p[j]);
      delta+=Math.max(-90,Math.min(90,diff));edges++;
     }else if(ids[j]==0&&gap<=11&&Cartoon.distance(anchor,p[j])<=15){
      ids[j]=-1;queue[size++]=j;
     }
    }
   }
   int mean=Ultra.rgb((int)(red/size),(int)(green/size),(int)(blue/size));
   int contrast=edges==0?0:(int)(delta/Math.max(edges,Math.sqrt(size)*2));
   // Suppress isolated near-threshold specks only inside a uniform surround.
   // True pinpoints, strokes and high contrast details remain independent.
   if(size==1&&seed>=w&&seed<n-w&&seed%w>0&&seed%w<w-1){
    int beside=p[seed-1];
    if(Cartoon.distance(mean,beside)<30&&Cartoon.distance(beside,p[seed+1])<=8
      &&Cartoon.distance(beside,p[seed-w])<=8&&Cartoon.distance(beside,p[seed+w])<=8){
     mean=beside;contrast=0;
    }
   }
   byte ink=(byte)(pick(mean,contrast)+1);
   for(int k=0;k<size;k++)ids[queue[k]]=ink;
  }
  for(int i=0;i<n;i++){
   int id=ids[i]-1;p[i]=Photo.palette[id];
   raw[i/2]|=(byte)(Photo.codes[id]<<((i&1)==0?4:0));
  }
  return raw;
 }
}
