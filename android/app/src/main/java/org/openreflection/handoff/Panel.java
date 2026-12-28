package org.openreflection.handoff;
final class Panel {
 private final byte[] data;
 private final SparseGrid sparse;
 /** Lazily cache exact parent-referred grid values for picker previews. */
 private static final class SparseGrid {
  private final java.util.function.IntUnaryOperator compute;
  private volatile java.util.concurrent.atomic.AtomicIntegerArray values;
  private volatile byte[] dense;
  SparseGrid(java.util.function.IntUnaryOperator compute){this.compute=compute;}
  int get(int i){
   byte[] grid=dense;if(grid!=null)return read(grid,i);
   java.util.concurrent.atomic.AtomicIntegerArray a=values;
   if(a==null){synchronized(this){
    grid=dense;if(grid!=null)return read(grid,i);
    if(values==null)values=new java.util.concurrent.atomic.AtomicIntegerArray(262144);a=values;
   }}
   int c=a.get(i);if(c!=0)return c;
   c=compute.applyAsInt(i)|0xff000000;
   a.compareAndSet(i,0,c);return a.get(i);
  }
  // Use a dense, packed grid for a real raster. Construct it outside the
  // synchronized block to avoid deadlocking independent range workers.
  private static int read(byte[] data,int i){
   int p=MAP+3*i;return 0xff000000|(data[p]&255)<<16|(data[p+1]&255)<<8|(data[p+2]&255);
  }
  byte[] promote(byte[] original){
   byte[] have=dense;if(have!=null)return have;
   byte[] next=original.clone();
   RenderWorkers.ranges(262144,262144,(start,end)->{
    for(int i=start;i<end;i++){
     if((i&4095)==0)FrameTools.checkpoint(0);
     int c=get(i),pos=MAP+3*i;
     next[pos]=(byte)(c>>16);next[pos+1]=(byte)(c>>8);next[pos+2]=(byte)c;
    }
   });
   synchronized(this){if(dense==null){dense=next;values=null;}return dense;}
  }
 }
 private final float[] gain;
 private final boolean interpolate,exact,identityTargets,cameraExport,spectralDerivative;
 // Share the ink model and colour grid. Only the 256 luma gains vary per edit.
 private Panel(Panel base,int amount){
  exact=base.exact;interpolate=base.interpolate;identityTargets=base.identityTargets;cameraExport=base.cameraExport;spectralDerivative=base.spectralDerivative;data=base.data;sparse=base.sparse;neutralGuard=base.neutralGuard;styles=base.styles;mappedInput=base.mappedInput;
  gain=Gains.values[amount+15];
 }
 private static final class Gains {
  static final float[][] values=new float[31][256];
  static {for(int amount=-15;amount<=15;amount++){
   float[] gain=values[amount+15];
  for(int y=0;y<256;y++){
   double weight=.2+.4*SpectraLooks.ramp(y/48.)+.4*SpectraLooks.ramp((y-48)/48.)
       -.6*SpectraLooks.ramp((y-176)/48.)-.4*SpectraLooks.ramp((y-224)/31.);
   gain[y]=(float)(1+amount*.01*weight);
  }
 }
  }
 }
 Panel brightness(int amount){
  return amount==0?this:new Panel(this,Math.max(-15,Math.min(15,amount)));
 }
 int compensate(int c){
  if(gain==null)return c;
  float k=gain[Quality.luma(c)];
  int r=c>>16&255,g=c>>8&255,b=c&255;
  if(k>1)k=Math.min(k,255f/Math.max(1,Math.max(r,Math.max(g,b))));
  return Ultra.rgb(Math.round(r*k),Math.round(g*k),Math.round(b*k));
 }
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
 // Share the verified EI41 bytes. Only the RGB target lookup changes.
 static Panel measuredGrid(byte[] data){return new Panel(data,true,null,true);}
 static Panel interpolatedGrid(byte[] data){return new Panel(data,false,null,true);}
 boolean usesVerifiedGrid(){return interpolate&&!neutralGuard;}
 // Native renderers get the original dense byte-grid implementation
 // (same interpolation/selector arithmetic, no per-pixel cache indirection).
 private volatile Panel denseView;
 Panel prepareForRaster(int pixels){
  if(sparse==null||pixels<1000000)return this;
  Panel view=denseView;if(view!=null)return view;
  byte[] dense=sparse.promote(data);Panel[] family=styles;
  if(family!=null){family=family.clone();family[0]=family[0].prepareForRaster(pixels);}
  view=new Panel(this,dense,family);denseView=view;return view;
 }
 private Panel(Panel base,byte[] dense,Panel[] family){
  exact=base.exact;interpolate=base.interpolate;identityTargets=base.identityTargets;cameraExport=base.cameraExport;spectralDerivative=base.spectralDerivative;
  data=dense;sparse=null;gain=base.gain;neutralGuard=base.neutralGuard;styles=family;mappedInput=base.mappedInput;
 }
 private Panel(byte[] data){this(data,false);}
 final Panel[] styles;
 private Panel(byte[] data,boolean guard){this(data,guard,null);}
 private Panel(byte[] data,boolean guard,Panel[] styles){
  this(data,guard,styles,false);
 }
 private Panel(byte[] data,boolean guard,Panel[] styles,boolean interpolate){
  this(data,guard,styles,interpolate,false);
 }
 Panel importedGrid(){return new Panel(data,false,null,true,true);}
 Panel cameraImportedGrid(int flags){
  return new Panel(data,(flags&CameraLut.GUARD)!=0,null,
      (flags&CameraLut.INTERPOLATE)!=0,(flags&CameraLut.EXACT)!=0,false,true);
 }
 // The anime mixture solver needs neutral, normalized black and white.
 boolean hasCameraInkCoordinates(){
  if(!cameraExport)return false;
  for(int k=0;k<3;k++)if(component(0,k)!=0||component(1,k)!=255)return false;
  return true;
 }
 byte[] exportCameraLut(){
  if(styles!=null||identityTargets||mappedInput||gain!=null||spectralDerivative)throw new IllegalStateException("Export the base camera table, not an edited look");
  int flags=(neutralGuard?CameraLut.GUARD:0)|(interpolate?CameraLut.INTERPOLATE:0)|(exact?CameraLut.EXACT:0);
  return CameraLut.encodePanel(this,flags);
 }
 // A replaced Imported LUT must not reuse another file's on-disk thumbnails.
 private volatile String contentIdentity;
 String contentIdentity(){
  String identity=contentIdentity;
  if(identity==null){
   try{
    java.security.MessageDigest digest=java.security.MessageDigest.getInstance("SHA-256");
    digest.update((byte)(neutralGuard?1:0));digest.update((byte)(interpolate?1:0));
    digest.update((byte)(exact?1:0));digest.update((byte)(identityTargets?1:0));
    StringBuilder hex=new StringBuilder(64);
    for(byte value:digest.digest(materializedData())){
     int n=value&255;hex.append(Character.forDigit(n>>>4,16));hex.append(Character.forDigit(n&15,16));
    }
    contentIdentity=identity=hex.toString();
   }catch(java.security.NoSuchAlgorithmException impossible){throw new AssertionError(impossible);}
  }
  return identity;
 }
 // Community grids use exact RGB identity targets with their own six-ink selectors.
 static Panel identityGrid(byte[] data){return new Panel(data,false,null,true,true,true);}
 private Panel(byte[] data,boolean guard,Panel[] styles,boolean interpolate,boolean exact){
  this(data,guard,styles,interpolate,exact,false);
 }
 private Panel(byte[] data,boolean guard,Panel[] styles,boolean interpolate,boolean exact,boolean identityTargets){
  this(data,guard,styles,interpolate,exact,identityTargets,false);
 }
 private Panel(byte[] data,boolean guard,Panel[] styles,boolean interpolate,boolean exact,boolean identityTargets,boolean cameraExport){
  this(data,guard,styles,interpolate,exact,identityTargets,cameraExport,null);
 }
 private Panel(byte[] data,boolean guard,Panel[] styles,boolean interpolate,boolean exact,boolean identityTargets,boolean cameraExport,SparseGrid sparse){
  this(data,guard,styles,interpolate,exact,identityTargets,cameraExport,sparse,false);
 }
 private Panel(byte[] data,boolean guard,Panel[] styles,boolean interpolate,boolean exact,boolean identityTargets,boolean cameraExport,SparseGrid sparse,boolean spectralDerivative){
  this.exact=exact;this.identityTargets=identityTargets;this.cameraExport=cameraExport;this.spectralDerivative=spectralDerivative;
  this.interpolate=interpolate;
  gain=null;this.data=data;this.sparse=sparse;neutralGuard=guard;this.styles=styles;mappedInput=false;
 }
 private byte[] materializedData(){
  if(sparse==null)return data;
  byte[] dense=sparse.dense;if(dense!=null)return dense;
  byte[] out=data.clone();
  for(int i=0;i<262144;i++){
   int c=node(i),pos=MAP+3*i;out[pos]=(byte)(c>>16);out[pos+1]=(byte)(c>>8);out[pos+2]=(byte)c;
  }
  return out;
 }
 static Panel adaptive(Panel[] slots){
  Panel[] styles=java.util.Arrays.copyOf(slots,6);
  // A uniform-field fallback for single-colour probes and direct table users.
  ThreadLocal<double[]> weights=ThreadLocal.withInitial(()->new double[6]);
  SparseGrid grid=new SparseGrid(i->{
   int r=(i>>12)*255/63,g=(i>>6&63)*255/63,b=(i&63)*255/63;
   return AdaptiveColour.mixNode(styles,i,r,g,b,weights.get());
  });
  return new Panel(styles[0].data,!styles[0].spectraCoordinates(),styles,styles[0].interpolate,styles[0].exact,false,false,grid,styles[0].spectraCoordinates());
 }
 // Retain Standard's ink decisions and sampling mode. Only correct RGB targets.
 Panel cameraTable(int[] samples){
  if(!CalibrationSheet.validLength(samples.length))throw new IllegalArgumentException("Invalid chart");
  for(int s=0;s<=16;s+=8)
   if(((samples[1]>>>s)&255)-((samples[0]>>>s)&255)<40)
    throw new IllegalArgumentException("Retake the chart in even light");
  OpenInk fit=new OpenInk(samples);
  byte[] parent=materializedData(),out=parent.clone();
  for(int p=MAP;p<INDEX;p+=3){
   int c=fit.target(parent[p]&255,parent[p+1]&255,parent[p+2]&255);
   out[p]=(byte)(c>>16);out[p+1]=(byte)(c>>8);out[p+2]=(byte)c;
  }
  return new Panel(out,neutralGuard,null,interpolate,exact);
 }
 // Derivatives retain the parent's palette, selectors and sampling policy.
 // The calibration has already been applied to the parent's RGB nodes.
 Panel derive(int id){return lazyStyle(id,null);}
 Panel lazyStyle(int id,OpenInk correction){
  // Ideal uses affine ink coordinates, not RGB targets. Apply the same
  // creative patch on its RGB input node, then query the selected parent.
  // Never treat its chromatic axes as RGB, or impose a neutral RGB guard.
  boolean spectral=spectraCoordinates();
  SparseGrid grid=new SparseGrid(i->{
   int c=spectral?Ultra.rgb((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63):node(i);
   c=SpectraLooks.style(id,c>>16&255,c>>8&255,c&255);
   if(correction!=null)c=correction.target(c>>16&255,c>>8&255,c&255);
   if(id==7)c=Balanced.map(c);
   return spectral?mapped(c):c;
  });
  return new Panel(data,!spectral,null,interpolate,exact,false,false,grid,spectral);
 }
 int node(int i){
  if(sparse!=null)return sparse.get(i);
  int pos=MAP+3*i;
  return 0xff000000|(data[pos]&255)<<16|(data[pos+1]&255)<<8|(data[pos+2]&255);
 }
 // Legacy Skin Natural still accepts its old optional correction.
 Panel style(int id,OpenInk correction){
  byte[] parent=materializedData(),out=parent.clone();
  for(int pos=MAP;pos<INDEX;pos+=3){
   int c=SpectraLooks.style(id,parent[pos]&255,parent[pos+1]&255,parent[pos+2]&255);
   if(correction!=null)c=correction.target(c>>16&255,c>>8&255,c&255);
   if(id==7)c=Balanced.map(c);
   out[pos]=(byte)(c>>16);out[pos+1]=(byte)(c>>8);out[pos+2]=(byte)c;
  }
  return new Panel(out,true,null,interpolate,exact);
 }
 private static class Dawn {static final Panel TABLE=buildDawn();}
 static Panel dawn(){return Dawn.TABLE;}
 // AdaptiveColour already produced the targets. Reuse only the ink model.
 private final boolean mappedInput;
 private Panel(Panel base){
  exact=false;interpolate=false;identityTargets=false;cameraExport=false;spectralDerivative=base.spectraCoordinates();gain=null;data=base.data;sparse=null;neutralGuard=!base.spectraCoordinates();styles=null;mappedInput=true;
 }
 private static class IdentityGrid {static final Panel table=new Panel(Prism.base());}
 static Panel mappedTargets(){return IdentityGrid.table;}
 // Already-mapped Adaptive targets must diffuse with their own parent's inks.
 Panel forMappedTargets(){return new Panel(this);}
 static Panel prism(){return prism(false,null);}
 static Panel standardPlus(OpenInk correction){return prism(true,correction);}
 private static Panel prism(boolean plus,OpenInk correction){
  // The ubiquitous Standard base pays once at startup. Keep it dense to
  // avoid a sparse access cost on every warm editor render.
  if(!plus){
   byte[] out=dawn().data.clone();
   for(int i=0;i<262144;i++){
    int c=Prism.target((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63,false);
    if(correction!=null)c=correction.target(c>>16&255,c>>8&255,c&255);
    int pos=MAP+3*i;out[pos]=(byte)(c>>16);out[pos+1]=(byte)(c>>8);out[pos+2]=(byte)c;
   }
   return new Panel(out,true,null,false);
  }
  // The Dawn palette and selectors stay identical; compute the exact
  // original target only at the requested source grid node.
  SparseGrid grid=new SparseGrid(i->{
   int c=Prism.target((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63,plus);
   if(correction!=null)c=correction.target(c>>16&255,c>>8&255,c&255);
   return c;
  });
  return new Panel(dawn().data,true,null,plus,false,false,false,grid);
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
 static int index(int c){return ((c>>>6)&0x3f000)|((c>>>4)&0xfc0)|((c>>>2)&63);}
 // Grid nodes are floor(i*255/63), so intervals are four or five
 // codes wide. Cache exact endpoints and fractions for all byte values.
 private static class Axis {
  static final int[] lower=new int[256];
  static final int[] width=new int[256],offset=new int[256],low=new int[256];
  static final int[] red=new int[256],green=new int[256],blue=new int[256];
  static final float[] fraction=new float[256];
  static {
   for(int v=0;v<256;v++){
    int i=Math.min(62,((v+1)*63-1)/255);
    int lo=i*255/63,hi=(i+1)*255/63;
    width[v]=hi-lo;offset[v]=v-lo;
    lower[v]=i;low[v]=hi-v;
    red[v]=i*12288;green[v]=i*192;blue[v]=i*3;
    fraction[v]=(v-lo)/(float)(hi-lo);
   }
  }
 }
 private float line(int pos,float t){
  int a=data[pos]&255;
  return a+((data[pos+3]&255)-a)*t;
 }
 private float plane(int pos,float g,float b){
  float a=line(pos,b);
  return a+(line(pos+192,b)-a)*g;
 }
 // Integer grid intervals are 4 or 5 codes wide. Keep the complete
 // weighted sum (at most 255*125) until the single final rounding.
 private long packedNode(int p){
  return ((long)(data[p]&255)<<32)|((long)(data[p+1]&255)<<16)|(data[p+2]&255);
 }
 private long packedPlane(int p,int yl,int yh,int zl,int zh){
  long a=packedNode(p)*zl+packedNode(p+3)*zh;
  long b=packedNode(p+192)*zl+packedNode(p+195)*zh;
  return a*yl+b*yh;
 }
 private static long packedRGB(int c){return ((long)(c>>16&255)<<32)|((long)(c>>8&255)<<16)|(c&255);}
 private long sparsePlane(int i,int yl,int yh,int zl,int zh){
  long a=packedRGB(node(i))*zl+packedRGB(node(i+1))*zh;
  long b=packedRGB(node(i+64))*zl+packedRGB(node(i+65))*zh;
  return a*yl+b*yh;
 }
 private static float sparseLine(int a,int b,int shift,float t){
  int x=a>>shift&255;return x+((b>>shift&255)-x)*t;
 }
 private int sparseTrilinear(int c,boolean integer){
  int r=c>>16&255,g=c>>8&255,b=c&255,i=Axis.lower[r]*4096+Axis.lower[g]*64+Axis.lower[b];
  if(integer){
   int den=Axis.width[r]*Axis.width[g]*Axis.width[b],half=den/2;
   long sum=sparsePlane(i,Axis.low[g],Axis.offset[g],Axis.low[b],Axis.offset[b])*Axis.low[r]
       +sparsePlane(i+4096,Axis.low[g],Axis.offset[g],Axis.low[b],Axis.offset[b])*Axis.offset[r];
   int rr=(int)(sum>>>32)+half,gg=(int)(sum>>>16&65535)+half,bb=(int)(sum&65535)+half;
   return 0xff000000|(rr/den)<<16|(gg/den)<<8|bb/den;
  }
  float x=Axis.fraction[r],y=Axis.fraction[g],z=Axis.fraction[b];
  int a=node(i),bb=node(i+1),cc=node(i+64),d=node(i+65);
  int e=node(i+4096),f=node(i+4097),h=node(i+4160),j=node(i+4161);
  int rgb=0xff000000;
  for(int k=0;k<3;k++){
   int sh=16-8*k;
   float u=sparseLine(a,bb,sh,z),v=sparseLine(e,f,sh,z);
   u=u+(sparseLine(cc,d,sh,z)-u)*y;
   v=v+(sparseLine(h,j,sh,z)-v)*y;
   rgb|=Math.round(u+(v-u)*x)<<sh;
  }
  return rgb;
 }
 private int trilinear(int c){return trilinear(c,exact);}
 private int trilinear(int c,boolean integer){
  if(sparse!=null)return sparseTrilinear(c,integer);
  int r=c>>16&255,g=c>>8&255,b=c&255;
  int pos=MAP+Axis.red[r]+Axis.green[g]+Axis.blue[b];
  if(integer){
   int den=Axis.width[r]*Axis.width[g]*Axis.width[b],half=den/2;
   long sum=packedPlane(pos,Axis.low[g],Axis.offset[g],Axis.low[b],Axis.offset[b])*Axis.low[r]
     +packedPlane(pos+12288,Axis.low[g],Axis.offset[g],Axis.low[b],Axis.offset[b])*Axis.offset[r];
   // Lane sums fit in 15 bits; adding half the denominator stays below 65536.
   int rr=(int)(sum>>>32)+half,gg=(int)(sum>>>16&65535)+half,bb=(int)(sum&65535)+half;
   // The four possible denominators are compile-time constants in each branch.
   switch(den){
    case 64:return 0xff000000|(rr>>>6)<<16|(gg>>>6)<<8|(bb>>>6);
    case 80:return 0xff000000|(rr/80)<<16|(gg/80)<<8|bb/80;
    case 100:return 0xff000000|(rr/100)<<16|(gg/100)<<8|bb/100;
    default:return 0xff000000|(rr/125)<<16|(gg/125)<<8|bb/125;
   }
  }
  float x=Axis.fraction[r],y=Axis.fraction[g],z=Axis.fraction[b];
  int rgb=0xff000000;
  for(int k=0;k<3;k++){
   float a=plane(pos+k,y,z);
   rgb|=Math.round(a+(plane(pos+k+12288,y,z)-a)*x)<<(16-8*k);
  }
  return rgb;
 }
 int linearCameraTarget(int c){return mappedInput?c:compensate(trilinear(c,true));}
 int smoothGreenMapped(int c){
  int old=mapped(c);
  if(interpolate||!cameraExport)return old;
  int g=c>>8&255,green=g-Math.max(c>>16&255,c&255);
  if(green<=8)return old;
  int smooth=compensate(trilinear(c,true));
  if(green>=24)return smooth;
  int f=green-8,k=16-f;
  return Ultra.rgb(((old>>16&255)*k+(smooth>>16&255)*f+8)>>4,
      ((old>>8&255)*k+(smooth>>8&255)*f+8)>>4,
      ((old&255)*k+(smooth&255)*f+8)>>4);
 }
 // Identify the reference basis even when the same file is privately imported.
 boolean spectraCoordinates(){
  return (cameraExport||spectralDerivative)&&component(0,0)==0&&component(0,1)==100&&component(0,2)==79
      &&component(1,0)==255&&component(1,1)==78&&component(1,2)==128;
 }
 int mapped(int c){
  // Brightness belongs to the RGB input, never the affine ink coordinates.
  if(gain!=null&&spectraCoordinates())return trilinear(compensate(c));
  if(mappedInput)return c;
  if(identityTargets)return compensate(c|0xff000000);
  if(interpolate)return compensate(trilinear(c));
  return compensate(node(index(c)));
 }
 int target(int c,int k){if(interpolate||gain!=null)return mapped(c)>>(16-8*k)&255;return mappedInput?(c>>(16-8*k)&255):node(index(c))>>(16-8*k)&255;}
 int choose(int key){return data[INDEX+key];}
 int component(int n,int k){return data[3*n+k]&255;}
 // Diffuse in calibrated colour space. Keep the preview and E13 wire codes in Photo order.
 byte[] raster(int[] pixels,int strength,int edge){
  Panel ready=prepareForRaster(pixels.length);
  if(ready!=this)return ready.raster(pixels,strength,edge);
  if(styles!=null&&spectraCoordinates()){
   AdaptiveColour.apply(pixels,this);
   return forMappedTargets().raster(pixels,strength,edge);
  }
  return diffuse(pixels,strength,edge,FrameTools.width(pixels),mappedInput,false);
 }
 byte[] monoFloyd(int[] pixels){
  Panel ready=prepareForRaster(pixels.length);
  if(ready!=this)return ready.monoFloyd(pixels);
  return diffuse(pixels,100,0,FrameTools.width(pixels),mappedInput,true);
 }
 byte[] uniformPatch(int[] pixels){
  return diffuse(pixels,100,0,16,true,false);
 }
 byte[] diffuse(int[] pixels,int strength,int edge,int w,boolean mapped,boolean mono){
  int h=pixels.length/w;
  byte[] raw=new byte[pixels.length/2];
  float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
  for(int y=0;y<h;y++){
   if(w!=16)FrameTools.checkpoint(y);
   int dir=(y%2==0)?1:-1;
   for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,p=(x+1)*3,c=pixels[i],target=mapped?c:mapped(c),key=0;
    for(int k=0;k<3;k++){
     float value=(target>>(16-8*k)&255)+row[p+k];
     rgb[k]=Math.max(0,Math.min(255,value));
     key=(key<<6)|((int)rgb[k]>>2);
    }
    int pick=data[INDEX+key];
    if(mono||neutralGuard&&SpectraRange.neutral(c)){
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
