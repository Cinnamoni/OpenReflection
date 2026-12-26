// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Source-local pigment coverage for luminous high-chroma gold watercolor,
 * with independent warm-material detail protection. */
final class IdealGoldWashCoverage{
 private IdealGoldWashCoverage(){}
 static float clip(float x){return Math.max(0,Math.min(1,x));}
 static float dot(float ay,float au,float av,float by,float bu,float bv,float cw){return ay*by+cw*(au*bu+av*bv);}
 private static final float[] Y=IdealMixedInk.Y,U=IdealMixedInk.U,V=IdealMixedInk.V;
 static float loss(float y,float u,float v,float a,float b,int i,int j,int k,float cw){float dy=Y[k]+a*(Y[i]-Y[k])+b*(Y[j]-Y[k])-y,du=a*U[i]+b*U[j]-u,dv=a*V[i]+b*V[j]-v;return dot(dy,du,dv,dy,du,dv,cw);}
 static void project(int c,float cw,float sat,float[]out,int off){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);float y=l,u=(r-g)*sat,v=(b-g)*sat;float best=Float.MAX_VALUE,aa=0,bb=0;int anchor=1;
  for(int k=0;k<=1;k++){
   int i=2,j=3;float ay=y-Y[k],iy=Y[i]-Y[k],iu=U[i],iv=V[i],jy=Y[j]-Y[k],ju=U[j],jv=V[j];
   float d0=dot(iy,iu,iv,iy,iu,iv,cw),d1=dot(jy,ju,jv,jy,ju,jv,cw),cross=dot(iy,iu,iv,jy,ju,jv,cw),t0=dot(ay,u,v,iy,iu,iv,cw),t1=dot(ay,u,v,jy,ju,jv,cw),den=d0*d1-cross*cross;
   float a=(d1*t0-cross*t1)/den,z=(d0*t1-cross*t0)/den;
   if(a<0||z<0||a+z>1){
    float x=clip(t0/d0),zz=clip(t1/d1),s=clip(dot(ay-jy,u-ju,v-jv,iy-jy,iu-ju,iv-jv,cw)/dot(iy-jy,iu-ju,iv-jv,iy-jy,iu-ju,iv-jv,cw));
    float x0=loss(y,u,v,x,0,i,j,k,cw),x1=loss(y,u,v,0,zz,i,j,k,cw),x2=loss(y,u,v,s,1-s,i,j,k,cw);
    if(x0<=x1&&x0<=x2){a=x;z=0;}else if(x1<=x2){a=0;z=zz;}else{a=s;z=1-s;}
   }
   float score=loss(y,u,v,a,z,i,j,k,cw);if(score<best){best=score;aa=a;bb=z;anchor=k;}
  }
  Arrays.fill(out,off,off+6,0);out[off+anchor]=Math.max(0,1-aa-bb);out[off+2]=aa;out[off+3]=bb;
 }
 static void put(byte[]a,int i,int k){int sh=(i&1)==0?4:0;a[i/2]=(byte)((a[i/2]&~(15<<sh))|(Photo.codes[k]<<sh));}
 static float mask(int c){int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);return IdealCyanMaterial.ramp((r-b-32)/32f)*IdealCyanMaterial.ramp((g-b-10)/25f)*IdealCyanMaterial.ramp((r-g+10)/15f)*IdealCyanMaterial.ramp((l-108)/28f);}
 static byte[] render(int[]p,byte[]base,float cw,float sat,float strength){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]co={1,0,2,-1,1,1,0,1,1};
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){int i=y*w+x,c=p[i],z=(x+1)*6,old=Vision.ink(base,i),k=c*0x9e3779b9>>>18,off=k*6;float f=mask(c)*strength;if(f<=.01)continue;
  if(!valid[k]||keys[k]!=c){valid[k]=true;keys[k]=c;project(c,cw,sat,memo,off);}
  float extra=0;int anchor=memo[off+2]>=memo[off+3]?2:3;for(int j=0;j<6;j++){float q=f*memo[off+j]+(j==old?1-f:0),res=row[z+j];if(q<=.00001f){extra+=res;res=0;}err[j]=q+res;}err[anchor]+=extra;float b=-Float.MAX_VALUE;int pick=anchor;
  for(int j=0;j<6;j++){float q=f*memo[off+j]+(j==old?1-f:0);if(q<=.00001&&j!=anchor)continue;float score=err[j]+.045f*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(score>b){b=score;pick=j;}}
  err[pick]-=1;put(a,i,pick);
  for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float q=co[j+2]/4f;float[]dest=dy==0?row:next;for(int k2=0;k2<6;k2++)dest[z+dx*6+k2]+=err[k2]*q;}
  }float[]t=row;row=next;next=t;Arrays.fill(next,0);}
  return a;
 }
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=45*n&&100L*s.gold>=20*n&&100L*s.red>=10*n
      &&100L*s.dark<=10*n&&100L*s.skin<=12*n&&100L*s.green<=20*n;
 }
 static double[][] metrics(int[]p,byte[]raw){
  int w=FrameTools.width(p),h=p.length/w;double[][]out=new double[2][3];
  for(int pass=0;pass<2;pass++){int step=Math.max(2,Math.round(w*(pass==0?8:16)/1200f)),cols=(w+step-1)/step,rows=(h+step-1)/step;float[]s=new float[cols*rows],d=new float[s.length];boolean[]m=new boolean[s.length];
   for(int y=0;y<rows;y++){FrameTools.checkpoint(y);for(int x=0;x<cols;x++){int n=0,ng=0,sum=0,dst=0;for(int yy=y*step;yy<Math.min(h,(y+1)*step);yy++)for(int xx=x*step;xx<Math.min(w,(x+1)*step);xx++){int i=yy*w+xx,c=p[i];n++;if(mask(c)>.5f)ng++;sum+=Quality.luma(c);dst+=Quality.luma(Studio.PAPER[Vision.ink(raw,i)]);}int i=y*cols+x;s[i]=sum/(float)n;d[i]=dst/(float)n;m[i]=ng*2>=n;}}
   double de=0,dd=0,ee=0,cnt=0;for(int y=0;y<rows;y++)for(int x=0;x<cols;x++){int i=y*cols+x;if(!m[i])continue;for(int dir=0;dir<2;dir++){if(dir==0&&x+1==cols||dir==1&&y+1==rows)continue;int j=i+(dir==0?1:cols);if(!m[j])continue;float a=s[i]-s[j],b=d[i]-d[j];if(Math.abs(a)<1||Math.abs(a)>50)continue;de+=a*b;dd+=a*a;ee+=b*b;cnt++;}}
   out[pass][0]=cnt;out[pass][1]=de/Math.sqrt(Math.max(.0001,dd*ee));out[pass][2]=Math.max(0,de/Math.max(.0001,dd));
  }return out;
 }
 static String rejection(int[]p,byte[]base,byte[]a){
  int[]b=IdealMixedInkProof.artifacts(p,base),z=IdealMixedInkProof.artifacts(p,a);float unit=p.length/1920000f;
  for(int i=0;i<b.length;i++)if(z[i]>b[i]+Math.max(3,100*unit)+.03*b[i])return "spots "+i;
  String why=IdealPastelHueProof.rejection(p,base,a);if(why!=null)return why;why=IdealNightFloor.rejection(p,base,a);if(why!=null)return why;
  double[][]x=metrics(p,base),y=metrics(p,a);
  for(int i=0;i<x.length;i++){if(x[i][0]<50||x[i][1]<.5)continue;if(y[i][1]<x[i][1]-.055)return "gold texture correlation "+x[i][1]+"/"+y[i][1];if(y[i][2]<.83*x[i][2])return "gold texture amplitude "+x[i][2]+"/"+y[i][2];}return null;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
 int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base,.15f,.85f,.65f);
 if(Arrays.equals(base,a)||rejection(source,base,a)!=null)return base;
 for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
