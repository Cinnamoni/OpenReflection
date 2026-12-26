// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** High-key mixed warm/cool source colours projected onto a white/black
 * neutral axis plus two chromatic pigments. Retain the exact hue ray and
 * choose the best attainable luminance/chroma mix inside the six-ink gamut.
 * The six continuous coverages are diffused with local hue constraints. */
final class IdealMixedInk {
 private IdealMixedInk(){}
 static final float[] Y=new float[6],U=new float[6],V=new float[6];
 static{for(int k=0;k<6;k++){int c=Studio.PAPER[k];Y[k]=Quality.luma(c);U[k]=(c>>16&255)-(c>>8&255);V[k]=(c&255)-(c>>8&255);}}
 static float clip(float t,float lim){return Math.max(0,Math.min(lim,t));}
 static float candidate(float t,float max,float y,float lo,float dl,float hi,float dh,float ch){
  t=clip(t,max);float a=lo+t*dl,b=hi+t*dh;
  float target=Math.max(a,Math.min(b,y)),dy=target-y;return dy*dy+ch*(t-1)*(t-1);
 }
 static float pickT(float max,float y,float lo,float dl,float hi,float dh,float ch){
  float best=0,score=candidate(0,max,y,lo,dl,hi,dh,ch);
  // The optimum is among the piecewise quadratic minima and boundaries.
  // Evaluate in exactly the same order without allocating per source colour.
  for(int k=0;k<6;k++){
   float t=switch(k){case 0->max;case 1->clip(1,max);case 2->clip((y-lo)/Math.max(1e-5f,dl),max);
    case 3->clip(Math.abs(dh)>1e-5f?(y-hi)/dh:0,max);case 4->clip(((y-lo)*dl+ch)/(dl*dl+ch),max);
    default->clip(((y-hi)*dh+ch)/(dh*dh+ch),max);};
   float z=candidate(t,max,y,lo,dl,hi,dh,ch);if(z<score){score=z;best=t;}
  }return best;
 }
 static void weights(int c,float shift,float sat,float cw,float darkGuard,float darkWidth,float[]out,int off,float[]direct){
  weights(c,shift,sat,cw,darkGuard,darkWidth,out,off,direct,0);
 }
 static void weightsWarmDaylight(int c,float[]out,int off,float[]direct){
  weightsWarmDaylight(c,.9f,out,off,direct);
 }
 static void weightsWarmDaylight(int c,float saturation,float[]out,int off,float[]direct){
  weights(c,4,saturation,.35f,72,16,out,off,direct,0,true);
 }
 private static void weights(int c,float shift,float sat,float cw,float darkGuard,float darkWidth,float[]out,int off,float[]direct,int roseMode){
  weights(c,shift,sat,cw,darkGuard,darkWidth,out,off,direct,roseMode,false);
 }
 private static void weights(int c,float shift,float sat,float cw,float darkGuard,float darkWidth,float[]out,int off,float[]direct,int roseMode,boolean warmRay){
  boolean festivalBlue=roseMode==4,illustratedGold=roseMode==5,luminousRose=roseMode>0&&!festivalBlue&&!illustratedGold;
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  float skin=IdealCyanMaterial.ramp((l-95)/30f)*IdealCyanMaterial.ramp((236-l)/25f)*IdealCyanMaterial.ramp((r-g-5)/9f)
      *IdealCyanMaterial.ramp((55-r+g)/15f)*IdealCyanMaterial.ramp((g-b+6)/10f)*IdealCyanMaterial.ramp((43-g+b)/18f);
  sat+=(illustratedGold?.25f:festivalBlue?.35f:roseMode==1?.45f:roseMode>=2?.65f:.35f)*skin;
  cw+=(illustratedGold?.25f:festivalBlue?.35f:roseMode==1?.5f:roseMode>=2?1f:.25f)*skin;
  if(illustratedGold){
   float goldMask=IdealCyanMaterial.ramp((g-b-10)/24f)*IdealCyanMaterial.ramp((r-g-4)/16f)*IdealCyanMaterial.ramp((l-100)/30f);
   sat+=.05f*goldMask;
   float blueMaterial=IdealCyanMaterial.ramp((b-r-10)/24f)*IdealCyanMaterial.ramp((b-g-5)/18f);
   float greenMaterial=IdealCyanMaterial.ramp((g-r-5)/14f)*IdealCyanMaterial.ramp((g-b-5)/14f);
   sat-=.15f*blueMaterial+(-.15f)*greenMaterial;
  }
  float gold=0,cyan=0,warm=0,neutral=0;
  if(festivalBlue){
   gold=IdealCyanMaterial.ramp((g-b-13)/20f)*IdealCyanMaterial.ramp((r-g-5)/12f)*IdealCyanMaterial.ramp((l-95)/25f);
   sat+=.06f*gold;cw+=.06f*.4f*gold;
   cyan=IdealCyanMaterial.ramp((g-r-6)/16f)*IdealCyanMaterial.ramp((b-r-8)/16f)*IdealCyanMaterial.ramp((42-Math.abs(b-g))/20f);
   warm=IdealCyanMaterial.ramp((r-b-6)/14f)*IdealCyanMaterial.ramp((g-b-2)/14f);
   neutral=IdealCyanMaterial.ramp((20-Cartoon.spread(r,g,b))/15f);
  }
  if(roseMode==3){
   // Keep the saturated scarlet accents separate from lit pink skin.
   float red=IdealCyanMaterial.ramp((r-g-25)/20f)*IdealCyanMaterial.ramp((r-b-18)/20f)*IdealCyanMaterial.ramp((g-b+4)/15f);
   sat+=.2f*red;cw+=.35f*red;
  }
  float rose=IdealCyanMaterial.ramp((r-g-9)/16f)*IdealCyanMaterial.ramp((b-g-1)/12f)*IdealCyanMaterial.ramp((r-b+12)/18f)*IdealCyanMaterial.ramp((l-60)/35f);
  
  float u=(r-g)*sat,v=(b-g)*sat,y=Math.max(Y[0],Math.min(Y[1],l-shift*IdealCyanMaterial.ramp((l-70)/85f)));
  if(festivalBlue)v*=1-.3f*cyan;
  float alpha=1; // The white guard is applied after the hue solve, to avoid substituting green in warm shadows.
  float black=1,white=0,wa=0,wb=0;int ai=2,bi=3;float best=Float.MAX_VALUE;
  if(Math.abs(u)+Math.abs(v)<.01f){
   white=clip((y-Y[0])/(Y[1]-Y[0]),alpha);black=1-white;
  }else for(int i=2;i<6;i++)for(int j=i+1;j<6;j++){
   // Warm source hue occupies the red/yellow half-plane. For the
   // independent daylight trial, do not force a cool pigment where
   // those two pigments and the neutral anchors can represent it.
   if(warmRay&&((l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=0&&g-b<=38)||(l<108&&r-b>10&&g-b>3))&&(i>=4||j>=4))continue;
   float det=U[i]*V[j]-V[i]*U[j],a=(u*V[j]-v*U[j])/det,b0=(v*U[i]-u*V[i])/det;
   if(a<-.00001f||b0<-.00001f)continue;a=Math.max(0,a);b0=Math.max(0,b0);
   float mass=a+b0,dl=a*(Y[i]-Y[0])+b0*(Y[j]-Y[0]),hi=Y[0]+alpha*(Y[1]-Y[0]),dh=dl-alpha*mass*(Y[1]-Y[0]);
   float max=1/Math.max(1e-5f,mass),ch=cw*(u*u+v*v);
   float t=pickT(max,y,Y[0],dl,hi,dh,ch);float score=candidate(t,max,y,Y[0],dl,hi,dh,ch);
   if(score<best){best=score;ai=i;bi=j;wa=a*t;wb=b0*t;white=clip((y-(Y[0]+t*dl))/(Y[1]-Y[0]),alpha*Math.max(0,1-wa-wb));black=1-wa-wb-white;}
  }
  float removed=white*(1-IdealCyanMaterial.ramp((l-darkGuard)/darkWidth));white-=removed;black+=removed;
  Arrays.fill(out,off,off+6,0);out[off]=Math.max(0,black);out[off+1]=Math.max(0,white);out[off+ai]=wa;out[off+bi]=wb;
  // A rose is best represented by somewhat more of the available red
  // pigment, but retain most of its original opponent hue ray. This
  // source-colour blend retains vivid rose fabrics rather than bleaching them.
  float mix=(luminousRose?.45f:.55f)*rose;
  if(illustratedGold)mix=Math.max(mix,.4f*(IdealMixedInkProof.family(c)==13?IdealCyanMaterial.ramp((l-65)/30f):0));
  if(mix>0){
   nearest(c,shift,sat,cw,direct);
   float removedWhite=direct[1]*(1-IdealCyanMaterial.ramp((l-darkGuard)/darkWidth));direct[1]-=removedWhite;direct[0]+=removedWhite;
   for(int k=0;k<6;k++)out[off+k]+=mix*(direct[k]-out[off+k]);
  }
  if(illustratedGold){
   // Retain sufficient blue and gold material while limiting excessive
   // green from a physical mixture near neutral and saturated blue.
   float cool=IdealCyanMaterial.ramp((b-r-5)/15f)*IdealCyanMaterial.ramp((b-g-3)/18f);
   float cy=IdealCyanMaterial.ramp((g-r-6)/16f)*IdealCyanMaterial.ramp((b-r-8)/16f)*IdealCyanMaterial.ramp((42-Math.abs(b-g))/20f);
   float neutralGuard=IdealCyanMaterial.ramp((20-Cartoon.spread(r,g,b))/15f);
   float rm=out[off+5]*Math.max(.2f*Math.max(cool,neutralGuard),.15f*cy);
   out[off+5]-=rm;out[off+4]+=rm*(1-neutralGuard);out[off]+=rm*neutralGuard;
   float w=.2f*IdealCyanMaterial.ramp((l-180)/35f);
   rm=out[off]*w;out[off]-=rm;out[off+1]+=rm;
  }
  if(festivalBlue){
   // Suppress false green in true blue, but preserve the cyan hue
   // where a measured blue/green mixture is necessary.
   float guard=IdealCyanMaterial.ramp((b-r-6)/15f)*IdealCyanMaterial.ramp((b-g-18)/24f)*(1-.85f*cyan);
   float rm=out[off+5]*.75f*Math.max(guard,neutral*.5f);
   out[off+5]-=rm;out[off+4]+=rm*(1-neutral);out[off]+=rm*neutral;
   rm=out[off+4]*cyan*.2f*IdealCyanMaterial.ramp((l-85)/30f);
   out[off+4]-=rm;out[off+5]+=rm;
   // Warm shadow clothing and skin must not acquire cool specks.
   float mask=warm*.6f;
   rm=out[off+4]*mask;out[off+4]-=rm;out[off]+=rm;
   rm=out[off+5]*mask;out[off+5]-=rm;out[off]+=rm;
   // Preserve actual bright highlights without black dots in fireworks.
   float whiteMask=IdealCyanMaterial.ramp((l-215)/20f)*neutral;
   rm=out[off]*Math.max(whiteMask,.5f*IdealCyanMaterial.ramp((l-178)/35f));
   out[off]-=rm;out[off+1]+=rm;
  }

 }
 private static float dot(float ay,float au,float av,float by,float bu,float bv,float cw){return ay*by+cw*(au*bu+av*bv);}
 private static float error(float y,float u,float v,float a,float b,int i,int j,float cw){
  float dy=Y[1]+a*(Y[i]-Y[1])+b*(Y[j]-Y[1])-y,du=a*U[i]+b*U[j]-u,dv=a*V[i]+b*V[j]-v;
  return dot(dy,du,dv,dy,du,dv,cw);
 }
 private static void nearest(int c,float shift,float sat,float cw,float[]out){
  float y=Math.max(Y[0],Math.min(Y[1],Quality.luma(c)-shift)),u=((c>>16&255)-(c>>8&255))*sat,v=((c&255)-(c>>8&255))*sat;
  float ay=y-Y[1],best=Float.MAX_VALUE,wa=0,wb=0;int p=0,q=2;
  for(int i=0;i<6;i++)if(i!=1)for(int j=i+1;j<6;j++)if(j!=1){
   float iy=Y[i]-Y[1],iu=U[i],iv=V[i],jy=Y[j]-Y[1],ju=U[j],jv=V[j];
   float d0=dot(iy,iu,iv,iy,iu,iv,cw),d1=dot(jy,ju,jv,jy,ju,jv,cw),cross=dot(iy,iu,iv,jy,ju,jv,cw);
   float t0=dot(ay,u,v,iy,iu,iv,cw),t1=dot(ay,u,v,jy,ju,jv,cw),denom=d0*d1-cross*cross;
   float a=(d1*t0-cross*t1)/denom,b=(d0*t1-cross*t0)/denom;
   if(a<0||b<0||a+b>1){
    float aa=clip(t0/d0,1),bb=clip(t1/d1,1),sel=clip(dot(ay-jy,u-ju,v-jv,iy-jy,iu-ju,iv-jv,cw)/dot(iy-jy,iu-ju,iv-jv,iy-jy,iu-ju,iv-jv,cw),1);
    float v0=error(y,u,v,aa,0,i,j,cw),v1=error(y,u,v,0,bb,i,j,cw),v2=error(y,u,v,sel,1-sel,i,j,cw);
    if(v0<=v1&&v0<=v2){a=aa;b=0;}else if(v1<=v2){a=0;b=bb;}else{a=sel;b=1-sel;}
   }
   float score=error(y,u,v,a,b,i,j,cw);if(score<best){best=score;wa=a;wb=b;p=i;q=j;}
  }
  Arrays.fill(out,0);out[1]=1-wa-wb;out[p]=wa;out[q]=wb;
 }
 static byte[] raster(int[]p){return raster(p,16f,0);}
 static byte[] raster(int[]p,float darkWidth){return raster(p,darkWidth,0);}
 static byte[] rasterRose(int[]p){return rasterRose(p,3);}
 static byte[] rasterRose(int[]p,int mode){return raster(p,24f,mode);}
 static byte[] rasterFestivalBlue(int[]p){return raster(p,24f,4);}
 static byte[] rasterIllustratedGold(int[]p){return raster(p,24f,5);}
 static byte[] rasterVioletSky(int[]p){return raster(p,16f,0,true);}
 private static byte[] raster(int[]p,float darkWidth,int roseMode){return raster(p,darkWidth,roseMode,false);}
 private static byte[] raster(int[]p,float darkWidth,int roseMode,boolean violetGrain){
 return raster(p,darkWidth,roseMode,violetGrain,false);
 }
 static byte[] rasterSaturatedSunset(int[]p){return raster(p,24f,5,false,true);}
 private static byte[] raster(int[]p,float darkWidth,int roseMode,boolean violetGrain,boolean sunsetDark){
 return raster(p,darkWidth,roseMode,violetGrain,sunsetDark,false);
 }
 static byte[] rasterLavender(int[]p){return raster(p,16f,0,false,false,true);}
 private static byte[] raster(int[]p,float darkWidth,int roseMode,boolean violetGrain,boolean sunsetDark,boolean lavender){
 return raster(p,darkWidth,roseMode,violetGrain,sunsetDark,lavender,false);
 }
 static byte[] rasterSilverIce(int[]p){return raster(p,16f,0,false,false,false,true);}
 private static byte[] raster(int[]p,float darkWidth,int roseMode,boolean violetGrain,boolean sunsetDark,boolean lavender,boolean ice){
 boolean festivalBlue=roseMode==4,illustratedGold=roseMode==5,luminousRose=roseMode>0&&!festivalBlue&&!illustratedGold;
 final float shift=ice||luminousRose?0f:4f,sat=ice?.75f-.05f:illustratedGold?.85f:luminousRose?.9f:.75f,cw=festivalBlue?.5f:luminousRose?.45f:.35f,darkGuard=72,jitter=lavender||ice?.025f:illustratedGold?.015f:.045f;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],error=new float[6],direct=new float[6],dark=sunsetDark||lavender||ice?new float[6]:null;
 int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];float[]memo=new float[keys.length*6];int[]compact={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,c=p[i],z=(x+1)*6,slot=(c*0x9e3779b9>>>18),off=slot*6;
  if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;weights(c,shift,sat,cw,darkGuard,darkWidth,memo,off,direct,roseMode);
  if(sunsetDark){int l=Quality.luma(c);if(l<100){float f=.5f*(1-IdealCyanMaterial.ramp((l-85)/15f));IdealDaylightCoverage.darkWeights(c,.8f,.35f,dark,0);for(int j=0;j<6;j++)memo[off+j]+=f*(dark[j]-memo[off+j]);}}
 if(lavender||ice){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  float f=(ice?.4f:.35f)*(1-IdealCyanMaterial.ramp((l-90)/20f));if(f>0){IdealDaylightCoverage.darkWeights(c,.8f,.35f,dark,0);for(int j=0;j<6;j++)memo[off+j]+=f*(dark[j]-memo[off+j]);}
  float blue=IdealCyanMaterial.ramp((b-r-3)/16f)*IdealCyanMaterial.ramp((b-g-2)/14f);
  float cyan=IdealCyanMaterial.ramp((g-r-3)/14f)*IdealCyanMaterial.ramp((b-r-4)/14f);
  float neutral=IdealCyanMaterial.ramp((20-Cartoon.spread(r,g,b))/15f);
  float m=(ice?.8f:.5f)*Math.max(neutral,blue*(1-.6f*cyan));float rm=memo[off+5]*m;
  memo[off+5]-=rm;memo[off+4]+=rm*(1-neutral);memo[off]+=rm*neutral;
  if(ice){
   // Reserve white pigment in genuinely light material. Cool shadow
   // mixtures retain the blue/black floor instead of high contrast specks.
   float cool=IdealCyanMaterial.ramp((b-r+5)/8f)*IdealCyanMaterial.ramp((g-r+7)/8f);
   float whiteMask=.75f*(1-IdealCyanMaterial.ramp((l-101f)/10f))*cool;if(l<64)whiteMask=1;
   rm=memo[off+1]*whiteMask;memo[off+1]-=rm;
   float bq=.6f*IdealCyanMaterial.ramp((b-r+6)/14f);memo[off+4]+=rm*bq;memo[off]+=rm*(1-bq);
  }
 }
 }
  int ink=1;float transferred=0;
  for(int k=0;k<6;k++){
   float f=memo[off+k],res=row[z+k];
   if(f<=.00001f){transferred+=res;res=0;}
   error[k]=f+res;
  }
  // Redistribute residual into the neutral anchor actually allowed.
  int anchor=memo[off+1]>memo[off]?1:0;error[anchor]+=transferred;
  float best=-Float.MAX_VALUE,localJitter=jitter;
  if(violetGrain){
   int r=c>>16&255,g=c>>8&255,b=c&255;
   int gx=x>0&&x<w-1?Cartoon.distance(p[i-1],p[i+1]):64,gy=y>0&&y<h-1?Cartoon.distance(p[i-w],p[i+w]):64;
   float flat=IdealCyanMaterial.ramp((30-Math.max(gx,gy))/27f);
   float violet=IdealCyanMaterial.ramp((b-r+7)/14f)*IdealCyanMaterial.ramp((b-g-8)/16f);
   localJitter=.045f+.065f*flat*violet;
  }
  for(int k=0;k<6;k++){if(memo[off+k]<=.00001f)continue;float score=error[k]+localJitter*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(score>best){best=score;ink=k;}}
  error[ink]-=1;
  int[]taps=compact;float div=4;
  for(int j=0;j<taps.length;j+=3){int dx=dir*taps[j],dy=taps[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float f=taps[j+2]/div;float[]d=dy==0?row:next;for(int k=0;k<6;k++)d[z+dx*6+k]+=error[k]*f;}
  raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];
 return raw;
 }
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.gold>=12*n&&100L*s.red>=18*n&&100L*s.violet>=4*n
    &&100L*s.bright>=25*n&&100L*s.dark<=20*n&&100L*s.green<=12*n
    &&100L*s.skin>=4*n&&100L*s.muted>=20*n;
 }
 static boolean acceptsIllustratedGold(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=25*n&&100L*s.dark<=15*n&&100L*s.gold>=8*n
      &&100L*s.red>=12*n&&100L*s.violet>=4*n&&100L*s.blue>=12*n
      &&100L*s.green<=12*n&&100L*s.skin>=5*n&&100L*s.muted>=20*n;
 }
 static boolean acceptsFestivalBlue(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  // Mixed bright fireworks and dark blue material; sufficient warm
  // accents and skin, with no pervasive green source cast.
  return 100L*s.blue>=35*n&&100L*s.dark>=16*n&&100L*s.dark<=40*n
    &&100L*s.bright>=12*n&&100L*s.bright<=35*n&&100L*s.cyan>=6*n
    &&100L*s.gold>=3*n&&100L*s.skin>=2*n&&100L*s.red>=3*n&&100L*s.green<=6*n;
 }
 static boolean acceptsRose(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.rose>=28*n&&100L*s.violet>=8*n&&100L*s.bright>=20*n
       &&100L*s.dark<=18*n&&100L*s.gold<15*n&&100L*s.skin>=2*n&&100L*s.muted>=10*n;
 }
}
