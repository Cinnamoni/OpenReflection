// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Dark mixed-light scenes: preserve contrast at a physically attainable
 * black floor and avoid paper-white or opposing pigment specks. The
 * source-detail test measures correlated contrast, not dither noise. */
final class IdealNightFloor {
 private IdealNightFloor(){}
 private static final float[] LIFT=new float[96];
 static { for(int l=0;l<LIFT.length;l++)LIFT[l]=Math.max(0,48+48*(float)Math.pow(l/96.0,1.4f)-l)*.75f; }
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=55*n&&100L*s.deep>=10*n&&100L*s.bright<=15*n
      &&100L*s.muted>=45*n&&100L*s.cool>=15*n&&100L*s.warmDark>=4*n
      &&(100L*s.gold>=2*n||100L*s.red>=5*n)&&100L*s.skin<=8*n;
 }
 static int[] adjust(int[]p){
  int[]a=p.clone();int w=FrameTools.width(p);
  for(int i=0;i<a.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
   if(l>=96)continue;
   float lift=LIFT[l],cool=IdealCyanMaterial.ramp((b-r+3)/18f)*IdealCyanMaterial.ramp((b-g+6)/20f)*IdealCyanMaterial.ramp((96-l)/30f);
   float sat=1+.15f*cool;
   a[i]=Ultra.rgb(Render.clip(Math.round(l+(r-l)*sat+lift)),Render.clip(Math.round(l+(g-l)*sat+lift)),Render.clip(Math.round(l+(b-l)*sat+lift)));
  }return a;
 }

 static double[][] metrics(int[]p,byte[]raw){
  int w=FrameTools.width(p),h=p.length/w;
  double[][]ret=new double[6][3];
  for(int pass=0;pass<2;pass++){
   int step=Math.max(2,Math.round(w*(pass==0?8:16)/1200f)),cols=(w+step-1)/step,rows=(h+step-1)/step;
   float[]src=new float[cols*rows],dst=new float[src.length];
   for(int y=0;y<rows;y++){FrameTools.checkpoint(y);for(int x=0;x<cols;x++){
    int n=0;float a=0,b=0;
    for(int yy=y*step;yy<Math.min(h,(y+1)*step);yy++)for(int xx=x*step;xx<Math.min(w,(x+1)*step);xx++){int i=yy*w+xx;a+=Quality.luma(p[i]);b+=Quality.luma(Studio.PAPER[Vision.ink(raw,i)]);n++;}
    int i=y*cols+x;src[i]=a/n;dst[i]=b/n;
   }}
   double[][] acc=new double[3][4];
   for(int y=0;y<rows;y++){FrameTools.checkpoint(y);for(int x=0;x<cols;x++){
    int i=y*cols+x;
    for(int dir=0;dir<2;dir++){
     if(dir==0&&x+1==cols||dir==1&&y+1==rows)continue;int j=i+(dir==0?1:cols);
     float a=src[i],b=src[j],d=a-b,e=dst[i]-dst[j];
     if(Math.max(a,b)>75||Math.abs(d)<1.0||Math.abs(d)>22)continue;
     int family=(a+b)*.5f<35?0:(a+b)*.5f<55?1:2;
     acc[family][0]+=d*e;acc[family][1]+=d*d;acc[family][2]+=e*e;acc[family][3]++;
    }
   }}
   for(int j=0;j<3;j++){double[]a=acc[j],r=ret[pass*3+j];r[0]=a[3];r[1]=a[0]/Math.sqrt(Math.max(1e-7,a[1]*a[2]));r[2]=Math.max(0,a[0]/Math.max(1e-7,a[1]));}
  }
  return ret;
 }
 static String rejection(int[]p,byte[]base,byte[]a){
  double[][]b=metrics(p,base),z=metrics(p,a);
  for(int j=0;j<b.length;j++){
   if(b[j][0]<50||b[j][1]<.5)continue;
   if(z[j][1]<b[j][1]-.055)return "shadow correlation "+j+" "+b[j][1]+"/"+z[j][1];
   if(z[j][2]<.83*b[j][2])return "shadow amplitude "+j+" "+b[j][2]+"/"+z[j][2];
  }return null;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  byte[]candidate=IdealDaylightCoverage.render(adjust(source));
  if(IdealMixedInkProof.rejection(source,baseline,candidate,false)!=null||rejection(source,baseline,candidate)!=null)return baseline;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
