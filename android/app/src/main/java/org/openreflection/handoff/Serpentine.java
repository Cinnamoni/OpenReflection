// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class Serpentine {
 static final int FIRST=39,WASH=42;
 static final String[] names={"Serpentine Jarvis","Serpentine Sierra","Spectra Ostromoukhov","Kuwahara + Jarvis"};
 static final String[] hints={"Wide 12-neighbour diffusion for soft gradients.",
   "Ten neighbours with contour protection for detail.",
   "Tone-dependent diffusion adapted for six pigments.",
   "Smooth flat shading while keeping line art, then diffuse with serpentine Jarvis."};
 static int[] withModes(int[] order){
  int[] all=java.util.Arrays.copyOf(order,order.length+names.length+5);
  all[all.length-5]=Fingerprint.MODE;
  all[all.length-4]=Fractal.ADAPTIVE;
  all[all.length-3]=Fractal.MINIATURE;
  all[all.length-2]=Look.GRADIENTS;
  all[all.length-1]=Silk.MODE;
  for(int i=0;i<names.length;i++)all[order.length+i]=FIRST+i;
  int old=all.length;
  all=java.util.Arrays.copyOf(all,old+ExperimentalDither.names.length);
  for(int j=0;j<ExperimentalDither.names.length;j++)all[old+j]=ExperimentalDither.FIRST+j;
  if(order==ExtraDither.colour){
   all=java.util.Arrays.copyOf(all,all.length+1);
   all[all.length-1]=SkipperHybrid.SERPENTINE_ONLY;
  }
  return all;
 }
 // The two regional options and a retired ID precede these new Flutter options.
 static int fromPicker(int[] choices,int index){
  int n=index-choices.length;
  if(n<0)return index<0?-1:choices[index];
  if(n==0)return Look.REGIONAL;
  if(n==1)return Look.ORDERED;
  if(n==3+names.length)return Fingerprint.MODE;
  if(n==4+names.length)return Fractal.ADAPTIVE;
  if(n==5+names.length)return Fractal.MINIATURE;
  if(n==6+names.length)return Look.GRADIENTS;
  if(n==8+names.length)return Look.OFFICIAL;
  if(n==7+names.length)return Silk.MODE;
  if(choices==ExtraDither.colour){
   if(n==9+names.length)return SkipperHybrid.BALANCED;
   if(n==10+names.length)return SkipperHybrid.STRONGER;
  }
  int experimental=n-(names.length+(choices==ExtraDither.colour?11:9));
  if(experimental>=0&&experimental<ExperimentalDither.names.length)return ExperimentalDither.FIRST+experimental;
  if(choices==ExtraDither.colour&&experimental==ExperimentalDither.names.length)return SkipperHybrid.NIGHT_PORTRAIT;
  if(choices==ExtraDither.colour&&experimental>ExperimentalDither.names.length&&experimental<=ExperimentalDither.names.length+NeonGamut.names.length)
   return NeonGamut.FIDELITY+experimental-ExperimentalDither.names.length-1;
  if(choices==ExtraDither.colour&&experimental>ExperimentalDither.names.length+NeonGamut.names.length&&experimental<=ExperimentalDither.names.length+NeonGamut.names.length+PastelGamut.names.length)
   return PastelGamut.FIDELITY+experimental-ExperimentalDither.names.length-NeonGamut.names.length-1;
  if(choices==ExtraDither.colour&&experimental==ExperimentalDither.names.length+NeonGamut.names.length+PastelGamut.names.length+1)
   return SkipperHybrid.SERPENTINE_ONLY;
  return n>=3&&n<3+names.length?FIRST+n-3:-1;
 }
 static boolean valid(int mode){return mode>=FIRST&&mode<FIRST+names.length;}
 static final int[] JARVIS={1,0,7,2,0,5,-2,1,3,-1,1,5,0,1,7,1,1,5,2,1,3,-2,2,1,-1,2,3,0,2,5,1,2,3,2,2,1};
 static final int[] VARIABLE={1,0,0,-1,1,0,0,1,0};
 // Sampled anchors from Ostromoukhov, SIGGRAPH 2001, Appendix.
 // Mirror the tone and interpolate normalized forward/back-diagonal/down weights.
 private static final float[][] weights=new float[128][3];
 static {
  int[][] anchors={{0,13,0,5},{2,21,0,10},{5,47,3,28},{10,7,3,3},{17,483,272,181},
    {21,471,304,161},{30,627,338,505},{40,257,160,171},{50,53,40,19},{60,599,520,57},
    {70,458,571,63},{80,4,1,1},{90,35,14,11},{100,5,3,2},{110,105,56,39},{120,365,128,107},{127,4,1,1}};
  for(int i=1;i<anchors.length;i++){
   int[] a=anchors[i-1],b=anchors[i];
   for(int t=a[0];t<=b[0];t++){
    float u=(float)(t-a[0])/(b[0]-a[0]);
    for(int k=0;k<3;k++)weights[t][k]=(1-u)*a[k+1]/(a[1]+a[2]+a[3])+u*b[k+1]/(b[1]+b[2]+b[3]);
   }
  }
 }
 // Cache OKLab distances for the six native states. Discourage isolated
 // paper-white pixels in saturated shadows, leaving highlights unrestricted.
 private static class Choices {
  static final byte[][] lut=new byte[4][32768];
  static {
   double[][] palette=new double[6][];
   for(int j=0;j<6;j++)palette[j]=Colour.lab(InkModel.rgb[j]);
   for(int i=0;i<32768;i++){
    double[] v=Colour.lab(Ultra.rgb((i>>10)*255/31,(i>>5&31)*255/31,(i&31)*255/31));
    double best=10,white=0;int pick=0;
    for(int j=0;j<6;j++){
     double l=v[0]-palette[j][0],a=v[1]-palette[j][1],b=v[2]-palette[j][2];
     double d=l*l+1.35*(a*a+b*b);
     if(j==1)white=d;
     else if(d<best){best=d;pick=j;}
    }
    for(int j=0;j<4;j++)lut[j][i]=(byte)(white+.018*j<best?1:pick);
   }
  }
 }
 static byte[] raster(int[] p,int mode,int strength,int edge,boolean mono){
  int w=FrameTools.width(p),h=p.length/w;
  int[] kernel=mode==FIRST||mode==WASH?JARVIS:mode==FIRST+1?Paper.kernel:VARIABLE;
  float power=strength*.01f;
  float[][] rows=new float[3][3*w];
  int[] rgb=new int[3];
  byte[] raw=new byte[p.length/2];
  if(mono)for(int i=0;i<p.length;i++)p[i]=0xff000000|Quality.luma(p[i])*65793;
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   int dir=(y&1)==0?1:-1;
   for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,c=p[i],l=Quality.luma(c),q=3*x;
    for(int k=0;k<3;k++)rgb[k]=Render.clip(Math.round((c>>(16-8*k)&255)+rows[0][q+k]));
    int spread=Cartoon.spread(c>>16&255,c>>8&255,c&255);
    int penalty=Math.min(3,spread*Math.max(0,180-l)/4500);
    int key=(rgb[0]>>3)<<10|(rgb[1]>>3)<<5|(rgb[2]>>3);
    int ink=InkModel.protect(c,rgb,Choices.lut[penalty][key]);
    p[i]=Photo.palette[ink];int out=InkModel.rgb[ink];
    raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
    float[] tone=weights[Math.min(l,255-l)];
    for(int j=0;j<kernel.length;j+=3){
     int dx=dir*kernel[j],dy=kernel[j+1];
     if(x+dx<0||x+dx>=w||y+dy>=h)continue;
     float fraction=kernel==VARIABLE?tone[j/3]:kernel[j+2]/(kernel==JARVIS?48f:32f);
     float gain=power*fraction*Quality.gate(c,p[i+dy*w+dx],edge)*.01f;
     for(int k=0;k<3;k++)rows[dy][q+dx*3+k]+=gain*(rgb[k]-(out>>(16-8*k)&255));
    }
   }
   float[] tmp=rows[0];rows[0]=rows[1];rows[1]=rows[2];rows[2]=tmp;java.util.Arrays.fill(tmp,0);
  }
  return raw;
 }
}
