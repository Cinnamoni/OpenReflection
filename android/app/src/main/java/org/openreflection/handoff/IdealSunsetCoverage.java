// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Source-constrained six-ink sunset coverage. The previous rendering
 * is retained unless hue, artifact and quality evidence support a change. */
final class IdealSunsetCoverage {
 private IdealSunsetCoverage(){}
 private static final float greenCw=.25f,greenShift=0,greenRay=.25f,warmGuard=.25f,skinClean=.35f,violetRay=.3f;
 private static final int whiteCut=72;
 private static final float darkMix=.8f,darkLift=4f,warmChroma=.15f;
 private static final boolean strictYellow=true;
 private static final int[] INKS=Studio.PAPER;
 static float l(int c){return Quality.luma(c);}
 static float u(int c){return (c>>16&255)-(c>>8&255);}
 static float v(int c){return (c&255)-(c>>8&255);}
 static final float[] Y=new float[6],U=new float[6],V=new float[6];
 static{for(int k=0;k<6;k++){Y[k]=l(INKS[k]);U[k]=u(INKS[k]);V[k]=v(INKS[k]);}}
 static float dot(float ay,float au,float av,float by,float bu,float bv,float chroma){return ay*by+chroma*(au*bu+av*bv);}
 static float clip(float x){return Math.max(0,Math.min(1,x));}
 static float distance(float y,float u,float v,float a,float b,int i,int j,float cw){float dy=Y[1]+a*(Y[i]-Y[1])+b*(Y[j]-Y[1])-y,du=a*U[i]+b*U[j]-u,dv=a*V[i]+b*V[j]-v;return dot(dy,du,dv,dy,du,dv,cw);}
 static void weights(int c,float shift,float sat,float cw,float[]out,int off){
  int r=c>>16&255,g=c>>8&255,bl=c&255;
  float gr=IdealCyanMaterial.ramp((g-r-5)/15f)*IdealCyanMaterial.ramp((g-bl-5)/14f);
  cw+=greenCw*gr;shift+=greenShift*gr;
  float sm=IdealWarmToneInk.mask(c);sat+=warmChroma*sm;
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
  float vi=IdealCyanMaterial.ramp((r-g)/5f)*IdealCyanMaterial.ramp((bl-g-4)/6f)*IdealCyanMaterial.ramp((bl-r+12)/6f);
  float mix=Math.max(gr*greenRay,vi*violetRay);
  if(mix>0){float[]ray=new float[6];IdealPastelHue.weights(c,shift,sat,cw,ray,0);for(int k=0;k<6;k++)out[off+k]+=mix*(ray[k]-out[off+k]);}
  float warm=IdealCyanMaterial.ramp((r-bl-5)/14f)*IdealCyanMaterial.ramp((g-bl+3)/14f);
  float pink=IdealCyanMaterial.ramp((r-g-4)/14f)*IdealCyanMaterial.ramp((r-bl+10)/16f);
  float skin=IdealWarmToneInk.mask(c);
  float remove=out[off+5]*Math.max(warmGuard*Math.max(warm,pink),skinClean*skin);out[off+5]-=remove;out[off+1]+=remove;
  remove=out[off+4]*skinClean*skin*.5f;out[off+4]-=remove;out[off+1]+=remove;
  // Recreate low-luminance neutral and warm material with dark
  // pigments rather than isolated paper-white. Blend the source
  // coverage continuously into the existing six-ink solver.
  int lum=Quality.luma(c),span=Cartoon.spread(r,g,bl);
  float dm=darkMix*IdealCyanMaterial.ramp((95-lum)/25f)*IdealCyanMaterial.ramp((34-span)/20f);
  if(dm>0){
   boolean wd=lum<108&&r-bl>10&&g-bl>3;
   float rr=.24324324f, gg=.37837838f, bb=.37837838f;
   if(wd){rr=1;gg=bb=0;}
   float anchor=rr*Y[3]+gg*Y[5]+bb*Y[4];
   float mass=clip((lum+darkLift-Y[0])/Math.max(1,anchor-Y[0]));
   float[]m={1-mass,0,0,rr*mass,bb*mass,gg*mass};
   for(int k=0;k<6;k++)out[off+k]+=dm*(m[k]-out[off+k]);
  }


 }
 private static byte[] raster(int[]p,float shift,float sat,float cw,float jitter){
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],error=new float[6];
 int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];float[]memo=new float[keys.length*6];int[]compact={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,c=p[i],z=(x+1)*6,slot=(c*0x9e3779b9>>>18),off=slot*6;
  if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;weights(c,shift,sat,cw,memo,off);}
  int ink=1;
  {
    int red=c>>16&255,green=c>>8&255,blue=c&255,lum=Quality.luma(c);
    boolean skin=lum>=95&&lum<236&&red-green>=7&&red-green<=50&&green-blue>=-5&&green-blue<=38;
    boolean warm=lum<108&&red-blue>10&&green-blue>3;
    boolean cool=(lum<108&&blue>=red-3&&green>=red-5)||(lum>=108&&blue-red>10&&blue-green>4)||(lum>=108&&lum<235&&Cartoon.spread(red,green,blue)<=18);
    float sk=IdealWarmToneInk.mask(c)*skinClean,extra=0;
    float best=-Float.MAX_VALUE;for(int k=0;k<6;k++){float res=row[z+k];float frac=memo[off+k];
    boolean block=(k==1&&lum<whiteCut)||((k==4||k==5)&&(skin||warm))||(k==2&&cool&&strictYellow);
    if(block){extra+=res+frac;res=frac=0;}
    else if((k==4||k==5)&&sk>0){extra+=res*sk;res*=1-sk;}
    error[k]=frac+res;}
    error[lum<whiteCut?0:1]+=extra;
    for(int k=0;k<6;k++){if((k==1&&lum<whiteCut)||((k==4||k==5)&&(skin||warm))||(k==2&&cool&&strictYellow))continue;if((k==4||k==5)&&sk>.4f&&memo[off+k]<=.00001f)continue;float noise=jitter*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);float score=error[k]+noise;if(score>best){best=score;ink=k;}}
    error[ink]-=1;
    int[] taps=compact;float div=4;
    for(int j=0;j<taps.length;j+=3){int dx=dir*taps[j],dy=taps[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float a=taps[j+2]/div;float[]d=dy==0?row:next;for(int k=0;k<6;k++)d[z+dx*6+k]+=error[k]*a;}
  }
  raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 return raw;
 }

 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.red>=30*n&&100L*s.gold>=18*n&&100L*s.dark>=3*n&&100L*s.dark<=45*n
      &&100L*s.bright>=5*n&&100L*s.bright<=45*n&&100L*s.blue<=40*n
      &&100L*s.green<=8*n&&100L*s.skin<=10*n&&100L*s.muted<=35*n;
 }
 static void put(byte[]a,int i,int k){
  int shift=(i&1)==0?4:0;
  a[i/2]=(byte)((a[i/2]&~(15<<shift))|(Photo.codes[k]<<shift));
 }
 static byte[] mix(int[]p,byte[]base){
  byte[]out=raster(p,0,.85f,.35f,.045f);
  int w=FrameTools.width(p),h=p.length/w;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i);
   float purple=IdealCyanMaterial.ramp((r-g)/5f)*IdealCyanMaterial.ramp((b-g-4)/6f)*IdealCyanMaterial.ramp((b-r+12)/6f);
   float rank=(IdealMintGrain.blueNoiseThreshold(x,y)+1)*.5f;
   if(rank<.7f*purple&&!(old==1&&l<64))put(out,i,old);
  }}return out;
 }
 /** Preserve light-ray structure by blending back the parent's source
  * gold/highlight transport. The alternate budget uses local luminance
  * rise to avoid reintroducing excessive grain in mixed skies. */
 static byte[] protectRays(int[]p,byte[]base,byte[]mixed,boolean local){
  int w=FrameTools.width(p),h=p.length/w;byte[]out=mixed.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
   float gold=IdealCyanMaterial.ramp((g-b-20)/40f)*IdealCyanMaterial.ramp((l-138)/70f)*IdealCyanMaterial.ramp((r-g+15)/30f);
   if(gold<=0)continue;
   float light=1;
   if(local){
    int m=255;if(x>=2)m=Math.min(m,Quality.luma(p[i-2]));if(x+2<w)m=Math.min(m,Quality.luma(p[i+2]));
    if(i>=2*w)m=Math.min(m,Quality.luma(p[i-2*w]));if(i+2*w<p.length)m=Math.min(m,Quality.luma(p[i+2*w]));
    light=IdealCyanMaterial.ramp((l-m-2)/16f);
   }
   float strength=(local?.5f:.8f)*gold*light;
   float rank=(IdealMintGrain.blueNoiseThreshold(x+13,y+19)+1)*.5f;
   if(rank<strength)put(out,i,Vision.ink(base,i));
  }}return out;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  byte[]mixed=mix(source,baseline);
  for(boolean local:new boolean[]{false,true}){
   byte[]candidate=protectRays(source,baseline,mixed,local);
   if(IdealMixedInkProof.rejection(source,baseline,candidate,false)==null){
    for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
    return candidate;
   }
  }
  return baseline;
 }
}
