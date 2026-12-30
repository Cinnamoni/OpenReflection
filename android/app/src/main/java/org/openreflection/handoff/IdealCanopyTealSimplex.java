// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Physical blue/green coverage for mixed cool forest, water and shadow.
 * Hue-ray projection uses measured pigments with neutral anchors. Only
 * independently proven improvement is selected; otherwise exact parent. */
final class IdealCanopyTealSimplex{
 private IdealCanopyTealSimplex(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=20*n&&100L*s.dark<=65*n&&100L*s.cyan>=20*n&&100L*s.green>=10*n
    &&100L*s.red<=10*n&&100L*s.bright<=45*n&&100L*s.muted>=25*n;
 }
 static float r(float x){return IdealCyanMaterial.ramp(x);}
 static final float[]Y=IdealMixedInk.Y,U=IdealMixedInk.U,V=IdealMixedInk.V;
 static void weights(int c,float sat,float cw,float lift,float floor,float greenBias,float[]m,int o){
  int R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c);float y=Math.max(Y[0],Math.min(Y[1],l+lift*r((l-25)/35f)*r((205-l)/45f)));
  float u=(R-G)*sat,v=(B-G)*sat+greenBias*r((Math.min(G,B)-R-8)/25f),det=U[4]*V[5]-U[5]*V[4],a=Math.max(0,(u*V[5]-v*U[5])/det),b=Math.max(0,(v*U[4]-u*V[4])/det);
  float mass=a+b,dl=a*(Y[4]-Y[0])+b*(Y[5]-Y[0]),dh=dl-mass*(Y[1]-Y[0]);float t=IdealMixedInk.pickT(1/Math.max(.00001f,mass),y,Y[0],dl,Y[1],dh,cw*(u*u+v*v));
  float white=Math.max(0,Math.min(Math.max(0,1-mass*t),(y-Y[0]-t*dl)/(Y[1]-Y[0])))*r((l-floor)/26f);
  Arrays.fill(m,o,o+6,0);m[o]=Math.max(0,1-mass*t-white);m[o+1]=white;m[o+4]=a*t;m[o+5]=b*t;
 }
 static byte[] render(int[]p,byte[]base,float sat,float cw,float lift,float str,int low,int edge,float greenBias,int mode){
  int w=FrameTools.width(p),h=p.length/w;byte[]a=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],q=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]taps=mode==0?new int[]{1,0,2,-1,1,1,0,1,1}:Render.kernels[0];float div=mode==0?4:16;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){int i=y*w+x,c=p[i],R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c),old=Vision.ink(base,i),off=(x+1)*6,slot=c*0x9e3779b9>>>18,o=slot*6;
   float teal=r((G-R-5)/18f)*r((B-R-5)/18f)*r((65-Math.abs(G-B))/35f),f=str*teal*r((l-low)/25f)*r((225-l)/50f);
   if(edge>0&&x>1&&x<w-2&&y>1&&y<h-2){int gap=Math.max(Cartoon.distance(p[i-2],p[i+2]),Cartoon.distance(p[i-2*w],p[i+2*w]));f*=r((edge-gap)/edge);}
   if(f<=.001f){Arrays.fill(row,off,off+6,0);continue;}
   if(!valid[slot]||keys[slot]!=c){keys[slot]=c;valid[slot]=true;weights(c,sat,cw,lift,55,greenBias,memo,o);}
   int anchor=0;float ex=0;
   for(int k=0;k<6;k++){q[k]=f*memo[o+k]+(k==old?1-f:0);if(l<64&&k==1)q[k]=0;if(l<64&&old==1&&k==0)q[k]+=1-f;if(q[k]>q[anchor])anchor=k;float v=row[off+k];if(q[k]<=.00001f){ex+=v;v=0;}err[k]=q[k]+v;}
   err[anchor]+=ex;int pick=anchor;float best=-Float.MAX_VALUE;
   for(int k=0;k<6;k++)if(q[k]>.00001f){float v=err[k]+.045f*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(v>best){best=v;pick=k;}}
   err[pick]-=1;IdealMoonlitCoverage.put(a,i,pick);
   for(int j=0;j<taps.length;j+=3){int dx=dir*taps[j],dy=taps[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=taps[j+2]/div;float[]d=dy==0?row:next;for(int k=0;k<6;k++)d[off+dx*6+k]+=sc*err[k];}
  }float[]t=row;row=next;next=t;Arrays.fill(next,0);}return a;
 }
 static byte[] choose(int[]p,byte[]b){
  byte[]a=render(p,b,1.3f,.15f,0f,1f,10,0,8f,0);
  return IdealSnowVioletTone.blueRedBudget(p,b,a)&&IdealAuroraCoverage.improved(p,b,a)?a:b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]b=parent.render(pixels),a=choose(p,b);
  if(a==b)return b;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
