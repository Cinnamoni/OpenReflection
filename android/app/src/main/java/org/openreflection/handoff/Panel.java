package org.openreflection.handoff;
final class Panel {
 private final byte[] data;
 private static final int MAP=18, INDEX=MAP+3*262144;
 private final boolean neutralGuard;
 // Convert EI41 palette and selector ordering together. The RGB grid is untouched.
 static Panel fromEI41(byte[] input){
  if(input.length!=50+4*262144)throw new IllegalArgumentException("Invalid EI41 length");
  int[] order={0,1,2,3,5,4};
  byte[] table=new byte[INDEX+262144];
  for(int i=0;i<6;i++)System.arraycopy(input,32+3*i,table,3*order[i],3);
  System.arraycopy(input,50,table,MAP,3*262144);
  for(int i=0;i<262144;i++){
   int n=input[50+3*262144+i]&255;
   if(n>=6)throw new IllegalArgumentException("Invalid EI41 ink");
   table[INDEX+i]=(byte)order[n];
  }
  return new Panel(table);
 }
 private Panel(byte[] data){this(data,false);}
 private Panel(byte[] data,boolean guard){this.data=data;neutralGuard=guard;}
 // Mix the three RGB targets at one source coordinate, retaining the E13 ink
 // selector. No second lookup or post-dither correction is needed.
 Panel derive(int style,Panel nine,Panel el){
  byte[] result=data.clone();
  int[] w=SpectraLooks.weights[style];
  int w9=nine==null?0:w[1],we=el==null?0:w[2],w6=100-w9-we;
  byte[] a=nine==null?data:nine.data,b=el==null?data:el.data;
  for(int i=1;i<262143;i++){
   int pos=MAP+3*i;
   double red=((data[pos]&255)*w6+(a[pos]&255)*w9+(b[pos]&255)*we)*.01;
   int q=pos+1;
   double green=((data[q]&255)*w6+(a[q]&255)*w9+(b[q]&255)*we)*.01;
   q++;
   double blue=((data[q]&255)*w6+(a[q]&255)*w9+(b[q]&255)*we)*.01;
   int c=SpectraLooks.tune(style,(i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63,red,green,blue);
   result[pos]=(byte)(c>>16);result[pos+1]=(byte)(c>>8);result[pos+2]=(byte)c;
  }
  return new Panel(result);
 }
 // Keep this table's hue, luma, palette and selector. Only the saturation
 // statistic from the corresponding source cell of the reference is used.
 Panel matchSaturation(Panel reference){
  byte[] out=data.clone(),ref=reference.data;
  for(int i=0;i<262144;i++){
   int sr=i>>12,sg=(i>>6)&63,sb=i&63;
   if(Cartoon.spread(sr,sg,sb)<=2)continue;
   int j=MAP+3*i;
   int r=data[j]&255,g=data[j+1]&255,b=data[j+2]&255;
   int hi=Math.max(r,Math.max(g,b)),lo=Math.min(r,Math.min(g,b));
   int span=hi-lo;
   if(span<4||hi<=12)continue;
   int x=ref[j]&255,y=ref[j+1]&255,z=ref[j+2]&255;
   int peak=Math.max(x,Math.max(y,z));
   if(peak<=12)continue;
   double sat=(double)span/hi,goal=(double)(peak-Math.min(x,Math.min(y,z)))/peak;
   // Fade near greys and deep shadows where a tiny RGB change can dominate HSV.
   double weight=.65*SpectraLooks.ramp((span-4)/28.)*SpectraLooks.ramp((Math.min(hi,peak)-12)/40.);
   double target=sat+weight*(goal-sat);
   double luma=(54*r+183*g+19*b)/256.;
   // Solve target = gain*span / (luma + gain*(hi-luma)).
   double gain=target*luma/(span-target*(hi-luma));
   double headroom=Math.min(luma/(luma-lo),(255-luma)/(hi-luma));
   gain=Math.max(.60,Math.min(gain,Math.min(1.55,headroom)));
   int a=(int)Math.round(luma+(r-luma)*gain);
   int d=(int)Math.round(luma+(g-luma)*gain);
   int e=(int)Math.round(luma+(b-luma)*gain);
   int max=Math.max(a,Math.max(d,e));
   double next=(double)(max-Math.min(a,Math.min(d,e)))/max;
   // Do not let byte rounding move a cell farther from its reference.
   if(Math.abs(next-goal)>=Math.abs(sat-goal))continue;
   out[j]=(byte)a;out[j+1]=(byte)d;out[j+2]=(byte)e;
  }
  return new Panel(out,neutralGuard);
 }
 Panel vivid(){
  byte[] out=data.clone();
  for(int i=0;i<262144;i++){
   int src=Ultra.rgb((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63);
   int p=MAP+3*i;
   int value=Vivid.tune(src,Ultra.rgb(data[p]&255,data[p+1]&255,data[p+2]&255));
   for(int k=0;k<3;k++)out[p+k]=(byte)(value>>(16-k*8));
  }
  return new Panel(out);
 }
 // Derive a single table from Silk targets. Preserve endpoints and dark line art.
 Panel softAnime(){
  byte[] soft=data.clone();
  for(int i=0;i<262144;i++){
   int r=(i>>12)*255/63,g=(i>>6&63)*255/63,b=(i&63)*255/63;
   double y=(.213*r+.715*g+.072*b)/255;
   double pastel=Math.max(0,1-Cartoon.spread(r,g,b)/180.);
   double weight=pastel*Math.min(1,Math.max(0,(y-.24)*2.6));
   int pos=MAP+3*i;
   double l=.213*(data[pos]&255)+.715*(data[pos+1]&255)+.072*(data[pos+2]&255);
   for(int k=0;k<3;k++){
    int mapped=data[pos+k]&255,source=k==0?r:k==1?g:b;
    // Temper colour casts in pale fills. Blend a little original hue back in.
    double value=mapped+weight*(.24*(source-mapped)+.07*(l-mapped));
    soft[pos+k]=(byte)Render.clip((int)Math.round(value));
   }
  }
  return new Panel(soft);
 }
 // Independent 64^3 LUT. Normalize the six simulated paper inks to their
 // black and white endpoints so all renderers receive document-space RGB.
 private static class Dawn {static final Panel TABLE=buildDawn();}
 static Panel dawn(){return Dawn.TABLE;}
 static Panel prism(){
  // Reuse only the six local ink anchors and quantizer. Replace every RGB target.
  byte[] out=dawn().data.clone();
  for(int i=0;i<262144;i++){
   int c=Prism.target((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63);
   int pos=MAP+i*3;
   out[pos]=(byte)(c>>16);out[pos+1]=(byte)(c>>8);out[pos+2]=(byte)c;
  }
  return new Panel(out,true);
 }
 private static Panel buildDawn(){
  byte[] out=new byte[INDEX+262144];
  int[][] targets=new int[6][3];
  for(int i=0;i<6;i++)for(int k=0;k<3;k++){
   int shift=16-8*k,lo=Studio.PAPER[0]>>shift&255,hi=Studio.PAPER[1]>>shift&255;
   int value=Render.clip(((Studio.PAPER[i]>>shift&255)-lo)*255/(hi-lo));
   targets[i][k]=value;out[i*3+k]=(byte)value;
  }
  for(int i=0;i<262144;i++){
   int r=(i>>12)*255/63,g=(i>>6&63)*255/63,b=(i&63)*255/63;
   double y=(.2126*r+.7152*g+.0722*b)/255;
   // A shallow midtone cut with zero slope at both endpoints.
   double weight=4*y*(1-y);
   double lift=-6*weight*weight,gain=1+.075*4*y*(1-y);
   for(int k=0;k<3;k++){
    int c=k==0?r:k==1?g:b;
    out[MAP+3*i+k]=(byte)Render.clip((int)Math.round(255*y+lift+(c-255*y)*gain));
   }
   // Ink quantization uses the already transformed diffusion value.
   int best=Integer.MAX_VALUE,pick=0;
   for(int j=0;j<6;j++){
    if(j>=2&&Cartoon.spread(r,g,b)<14)continue;
    int dr=r-targets[j][0],dg=g-targets[j][1],db=b-targets[j][2];
    int score=3*dr*dr+5*dg*dg+2*db*db;
    if(score<best){best=score;pick=j;}
   }
   out[INDEX+i]=(byte)pick;
  }
  return new Panel(out);
 }
 Panel perceptual(InkThree model){
  byte[] output=data.clone();
  for(int i=0;i<262144;i++){
   int c=model.target((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63);
   int pos=MAP+i*3;
   output[pos]=(byte)(c>>16);output[pos+1]=(byte)(c>>8);output[pos+2]=(byte)c;
  }
  return new Panel(output,true);
 }
 Panel calibrate(OpenInk model,int style){
  byte[] output=data.clone();
  for(int i=0;i<262144;i++){
   int c=model.target((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63,style);
   int pos=MAP+i*3;
   output[pos]=(byte)(c>>16);output[pos+1]=(byte)(c>>8);output[pos+2]=(byte)c;
  }
  return new Panel(output);
 }
 static int index(int c){return ((c>>>6)&0x3f000)|((c>>>4)&0xfc0)|((c>>>2)&63);}
 int mapped(int c){
  int pos=MAP+3*index(c);
  return 0xff000000|(data[pos]&255)<<16|(data[pos+1]&255)<<8|(data[pos+2]&255);
 }
 int target(int c,int k){return data[MAP+3*index(c)+k]&255;}
 int choose(int key){return data[INDEX+key];}
 int component(int n,int k){return data[3*n+k]&255;}
 // Diffuse in calibrated colour space. Keep the preview and E13 wire codes in Photo order.
 byte[] raster(int[] pixels,int strength,int edge){
  int w=FrameTools.width(pixels),h=pixels.length/w;
  byte[] raw=new byte[pixels.length/2];
  float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   int dir=(y%2==0)?1:-1;
   for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,p=(x+1)*3,c=pixels[i],base=MAP+3*index(c),key=0;
    for(int k=0;k<3;k++){
     float value=(data[base+k]&255)+row[p+k];
     rgb[k]=Math.max(0,Math.min(255,value));
     key=(key<<6)|((int)rgb[k]>>2);
    }
    int pick=data[INDEX+key];
    if(neutralGuard&&SpectraRange.neutral(c)){
     float luma=(54*rgb[0]+183*rgb[1]+19*rgb[2])/256f;
     if((c&0xffffff)==0)luma=0;
     if((c&0xffffff)==0xffffff)luma=255;
     rgb[0]=rgb[1]=rgb[2]=luma;
     pick=luma>=127.5f?1:0;
    }
    int n=pick;
    pixels[i]=Photo.palette[n];raw[i/2]|=(byte)(Photo.codes[n]<<((i&1)==0?4:0));
    for(int j=0;j<12;j+=3){
     int dx=dir*Render.kernels[0][j],dy=Render.kernels[0][j+1];
     if(x+dx<0||x+dx>=w||y+dy>=h)continue;
     int gate=edge==0?100:Quality.gate(c,pixels[i+w*dy+dx],edge);
     float scale=Render.kernels[0][j+2]*strength*gate/160000f;
     float[] dest=dy==0?row:next;
     for(int k=0;k<3;k++)dest[p+3*dx+k]+=(rgb[k]-(data[pick*3+k]&255))*scale;
    }
   }
   float[] tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
  }
  return raw;
 }
}
