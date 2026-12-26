// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** High-key cool pastels: project onto the source opponent hue ray in
 * the six physical paper inks, then diffuse the six mixture fractions
 * instead of crossing quantizer boundaries in three LUT coordinates.
 * Never identify an artwork, never alter the Ideal LUT itself. */
final class IdealPastelHue {
 private IdealPastelHue(){}
 private static final int[] INKS=Studio.PAPER;
 static float l(int c){return Quality.luma(c);}
 static float u(int c){return (c>>16&255)-(c>>8&255);}
 static float v(int c){return (c&255)-(c>>8&255);}
 private static final float[] Y=new float[6],U=new float[6],V=new float[6];
 static{for(int k=0;k<6;k++){Y[k]=l(INKS[k]);U[k]=u(INKS[k]);V[k]=v(INKS[k]);}}
 static float dot(float ay,float au,float av,float by,float bu,float bv,float chroma){return ay*by+chroma*(au*bu+av*bv);}
 static float clip(float x){return Math.max(0,Math.min(1,x));}
 static float distance(float y,float u,float v,float a,float b,int i,int j,float cw){float dy=Y[1]+a*(Y[i]-Y[1])+b*(Y[j]-Y[1])-y,du=a*U[i]+b*U[j]-u,dv=a*V[i]+b*V[j]-v;return dot(dy,du,dv,dy,du,dv,cw);}
 static void weights(int c,float shift,float sat,float cw,float[]out,int off){
  int r=c>>16&255,g=c>>8&255,blue=c&255;
  // Violet and pink have a narrower reflective gamut: spend more of
  // their luminance budget on the correct chroma rather than turning red.
  float violet=IdealCyanMaterial.ramp((r-g-2)/10f)*IdealCyanMaterial.ramp((blue-g-4)/12f);
  {
   shift+=6f*violet;
   float warm=IdealCyanMaterial.ramp((r-blue-8)/18f)*IdealCyanMaterial.ramp((g-blue-3)/16f);
   cw+=.65f*warm;
  }
  float y=Math.max(48,Math.min(224,l(c)-shift)),u=u(c)*sat,v=v(c)*sat;
  float ay=y-Y[1],au=u,av=v,best=Float.MAX_VALUE,wa=0,wb=0;int p=0,q=2;
  // Constrain the opponent vector to the source hue ray. Reduce
  // chroma, not hue, where bright paper cannot reproduce saturation.
  if(Math.abs(u)+Math.abs(v)<.001f){
   Arrays.fill(out,off,off+6,0);out[off]=clip((Y[1]-y)/(Y[1]-Y[0]));out[off+1]=1-out[off];return;
  }
  for(int i=2;i<6;i++)for(int j=i+1;j<6;j++){
   float det=U[i]*V[j]-V[i]*U[j];
   float a=(u*V[j]-v*U[j])/det,b=(v*U[i]-u*V[i])/det;
   if(a<-.00001f||b<-.00001f)continue;
   a=Math.max(0,a);b=Math.max(0,b);
   float dy=a*(Y[i]-Y[1])+b*(Y[j]-Y[1]);
   float limit=1/Math.max(.00001f,a+b);
   float t=Math.max(0,Math.min(limit,(ay*dy+cw*(u*u+v*v))/(dy*dy+cw*(u*u+v*v))));
   float score=distance(y,u,v,a*t,b*t,i,j,cw);
   if(score<best){best=score;wa=a*t;wb=b*t;p=i;q=j;}
  }
  float white=1-wa-wb,black=0;
  float dark=IdealCyanMaterial.ramp((135-l(c))/35f);
  if(dark>0){
   float current=white*Y[1]+wa*Y[p]+wb*Y[q];
   if(current>y){
    black=Math.min(white,(current-y)/(Y[1]-Y[0]));
    if(current-black*(Y[1]-Y[0])>y&&wa+wb>0){
     float mass=wa+wb,mean=(wa*Y[p]+wb*Y[q])/mass;
     float factor=clip((y-Y[0])/Math.max(1,mean-Y[0]))/mass;
     if(factor<1){wa*=factor;wb*=factor;black=1-wa-wb;white=0;}
     else white-=black;
    }else white-=black;
    // Fade the added neutral anchor in the midtone shoulder rather than
    // changing the bright pastel solution or introducing a hard boundary.
    float prior=1-wa-wb;black*=dark;white=prior-black;
   }
  }
  Arrays.fill(out,off,off+6,0);out[off]=black;out[off+1]=white;out[off+p]+=wa;out[off+q]+=wb;
 }
 static byte[] raster(int[]p){
 final float shift=8f,sat=.75f,cw=.35f,jitter=.045f;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],error=new float[6];
 int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];float[]memo=new float[keys.length*6];int[]compact={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,c=p[i],z=(x+1)*6,slot=(c*0x9e3779b9>>>18),off=slot*6;
  if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;weights(c,shift,sat,cw,memo,off);}
  int ink=1;
  {
    // Do not spill a pigment onto a different local hue family.
    // Return its residual to neutral white before redistributing.
    float transferred=0;
    for(int k=0;k<6;k++){
     float f=memo[off+k];float residual=row[z+k];
     if(k!=1&&f<=.00001f){transferred+=residual;residual=0;}
     error[k]=f+residual;
    }
    error[1]+=transferred;
    float best=-Float.MAX_VALUE;
    for(int k=0;k<6;k++){
     if(memo[off+k]<=.00001f)continue;
     float noise=jitter*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);
     float score=error[k]+noise;if(score>best){best=score;ink=k;}
    }
    error[ink]-=1;
    int[] taps=compact;float div=4;
    for(int j=0;j<taps.length;j+=3){int dx=dir*taps[j],dy=taps[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float a=taps[j+2]/div;float[]d=dy==0?row:next;for(int k=0;k<6;k++)d[z+dx*6+k]+=error[k]*a;}
  }
  raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];
 return raw;
 }
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 200L*s.dark<=3*n&&100L*s.bright>=70*n&&100L*s.cyan>=24*n&&100L*s.blue>=32*n
      &&100L*s.gold<=9*n&&100L*s.red<=8*n&&100L*s.green<=15*n&&100L*s.skin<=12*n&&100L*s.muted>=15*n;
 }
}
