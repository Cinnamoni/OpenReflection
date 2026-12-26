package org.openreflection.handoff;
final class FrameTools {
 // Only set on asynchronous preview workers. Export and transfer never use it.
 static final ThreadLocal<java.util.function.BooleanSupplier> superseded=new ThreadLocal<>();
 static void checkpoint(int row){
  if((row&15)!=0)return;
  java.util.function.BooleanSupplier stop=superseded.get();
  if(stop!=null&&stop.getAsBoolean())throw new java.util.concurrent.CancellationException();
 }
 static int width(int[] p){return p.length==120*160?120:p.length==150*200?150:p.length==300*400?300:p.length==600*800?600:1200;}
 static float snap(float value,float size,float viewport,float mat){
  float mid=viewport/2,available=viewport-2*mat;
  float from=Pixel.center(value-mat,size,available)+mat;
  float edge=Math.abs(size-available)/2;
  if(Math.abs(from-mid)<14)return mid;
  if(Math.abs(Math.abs(from-mid)-edge)<12)return mid+Math.copySign(edge,from-mid);
  return from;
 }
 // Score local contrast, colour and warm areas, then find a high-scoring crop window.
 static int cropOffset(float focus,float size,int viewport,int mat){
  int limit=Math.max(0,(int)Math.floor((size-viewport+2*mat)/2));
  return Math.max(-limit,Math.min(limit,Math.round((.5f-focus)*size)));
 }
 static float focus(int[] p,int w,int h,float visible,boolean horizontal){
  int n=horizontal?w:h;
  int win=Math.max(1,Math.min(n,Math.round(visible*n)));
  if(win==n)return .5f;
  double[] bins=new double[n];
  for(int y=1;y<h-1;y++)for(int x=1;x<w-1;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255;
   int grad=Cartoon.distance(p[i-1],p[i+1])+Cartoon.distance(p[i-w],p[i+w]);
   int skin=r>g+9&&g>b&&r-b<118&&r>60?32:0;
   bins[horizontal?x:y]+=Math.min(grad,155)+skin+Cartoon.spread(r,g,b)*.12;
  }
  double best=-1;float result=.5f;
  for(int a=0;a<=n-win;a++){
   double total=0;
   for(int j=0;j<win;j++){
    double t=(j+.5)/win-.5;
    total+=bins[a+j]*(1-2*t*t);
   }
   float center=(a+win*.5f)/n;
   total=(1+total)*(1-.22*Math.abs(center-.5));
   if(total>best){best=total;result=center;}
  }
  return result;
 }
 static int mean(int[] p){
  long r=0,g=0,b=0;
  for(int c:p){r+=c>>16&255;g+=c>>8&255;b+=c&255;}
  return 0xff000000|(int)(r/p.length)<<16|(int)(g/p.length)<<8|(int)(b/p.length);
 }
 static void blur(int[] p,int w,int h){
  int[] q=p.clone();
  for(int pass=0;pass<3;pass++){
   for(int i=0;i<p.length;i++){
    int x=i%w,y=i/w,r=0,g=0,b=0,count=0;
    for(int yy=Math.max(0,y-4);yy<=Math.min(h-1,y+4);yy++)
     for(int xx=Math.max(0,x-4);xx<=Math.min(w-1,x+4);xx++){
      int c=p[yy*w+xx];r+=c>>16&255;g+=c>>8&255;b+=c&255;count++;
     }
    q[i]=0xff000000|r/count<<16|g/count<<8|b/count;
   }
   System.arraycopy(q,0,p,0,p.length);
  }
 }
 static byte[] mono(int[] p){
  byte[] raw=new byte[p.length/2];
  for(int i=0;i<p.length;i++)if(Quality.luma(p[i])>=161)raw[i/2]|=(byte)((i&1)==0?16:1);
  return raw;
 }
}
