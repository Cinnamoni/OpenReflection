// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** High-key mixed golden and violet illustration. Physically reachable
 * white/yellow/red and rose pigment triangles preserve the warm source.
 * Keep existing blue detail and any family whose independent material
 * proof fails; no image identity or spatial tile voting. */
final class IdealGoldRoseCoverage{
 private IdealGoldRoseCoverage(){}
 private static final float[] GOLD_Y={0,-32,-160},GOLD_R={-48,-160,-160};
 private static final int[][] ROSE_TRIANGLES={{1,3,4},{1,3,2},{0,3,4},{0,3,1},{0,2,3}};
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=40*n&&100L*s.bright<=80*n&&100L*s.dark<=12*n
   &&100L*s.gold>=20*n&&100L*s.gold<=55*n&&100L*s.red>=25*n&&100L*s.violet>=1*n&&100L*s.violet<=25*n
   &&100L*s.skin>=10*n&&100L*s.muted>=25*n&&100L*s.muted<=70*n&&100L*s.blue<=12*n&&100L*s.cyan<=8*n&&100L*s.green<=8*n;
 }
 static float r(float x){return IdealCyanMaterial.ramp(x);}
 static float error(float a,float b,float x,float y,float z,float[]u,float[]v,float blueW){
 float dx=x-a*u[0]-b*v[0],dy=y-a*u[1]-b*v[1],dz=z-a*u[2]-b*v[2];return dx*dx+dy*dy+blueW*dz*dz;
 }
 static void warmTriangle(int c,float lift,float blueWeight,float[]out){
  float x=(c>>16&255)-224+lift,y=(c>>8&255)-224+lift,z=(c&255)-224+lift;
  float[]u=GOLD_Y,v=GOLD_R;
  float uu=1024+25600*blueWeight,vv=2304+25600+25600*blueWeight,uv=5120+25600*blueWeight,du=-32*y-160*blueWeight*z,dv=-48*x-160*y-160*blueWeight*z;
  float det=uu*vv-uv*uv,a=(vv*du-uv*dv)/det,b=(uu*dv-uv*du)/det;
  if(a<0||b<0||a+b>1){float aa=Math.max(0,Math.min(1,du/uu)),bb=Math.max(0,Math.min(1,dv/vv)),t=Math.max(0,Math.min(1,(du-dv-uv+vv)/(uu+vv-2*uv)));float e0=error(aa,0,x,y,z,u,v,blueWeight),e1=error(0,bb,x,y,z,u,v,blueWeight),e2=error(t,1-t,x,y,z,u,v,blueWeight);if(e0<=e1&&e0<=e2){a=aa;b=0;}else if(e1<=e2){a=0;b=bb;}else{a=t;b=1-t;}}
  Arrays.fill(out,0);out[1]=1-a-b;out[2]=a;out[3]=b;
 }
 static void roseTriangle(int c,float[]out){
 float X=c>>16&255,Y=c>>8&255,Z=c&255,best=Float.MAX_VALUE,aa=0,bb=0;int ai=1,bi=3,ci=4;
 int[][]tri=ROSE_TRIANGLES; // RGB nearest attainable warm/violet face
 for(int[] t:tri){
  int p=Studio.PAPER[t[0]],q=Studio.PAPER[t[1]],r=Studio.PAPER[t[2]];
  float x=X-(p>>16&255),y=Y-(p>>8&255),z=Z-(p&255);
  float ux=(q>>16&255)-(p>>16&255),uy=(q>>8&255)-(p>>8&255),uz=(q&255)-(p&255),vx=(r>>16&255)-(p>>16&255),vy=(r>>8&255)-(p>>8&255),vz=(r&255)-(p&255);
  float uu=ux*ux+uy*uy+uz*uz,vv=vx*vx+vy*vy+vz*vz,uv=ux*vx+uy*vy+uz*vz,du=x*ux+y*uy+z*uz,dv=x*vx+y*vy+z*vz,det=uu*vv-uv*uv;
  if(det<=.00001f)continue;
  float a=(vv*du-uv*dv)/det,b=(uu*dv-uv*du)/det;
  if(a<0||b<0||a+b>1){float a0=Math.max(0,Math.min(1,du/uu)),b0=Math.max(0,Math.min(1,dv/vv)),k=Math.max(0,Math.min(1,(du-dv-uv+vv)/(uu+vv-2*uv)));
   float e0=dist(x,y,z,a0,0,ux,uy,uz,vx,vy,vz),e1=dist(x,y,z,0,b0,ux,uy,uz,vx,vy,vz),e2=dist(x,y,z,k,1-k,ux,uy,uz,vx,vy,vz);
   if(e0<=e1&&e0<=e2){a=a0;b=0;}else if(e1<=e2){a=0;b=b0;}else{a=k;b=1-k;}
  }
  float e=dist(x,y,z,a,b,ux,uy,uz,vx,vy,vz);if(e<best){best=e;aa=a;bb=b;ai=t[0];bi=t[1];ci=t[2];}
 }Arrays.fill(out,0);out[ai]=1-aa-bb;out[bi]=aa;out[ci]=bb;
 }
 static float dist(float x,float y,float z,float a,float b,float ux,float uy,float uz,float vx,float vy,float vz){float X=x-a*ux-b*vx,Y=y-a*uy-b*vy,Z=z-a*uz-b*vz;return X*X+Y*Y+Z*Z;}
 static void weight(int c,float goldSat,float goldLift,float paper,float skinBlue,float shadow,float roseGain,float skinSat,float coolRed,float[]q,int o,float[]direct,float[]dark){
 int R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c),span=Cartoon.spread(R,G,B);
 float gold=r((G-B-8)/16f)*r((R-G-2)/12f)*r((58-R+G)/20f)*r((l-85)/30f);
 float violet=r((B-G-3)/14f)*r((R-G+5)/14f)*r((170-l)/70f);
 float skin=r((R-G-5)/9f)*r((55-R+G)/15f)*r((G-B+6)/10f)*r((43-G+B)/18f)*r((l-95)/30f)*r((236-l)/25f);
 float neutral=r((20-span)/14f);
 float sat=.75f+.15f*violet+skinSat*skin;
 float shift=4;
 IdealMixedInk.weights(c,shift,sat,.35f,72,16,q,o,direct);
 float gmix=goldSat*gold*r((l-145)/30f);
 if(gmix>0){warmTriangle(c,goldLift,1.2f,direct);for(int j=0;j<6;j++)q[o+j]+=gmix*(direct[j]-q[o+j]);}
 float rose=roseGain*r((R-G-10)/16f)*r((R-B+5)/14f)*r((B-G+5)/12f)*r((l-75)/20f);
 if(rose>0){roseTriangle(c,direct);for(int j=0;j<6;j++)q[o+j]+=rose*(direct[j]-q[o+j]);}
 float a=shadow*(1-r((l-80)/25f));if(a>0){IdealDaylightCoverage.darkWeights(c,.8f,.35f,dark,0);for(int j=0;j<6;j++)q[o+j]+=a*(dark[j]-q[o+j]);}
 float rm=q[o+5]*Math.max(.5f*neutral,Math.max(.8f*violet,.9f*skin));q[o+5]-=rm;q[o+4]+=rm*violet;q[o+3]+=rm*skin*(1-violet);q[o]+=rm*(1-violet)*(1-skin);
 rm=q[o+4]*skinBlue*skin;q[o+4]-=rm;q[o+3]+=rm*.6f;q[o+1]+=rm*.4f;
 // Replace imperceptible dark coverage only in bright source, preserving shading onset.
 rm=q[o]*paper*r((l-155)/30f);q[o]-=rm;q[o+1]+=rm;
 if(l<108){float cool=r((B-R+4)/9f)*r((G-R+6)/10f);rm=q[o+1]*Math.max(1-r((l-70)/35f),cool);q[o+1]-=rm;q[o]+=rm; }
 if(l>=108&&B-R>10&&B-G>4){rm=q[o+2]+q[o+5];q[o+2]=q[o+5]=0;q[o+4]+=rm;}
 if(l<64){q[o]+=q[o+1];q[o+1]=0;}
 float cool=r((B-R+6)/10f)*r((G-R+8)/10f)*r((112-l)/20f);
 rm=q[o+3]*coolRed*cool;q[o+3]-=rm;q[o+4]+=rm*.9f;q[o]+=rm*.1f;
 }
 private static byte[] raster(int[]p,float goldSat,float goldLift,float paper,float skinBlue,float shadow,float roseGain,float skinSat,float coolRed,float jitter){
 int w=FrameTools.width(p),h=p.length/w;byte[]a=new byte[(p.length+1)/2];float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],direct=new float[6],dark=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]tap={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){int i=y*w+x,c=p[i],z=(x+1)*6,slot=c*0x9e3779b9>>>18,o=slot*6;
 if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;weight(c,goldSat,goldLift,paper,skinBlue,shadow,roseGain,skinSat,coolRed,memo,o,direct,dark);}
 float ex=0;int anchor=0;for(int j=0;j<6;j++){float v=row[z+j],q=memo[o+j];if(q<=.00001f){ex+=v;v=0;}err[j]=q+v;if(q>memo[o+anchor])anchor=j;}err[anchor]+=ex;
 int pick=anchor;float best=-Float.MAX_VALUE;for(int j=0;j<6;j++)if(memo[o+j]>.00001f){float score=err[j]+jitter*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(score>best){best=score;pick=j;}}err[pick]-=1;IdealMoonlitCoverage.put(a,i,pick);
 for(int j=0;j<tap.length;j+=3){int dx=tap[j]*dir,dy=tap[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=tap[j+2]/4f;float[]d=dy==0?row:next;for(int k=0;k<6;k++)d[z+dx*6+k]+=sc*err[k];}
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}return a;
 }
 static byte[] render(int[]p){return raster(p,.4f,-4,0,.5f,.35f,.35f,.03f,.2f,.035f);}

 static byte[] hold(int[]p,byte[]b,byte[]d,int rad){
  int w=FrameTools.width(p),h=p.length/w,s=w+1;int[]sum=new int[s*(h+1)];byte[]a=d.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int run=0;for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c);
   boolean blue=B-R>8&&G-R>3||B-R>10&&B-G>8;
   blue|=l<108&&B-R>0&&G-R>=-3;
   if(blue)run++;sum[(y+1)*s+x+1]=sum[y*s+x+1]+run;
  }}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1),n=sum[y1*s+x1]-sum[y0*s+x1]-sum[y1*s+x0]+sum[y0*s+x0];
   if(n>0)IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));
  }}return a;
 }
 static boolean cobalt(int[]p,byte[]b,byte[]a){return IdealCobaltReflection.blueProof(p,b)[0]<20||IdealCobaltReflection.gradientSafe(p,b,a);}

 static boolean[] bad(double[][]b,double[][]z,boolean mixed,int n,float tolerance){
  boolean[]out=new boolean[b[0].length];for(int j=0;j<out.length;j++){
   if(b[3][j]<Math.max(12,n*.002))continue;
   out[j]=z[0][j]>b[0][j]+tolerance*Math.max(mixed?1:1.2,.045*b[0][j]);
   if(j<(mixed?5:3)||j>(mixed?12:8))continue;
   out[j]|=z[1][j]>b[1][j]+tolerance*Math.max(5,.12*b[1][j])||z[5][j]>b[5][j]+tolerance*Math.max(5,.15*b[5][j]);
   if(z[2][j]>b[2][j]+tolerance*Math.max(2.5,.10*b[2][j])){
    boolean trade=mixed?((z[0][j]<=.95*b[0][j]&&z[1][j]<=b[1][j]-3)||(z[0][j]<=b[0][j]+.2&&z[1][j]<=b[1][j]-4&&z[5][j]<=b[5][j]-4))&&z[2][j]<=b[2][j]+Math.max(6,.25*b[2][j]):z[0][j]<=.92*b[0][j]&&z[1][j]<=b[1][j]-5&&z[2][j]<=b[2][j]+Math.max(7,.35*b[2][j]);
    if(!trade)out[j]=true;
   }
  }return out;
 }
 static byte[] repair(int[]p,byte[]b,byte[]d,int rad){
  final float tol=.8f; final int mode=2;
  boolean[]mixed=bad(IdealMixedInkProof.material(p,b),IdealMixedInkProof.material(p,d),true,p.length,tol);
  boolean[]pastel=bad(IdealPastelHueProof.material(p,b),IdealPastelHueProof.material(p,d),false,p.length,tol);
  boolean dark=IdealNightFloor.rejection(p,b,d)!=null;int w=FrameTools.width(p),h=p.length/w,s=w+1;int[]sum=new int[s*(h+1)];byte[]a=d.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int run=0;for(int x=0;x<w;x++){
   int c=p[y*w+x],l=Quality.luma(c);if(mixed[IdealMixedInkProof.family(c)]||pastel[IdealPastelHueProof.family(c)]||dark&&l<90)run++;
   sum[(y+1)*s+x+1]=sum[y*s+x+1]+run;
  }}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,bb=c&255,l=Quality.luma(c),f=IdealMixedInkProof.family(c),pf=IdealPastelHueProof.family(c),old=Vision.ink(b,i),now=Vision.ink(a,i);
   int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1),n=sum[y1*s+x1]-sum[y0*s+x1]-sum[y1*s+x0]+sum[y0*s+x0];boolean keep=n>0&&(mode==0||100*n>=25*(x1-x0)*(y1-y0));
   if(mode==2){boolean cool=l<108&&bb>=r-3&&g>=r-5,skin=f==5||pf==4;
     keep|=now==1&&(l<64||cool)&&old!=1||now==0&&l>180&&old!=0||now==4&&skin&&old!=4||now==5&&(skin||f==6||f==7)&&old!=5;}
   if(keep)IdealMoonlitCoverage.put(a,i,old);
  }}return a;
 }
 static boolean improved(int[]p,byte[]base,byte[]a){
  if(Arrays.equals(base,a))return false;IdealProofContext proof=new IdealProofContext(p,base,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,base,a)!=null
     ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null
     ||!IdealVioletShadowField.structurePreserved(p,base,a)||!IdealWarmMaterialBuffer.safe(p,base,a)
     ||!IdealBlueShadowGradient.structurePreserved(p,base,a)||!cobalt(p,base,a))return false;
  int w=FrameTools.width(p),h=p.length/w,b=IdealLuminousGlass.glints(p,base,w,h),z=IdealLuminousGlass.glints(p,a,w,h);
  return z>=b-Math.max(10,100*p.length/1920000f)-.015f*b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]base=parent.render(pixels);
  int w=FrameTools.width(p);byte[]a=hold(p,base,render(p),Math.max(1,Math.round(w*5/1200f)));
  if(!improved(p,base,a)){
   a=repair(p,base,a,Math.max(1,Math.round(w*2/1200f)));
   if(!improved(p,base,a))return base;
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;
 }
}
