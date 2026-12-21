package org.openreflection.handoff;
final class Quality {
 interface Rows {void read(int y,int[] line);}
 static double sinc(double x){return x==0?1:Math.sin(Math.PI*x)/(Math.PI*x);}
 static class Tap {
  int first;
  float[] weights;
  Tap(int n,double center,double scale){
   if(center<-.5||center>=n-.5)return;
   double span=Math.max(1,1/scale);
   first=Math.max(0,(int)Math.ceil(center-3*span));
   int last=Math.min(n-1,(int)Math.floor(center+3*span));
   weights=new float[last-first+1];
   double sum=0;
   for(int j=0;j<weights.length;j++){
    double x=(first+j-center)/span;
    sum+=weights[j]=(float)(sinc(x)*sinc(x/3));
   }
   for(int j=0;j<weights.length;j++)weights[j]/=sum;
  }
  int apply(int[] data,int offset,int stride){
   if(weights==null)return -1;
   float r=0,g=0,b=0;int pos=offset+first*stride;
   for(float w:weights){
    int c=data[pos];pos+=stride;
    r+=w*(c>>16&255);g+=w*(c>>8&255);b+=w*(c&255);
   }
   return 0xff000000|Render.clip(Math.round(r))<<16|Render.clip(Math.round(g))<<8|Render.clip(Math.round(b));
  }
 }
 static int[] resize(int w,int h,Rows rows,double cx,double cy,double scale,boolean mirror){
  Tap[] cols=new Tap[1200];
  for(int x=0;x<1200;x++)cols[x]=new Tap(w,(x+.5-cx)/(mirror?-scale:scale)+(w-1)*.5,scale);
  int[] line=new int[w],tmp=new int[h*1200],out=new int[1920000];
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   rows.read(y,line);
   for(int i=0;i<w;i++){
    int c=line[i],a=c>>>24;
    if(a!=255){
     int v=0xff000000;
     for(int s=0;s<=16;s+=8)v|=(255-a+((c>>s&255)*a+127)/255)<<s;
     line[i]=v;
    }
   }
   for(int x=0;x<1200;x++)tmp[y*1200+x]=cols[x].apply(line,0,1);
  }
  for(int y=0;y<1600;y++){
   FrameTools.checkpoint(y);
   Tap row=new Tap(h,(y+.5-cy)/scale+(h-1)*.5,scale);
   for(int x=0;x<1200;x++)out[y*1200+x]=row.apply(tmp,x,1200);
  }
  return out;
 }
 static int luma(int c){return (54*(c>>16&255)+183*(c>>8&255)+19*(c&255)+128)>>8;}
 // Integral luminance gives constant-time neighbourhood means at both radii.
 static float mean(int[] sum,int x,int y,int radius,int w,int h){
  int l=Math.max(0,x-radius),r=Math.min(w,x+radius+1);
  int t=Math.max(0,y-radius),b=Math.min(h,y+radius+1),s=w+1;
  return (float)(sum[b*s+r]-sum[t*s+r]-sum[b*s+l]+sum[t*s+l])/((r-l)*(b-t));
 }
 static void enhance(int[] pixels,int left,int top,int right,int bottom,int sharp,int clarity){
  enhance(pixels,left,top,right,bottom,sharp,clarity,false);
 }
 static void enhance(int[] pixels,int left,int top,int right,int bottom,int sharp,int clarity,boolean preserveInks){
  enhance(pixels,left,top,right,bottom,sharp,clarity,preserveInks,0);
 }
 // The cutoff applies only to sharpening; independently requested clarity is unchanged.
 static void enhance(int[] pixels,int left,int top,int right,int bottom,int sharp,int clarity,boolean preserveInks,int shadowCutoff){
  int w=right-left,h=bottom-top;
  int stride=FrameTools.width(pixels);
  if(w<=0||h<=0||(sharp==0&&clarity==0))return;
  int[] sum=new int[(w+1)*(h+1)];
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   int row=0;
   for(int x=0;x<w;x++){
    row+=luma(pixels[(top+y)*stride+left+x]);
    sum[(y+1)*(w+1)+x+1]=row+sum[y*(w+1)+x+1];
   }
  }
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=(top+y)*stride+left+x,c=pixels[i],l=luma(c);
   if(preserveInks&&(c==-1||c==0xff000000||c==0xffff0000||c==0xffffff00||c==0xff00ff00||c==0xff0000ff))continue;
   float fine=l-mean(sum,x,y,1,w,h),a=Math.abs(fine);
   float gain=Math.min(1,a/6)*Math.min(1,24/(a+1));
   float broad=l-mean(sum,x,y,16,w,h);
   int delta=Math.round((fine*gain*(l<shadowCutoff?0:sharp)+Math.max(-48,Math.min(48,broad))*clarity)/100);
   pixels[i]=0xff000000|Render.clip((c>>16&255)+delta)<<16|Render.clip((c>>8&255)+delta)<<8|Render.clip((c&255)+delta);
  }
 }
 // Sharpen across coherent edges, never along them. Read from a stable
 // luminance plane so a changed pixel cannot affect the next decision.
 static void adaptive(int[] pixels,int amount){
  adaptive(pixels,amount,0);
 }
 static void adaptive(int[] pixels,int amount,int shadowCutoff){
  if(amount<=0)return;
  int w=FrameTools.width(pixels),h=pixels.length/w;
  byte[] light=new byte[pixels.length];
  for(int i=0;i<pixels.length;i++)light[i]=(byte)luma(pixels[i]);
  int[] axes={1,w,w+1,w-1};
  float power=Math.min(amount,100)*.01f;
  for(int y=2;y<h-2;y++){
   FrameTools.checkpoint(y);
   for(int i=y*w+2,end=(y+1)*w-2;i<end;i++){
    int l=light[i]&255,best=0,residual=0,lo=l,hi=l;
    if(l<shadowCutoff)continue;
    for(int k=0;k<4;k++){
     int d=axes[k],t=axes[k^1];
     int a=light[i-d]&255,b=light[i+d]&255;
     int left=light[i-2*d]&255,right=light[i+2*d]&255;
     int across=Math.max(Math.abs(a-b),Math.abs(left-right));
     int along=Math.abs((light[i+t]&255)-l)+Math.abs((light[i-t]&255)-l);
     int score=across-2*along;
     if(score<=best)continue;
     best=score;
     residual=6*l-2*(a+b)-left-right;
     lo=Math.min(Math.min(a,b),Math.min(left,right));
     hi=Math.max(Math.max(a,b),Math.max(left,right));
    }
    if(best<=12||residual==0)continue;
    int c=pixels[i],r=c>>16&255,g=c>>8&255,b=c&255;
    float gain=power*Math.min(1f,(best-12)/34f);
    int delta=Math.round(Math.max(-16f,Math.min(16f,residual/7f))*gain);
    // Clamp to local extrema and channel headroom to avoid halos and hue shifts.
    if(delta>0)delta=Math.min(delta,Math.min(Math.max(0,hi-l),255-Math.max(r,Math.max(g,b))));
    else delta=Math.max(delta,Math.max(Math.min(0,lo-l),-Math.min(r,Math.min(g,b))));
    pixels[i]=c+delta*65793;
   }
  }
 }
 static int gate(int a,int b,int edge){
  int diff=Math.max(Math.abs((a&255)-(b&255)),Math.max(Math.abs((a>>8&255)-(b>>8&255)),Math.abs((a>>16&255)-(b>>16&255))));
  return 100-edge*Math.min(80,Math.max(0,diff-8))/80;
 }
}
