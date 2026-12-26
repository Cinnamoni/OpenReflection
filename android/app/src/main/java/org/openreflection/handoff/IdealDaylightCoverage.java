// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** High-key warm/blue daylight pigment coverage. The low-luminance
 * source is projected onto a black-anchored physical pigment simplex,
 * rather than introducing conspicuous paper-white in the shadows. */
final class IdealDaylightCoverage {
 private IdealDaylightCoverage(){}
 private static final float[] Y=IdealMixedInk.Y,U=IdealMixedInk.U,V=IdealMixedInk.V;
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static float clip(float x){return Math.max(0,Math.min(1,x));}
 static float dot(float ay,float au,float av,float by,float bu,float bv,float cw){return ay*by+cw*(au*bu+av*bv);}
 static float loss(float y,float u,float v,float a,float b,int i,int j,float cw){float dy=Y[0]+a*(Y[i]-Y[0])+b*(Y[j]-Y[0])-y,du=a*U[i]+b*U[j]-u,dv=a*V[i]+b*V[j]-v;return dot(dy,du,dv,dy,du,dv,cw);}
 static float det(float a,float b,float c,float d,float e,float f,float g,float h,float i){return a*(e*i-f*h)-b*(d*i-f*g)+c*(d*h-e*g);}
 static void darkWeights(int c,float sat,float cw,float[]out,int off){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  float y=l,u=(r-g)*sat,v=(b-g)*sat,ay=y-Y[0],best=Float.MAX_VALUE,wa=0,wb=0,wc=0;int ai=2,bi=3,ci=4;
  boolean warm=(r-b>10&&g-b>3)||(l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38);
  // Exact black+RGB tetrahedron, when feasible. Source-local hue,
  // not a forced white-paper shadow anchor.
  float dy3=Y[3]-Y[0],dy4=Y[4]-Y[0],dy5=Y[5]-Y[0],d=det(dy3,dy4,dy5,U[3],U[4],U[5],V[3],V[4],V[5]);
  if(!warm){
   float a=det(ay,dy4,dy5,u,U[4],U[5],v,V[4],V[5])/d;
   float z=det(dy3,ay,dy5,U[3],u,U[5],V[3],v,V[5])/d;
   float q=det(dy3,dy4,ay,U[3],U[4],u,V[3],V[4],v)/d;
   if(a>=0&&z>=0&&q>=0&&a+z+q<=1){wa=a;wb=z;wc=q;ai=3;bi=4;ci=5;best=0;}
  }
  if(best>0)for(int i=2;i<6;i++)for(int j=i+1;j<6;j++){
   if((!warm&&(i==2||j==2))||(warm&&(i==4||i==5||j==4||j==5)))continue;
   float iy=Y[i]-Y[0],iu=U[i],iv=V[i],jy=Y[j]-Y[0],ju=U[j],jv=V[j];
   float d0=dot(iy,iu,iv,iy,iu,iv,cw),d1=dot(jy,ju,jv,jy,ju,jv,cw),cross=dot(iy,iu,iv,jy,ju,jv,cw),t0=dot(ay,u,v,iy,iu,iv,cw),t1=dot(ay,u,v,jy,ju,jv,cw),den=d0*d1-cross*cross;
   float a=(d1*t0-cross*t1)/den,z=(d0*t1-cross*t0)/den;
   if(a<0||z<0||a+z>1){
    float x=clip(t0/d0),zz=clip(t1/d1),s=clip(dot(ay-jy,u-ju,v-jv,iy-jy,iu-ju,iv-jv,cw)/dot(iy-jy,iu-ju,iv-jv,iy-jy,iu-ju,iv-jv,cw));
    float x0=loss(y,u,v,x,0,i,j,cw),x1=loss(y,u,v,0,zz,i,j,cw),x2=loss(y,u,v,s,1-s,i,j,cw);
    if(x0<=x1&&x0<=x2){a=x;z=0;}else if(x1<=x2){a=0;z=zz;}else{a=s;z=1-s;}
   }
   float score=loss(y,u,v,a,z,i,j,cw);if(score<best){best=score;wa=a;wb=z;wc=0;ai=i;bi=j;ci=0;}
  }
  Arrays.fill(out,off,off+6,0);out[off]=Math.max(0,1-wa-wb-wc);out[off+ai]+=wa;out[off+bi]+=wb;out[off+ci]+=wc;
 }
 static byte[] render(int[]p){return render(p,.9f,0);}
 static byte[] renderAutumnWash(int[]p){return render(p,.85f,.6f);}
 private static byte[] render(int[]p,float saturation,float whiteBoost){
 final float cw=.35f,darkSat=.8f;final int cut=96;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],direct=new float[6],dark=new float[6];
 int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];float[]memo=new float[keys.length*6];int[]co={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,c=p[i],l=Quality.luma(c),z=(x+1)*6,k=(c*0x9e3779b9>>>18),off=k*6;
 if(!valid[k]||keys[k]!=c){valid[k]=true;keys[k]=c;IdealMixedInk.weightsWarmDaylight(c,saturation,memo,off,direct);
   if(l<cut+15){float blend=1-ramp((l-cut)/15f);darkWeights(c,darkSat,cw,dark,0);for(int j=0;j<6;j++)memo[off+j]+=blend*(dark[j]-memo[off+j]);}
   // For the independent paper-wash budget, bright source material
   // retains the natural white-paper anchor instead of excessive
   // high-contrast black stipple. Leave all former modes untouched.
   if(whiteBoost>0){
    float paper=memo[off]*whiteBoost*ramp((l-175)/35f);
    memo[off]-=paper;memo[off+1]+=paper;
   }
 }
 float ex=0;for(int j=0;j<6;j++){float f=memo[off+j],res=row[z+j];if(f<=.00001f){ex+=res;res=0;}err[j]=f+res;}
 int anchor=memo[off+1]>memo[off]?1:0;err[anchor]+=ex;int pick=anchor;float best=-Float.MAX_VALUE;
 for(int j=0;j<6;j++){if(memo[off+j]<=.00001f&&j!=anchor)continue;float score=err[j]+.045f*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(score>best){best=score;pick=j;}}
 err[pick]-=1;
 for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float f=co[j+2]/4f;float[]d=dy==0?row:next;for(int k2=0;k2<6;k2++)d[z+dx*6+k2]+=err[k2]*f;}
 raw[i/2]|=(byte)(Photo.codes[pick]<<((i&1)==0?4:0));
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}
 return raw;
 }

 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=25*n&&100L*s.dark<=25*n&&100L*s.gold>=10*n&&100L*s.skin>=8*n
      &&100L*s.red>=18*n&&(100L*s.cyan>=8*n||100L*s.blue>=8*n)&&100L*s.violet<=6*n;
 }
 private static void put(byte[]a,int i,int k){
  int sh=(i&1)==0?4:0;a[i/2]=(byte)((a[i/2]&~(15<<sh))|(Photo.codes[k]<<sh));
 }
 static byte[] protectCoolShadow(int[]p,byte[]base,byte[]raw){
  int w=FrameTools.width(p),h=p.length/w;byte[]out=raw.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i);
   float dark=1-ramp((l-108)/8f);
   float blue=ramp((b-r-6+8)/8f)*ramp((b-g-1+8)/8f);
   if((IdealMintGrain.blueNoiseThreshold(x+9,y+29)+1)*.5f<dark*blue&&!(old==1&&l<64))put(out,i,old);
  }}return out;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  byte[]raw=render(source);
  for(int mode=0;mode<3;mode++){
   byte[]candidate=mode==0?raw:mode==1?protectCoolShadow(source,baseline,raw):IdealMixedInk.rasterIllustratedGold(source.clone());
   if(IdealMixedInkProof.rejection(source,baseline,candidate,false)==null){
    for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
    return candidate;
   }
  }
  return baseline;
 }
}
