package org.openreflection.handoff;

// All distances are measured at the final panel resolution.
final class Cartoon {
 static int spread(int r,int g,int b){return Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b));}
 static int distance(int a,int b){
  return Math.max(Math.abs((a&255)-(b&255)),Math.max(Math.abs((a>>8&255)-(b>>8&255)),Math.abs((a>>16&255)-(b>>16&255))));
 }
 static int ridge(int[] p,int i,int step,int l){
  return Math.min(Quality.luma(p[i-step]),Quality.luma(p[i+step]))-l;
 }
 static void prepare(int[] p){
  int w=FrameTools.width(p),h=p.length/w;
  int[] src=p.clone();
  for(int i=0;i<p.length;i++){
   int c=src[i],r=c>>16&255,g=c>>8&255,b=c&255;
   int chroma=spread(r,g,b),l=Quality.luma(c);
   if(chroma<=10&&(l<=23||l>=247)){p[i]=l<128?0xff000000:-1;continue;}
   int x=i%w,y=i/w;
   if(x>0&&x<w-1&&y>0&&y<h-1){
    // A narrow dark stroke has lighter neighbours on opposite sides.
    if(l<115&&chroma<52){
     int rise=Math.max(Math.max(ridge(src,i,1,l),ridge(src,i,w,l)),
                       Math.max(ridge(src,i,w+1,l),ridge(src,i,w-1,l)));
     if(rise>=52&&l<94){p[i]=0xff000000;continue;}
    }
    // Range-weighted smoothing only within the same cel.
    int sum=48,rr=r*48,gg=g*48,bb=b*48;
    for(int dy=-w;dy<=w;dy+=w)for(int j=i+dy-1;j<=i+dy+1;j++){
     if(i==j)continue;
     int d=src[j],weight=18-distance(c,d);
     if(weight>0){sum+=weight;rr+=weight*(d>>16&255);gg+=weight*(d>>8&255);bb+=weight*(d&255);}
    }
    r=(rr+sum/2)/sum;g=(gg+sum/2)/sum;b=(bb+sum/2)/sum;
   }
   // Moderate vibrance on warm light fills and already saturated colours.
   int boost=r>g&&g>b&&l>140?6:Math.min(20,(255-chroma)/6);
   p[i]=Render.adjust(0xff000000|r<<16|g<<8|b,100+boost,100,0);
  }
 }
 static int nearest(float[] rgb){
  int best=0;float min=Float.MAX_VALUE;
  for(int j=0;j<6;j++){
   int c=Photo.palette[j];
   float r=rgb[0]-(c>>16&255),g=rgb[1]-(c>>8&255),b=rgb[2]-(c&255);
   float score=r*r+g*g+b*b;
   if(score<min){min=score;best=j;}
  }
  return best;
 }
 static byte[] raster(int[] pixels,Panel panel,int strength,int edge){
  int w=FrameTools.width(pixels),h=pixels.length/w;
  byte[] raw=new byte[pixels.length/2];
  float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
  int[] kernel=Render.kernels[0];
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   int dir=(y%2==0)?1:-1;
   for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,pos=(x+1)*3,c=pixels[i],n=-1;
    if(panel==null)for(int j=0;j<6;j++)if(c==Photo.palette[j]){n=j;break;}
    if(n<0){
     boolean gray=spread(c>>16&255,c>>8&255,c&255)<=7;
     int grayLevel=gray?Quality.luma(panel==null?c:panel.mapped(c)):0;
     // Small deterministic threshold variation breaks up repeating dot patterns.
     int hash=i*0x9e3779b9;hash=(hash^(hash>>>16))*0x7feb352d;
     float jitter=((hash>>>24)-127.5f)*strength/2400f;
     int key=0;
     for(int k=0;k<3;k++){
      int target=gray?grayLevel:panel==null?(c>>(16-8*k)&255):panel.target(c,k);
      rgb[k]=Math.max(0,Math.min(255,target+row[pos+k]));
      key=(key<<6)|(Render.clip((int)(rgb[k]+jitter))>>2);
     }
     if(gray)n=(rgb[0]+rgb[1]+rgb[2])/3+jitter>=127.5f?1:0;
     else n=panel==null?nearest(rgb):panel.choose(key);
     for(int k=0;k<3;k++)rgb[k]-=gray||panel==null?(Photo.palette[n]>>(16-8*k)&255):panel.component(n,k);
     for(int j=0;j<12;j+=3){
      int dx=dir*kernel[j],dy=kernel[j+1];
      if(x+dx<0||x+dx>=w||y+dy>=h)continue;
      int other=pixels[i+w*dy+dx];
      int gate=Quality.gate(c,other,edge);
      if(gray!=(spread(other>>16&255,other>>8&255,other&255)<=7))gate=0;
      float factor=kernel[j+2]*strength*gate/160000f;
      float[] dest=dy==0?row:next;
      for(int k=0;k<3;k++)dest[pos+3*dx+k]+=rgb[k]*factor;
     }
    }
    pixels[i]=Photo.palette[n];raw[i/2]|=(byte)(Photo.codes[n]<<((i&1)==0?4:0));
   }
   float[] tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
  }
  return raw;
 }
}
