// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Pale green and gold paper washes: use nearest attainable physical
 * pigment mixtures with a strong source-green hue ray. Diffuse six
 * coverage channels, and prevent feedback from creating incompatible
 * yellow/blue/green or deep paper-white dots. */
final class IdealPaperWash {
 private IdealPaperWash(){}
 private static final float greenCw=.25f,greenShift=0,greenRay=.8f,warmGuard=.25f,skinClean=.35f;
 private static final int[] INKS=Studio.PAPER;
 static float l(int c){return Quality.luma(c);}
 static float u(int c){return (c>>16&255)-(c>>8&255);}
 static float v(int c){return (c&255)-(c>>8&255);}
 private static final float[] Y=new float[6],U=new float[6],V=new float[6];
 static{for(int k=0;k<6;k++){Y[k]=l(INKS[k]);U[k]=u(INKS[k]);V[k]=v(INKS[k]);}}
 static float dot(float ay,float au,float av,float by,float bu,float bv,float chroma){return ay*by+chroma*(au*bu+av*bv);}
 static float clip(float x){return Math.max(0,Math.min(1,x));}
 static float distance(float y,float u,float v,float a,float b,int i,int j,float cw){float dy=Y[1]+a*(Y[i]-Y[1])+b*(Y[j]-Y[1])-y,du=a*U[i]+b*U[j]-u,dv=a*V[i]+b*V[j]-v;return dot(dy,du,dv,dy,du,dv,cw);}
 static void weights(int c,float shift,float sat,float cw,float[]out,int off,float[]ray){
  int r=c>>16&255,g=c>>8&255,bl=c&255;
  float gr=IdealCyanMaterial.ramp((g-r-5)/15f)*IdealCyanMaterial.ramp((g-bl-5)/14f);
  cw+=greenCw*gr;shift+=greenShift*gr;
  float y=Math.max(48,Math.min(224,l(c)-shift)),u=u(c)*sat,v=v(c)*sat;
  float ay=y-Y[1],au=u,av=v,best=Float.MAX_VALUE,wa=0,wb=0;int p=0,q=2;
  // White plus any two coloured inks. Include black as an available dark anchor.
  for(int i=0;i<6;i++)if(i!=1)for(int j=i+1;j<6;j++)if(j!=1){
   float iy=Y[i]-Y[1],iu=U[i],iv=V[i],jy=Y[j]-Y[1],ju=U[j],jv=V[j];
   float d0=dot(iy,iu,iv,iy,iu,iv,cw),d1=dot(jy,ju,jv,jy,ju,jv,cw),cross=dot(iy,iu,iv,jy,ju,jv,cw),t0=dot(ay,au,av,iy,iu,iv,cw),t1=dot(ay,au,av,jy,ju,jv,cw);
   float denom=d0*d1-cross*cross,a=(d1*t0-cross*t1)/denom,b=(d0*t1-cross*t0)/denom;
   if(a<0||b<0||a+b>1){
    float aa=clip(t0/d0),bb=clip(t1/d1),sel=clip((dot(ay-jy,au-ju,av-jv,iy-jy,iu-ju,iv-jv,cw))/dot(iy-jy,iu-ju,iv-jv,iy-jy,iu-ju,iv-jv,cw));
    float v0=distance(y,u,v,aa,0,i,j,cw),v1=distance(y,u,v,0,bb,i,j,cw),v2=distance(y,u,v,sel,1-sel,i,j,cw);
    if(v0<=v1&&v0<=v2){a=aa;b=0;}else if(v1<=v2){a=0;b=bb;}else{a=sel;b=1-sel;}
   }
   float score=distance(y,u,v,a,b,i,j,cw);
   if(score<best){best=score;wa=a;wb=b;p=i;q=j;}
  }
  Arrays.fill(out,off,off+6,0);out[off+1]=1-wa-wb;out[off+p]=wa;out[off+q]=wb;
  float mix=gr*greenRay;
  if(mix>0){IdealPastelHue.weights(c,shift,sat,cw,ray,0);for(int k=0;k<6;k++)out[off+k]+=mix*(ray[k]-out[off+k]);}
  float warm=IdealCyanMaterial.ramp((r-bl-5)/14f)*IdealCyanMaterial.ramp((g-bl+3)/14f);
  float pink=IdealCyanMaterial.ramp((r-g-4)/14f)*IdealCyanMaterial.ramp((r-bl+10)/16f);
  float skin=IdealWarmToneInk.mask(c);
  float remove=out[off+5]*Math.max(warmGuard*Math.max(warm,pink),skinClean*skin);out[off+5]-=remove;out[off+1]+=remove;
  remove=out[off+4]*skinClean*skin*.5f;out[off+4]-=remove;out[off+1]+=remove;

 }
 static byte[] raster(int[]p,boolean high){
 final float shift=high?18:10,sat=high?.65f:.8f,cw=.35f,jitter=.045f;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],error=new float[6],ray=new float[6];
 int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];float[]memo=new float[keys.length*6];int[]compact={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,c=p[i],z=(x+1)*6,slot=(c*0x9e3779b9>>>18),off=slot*6;
  if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;weights(c,shift,sat,cw,memo,off,ray);}
  int ink=1;
  {
    int red=c>>16&255,green=c>>8&255,blue=c&255,lum=Quality.luma(c);
    boolean skin=lum>=95&&lum<236&&red-green>=7&&red-green<=50&&green-blue>=-5&&green-blue<=38;
    boolean warm=lum<108&&red-blue>10&&green-blue>3;
    boolean cool=(lum<108&&blue>=red-3&&green>=red-5)||(lum>=108&&blue-red>10&&blue-green>4)||(lum>=108&&lum<235&&Cartoon.spread(red,green,blue)<=18);
    float sk=IdealWarmToneInk.mask(c)*skinClean,extra=0;
    float best=-Float.MAX_VALUE;for(int k=0;k<6;k++){float res=row[z+k];float frac=memo[off+k];
    boolean block=(k==1&&lum<105)||((k==4||k==5)&&(skin||warm))||(k==2&&cool);
    if(block){extra+=res+frac;res=frac=0;}
    else if((k==4||k==5)&&sk>0){extra+=res*sk;res*=1-sk;}
    error[k]=frac+res;}
    error[lum<105?0:1]+=extra;
    for(int k=0;k<6;k++){if((k==1&&lum<105)||((k==4||k==5)&&(skin||warm))||(k==2&&cool))continue;if((k==4||k==5)&&sk>.4f&&memo[off+k]<=.00001f)continue;float noise=jitter*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);float score=error[k]+noise;if(score>best){best=score;ink=k;}}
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
  return 100L*s.bright>=65*n&&100L*s.dark<=6*n&&100L*s.green>=8*n&&100L*s.green<=60*n
      &&100L*s.gold>=5*n&&100L*s.cyan>=5*n&&100L*s.skin<=12*n&&100L*s.blue<=15*n&&100L*s.neutral>=10*n;
 }
 static boolean high(IdealSamples s){return 100L*s.bright>=90L*s.n;}
 static String rejection(int[]source,byte[]base,byte[]trial){
  String why=IdealPastelHueProof.rejection(source,base,trial);
  if(why!=null)return why;
  int[]b=IdealMixedInkProof.artifacts(source,base),a=IdealMixedInkProof.artifacts(source,trial);
  // These incompatible source/ink pairs must not grow even when broad
  // pastel scores improve. True cyan/green, gold and neutral paper
  // texture retain their separate local material proofs.
  for(int j:new int[]{0,2,4,6,7,10})if(a[j]>b[j])return "incompatible pigment "+j;
  return null;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,boolean high){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  int[]trial=source.clone();byte[]candidate=raster(trial,high);
  if(rejection(source,baseline,candidate)!=null)return baseline;
  System.arraycopy(trial,0,pixels,0,pixels.length);return candidate;
 }
}

