// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Locally redistribute the existing six-ink coverage in cool, muted low-key
 * gradients. No positional or image-identity rules. Preserve tonal separation
 * and limit opposing pigment; retain the parent if any proof rejects the trial. */
final class IdealDiffuseLightCoverage {
 private IdealDiffuseLightCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;
  long n=s.n;
  return 100L*s.dark>=50*n&&100L*s.deep>=8*n&&100L*s.bright<=10*n
      &&100L*s.muted>=70*n&&100L*s.cool>=25*n&&100L*s.violet<=8*n;
 }
 static int diff(int a,int b){return Math.max(Math.abs((a>>16&255)-(b>>16&255)),Math.max(Math.abs((a>>8&255)-(b>>8&255)),Math.abs((a&255)-(b&255))));}
 static float mask(int[]p,int i,int w,int h,int sd,int ld){
  int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b),x=i%w,y=i/w;
  int g1=Math.max(Math.max(diff(c,p[y*w+Math.max(0,x-sd)]),diff(c,p[y*w+Math.min(w-1,x+sd)])),
       Math.max(diff(c,p[Math.max(0,y-sd)*w+x]),diff(c,p[Math.min(h-1,y+sd)*w+x])));
  int g2=Math.max(Math.max(diff(c,p[y*w+Math.max(0,x-ld)]),diff(c,p[y*w+Math.min(w-1,x+ld)])),
       Math.max(diff(c,p[Math.max(0,y-ld)*w+x]),diff(c,p[Math.min(h-1,y+ld)*w+x])));
  float skin=(r-g>7&&r-g<50&&g-b>=-5&&g-b<=38)?ramp((l-85)/20f):0;
  float tone=ramp((l-18)/14f)*ramp((145-l)/26f)*ramp((52-span)/21f);
  return tone*ramp((13-g1)/9f)*ramp((33-g2)/22f)*(1-skin);
 }
 // Rolling integer pigment histogram: O(width) scratch, not six full
 // 1200x1600 integral images. Exact local counts in either scan direction.
 static void addRow(int[][]cols,byte[]base,int w,int y,int sign){
  for(int x=0;x<w;x++)cols[Vision.ink(base,y*w+x)][x]+=sign;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] render(int[]p,byte[]base){
  int w=FrameTools.width(p),h=p.length/w,radius=Math.max(1,Math.round(w*3/1200f));
  int sd=radius,ld=Math.max(3,Math.round(w*12/1200f));
  final float transfer=.65f,gain=.25f;
  byte[]out=base.clone();int[][]cols=new int[6][w];int[]counts=new int[6];
  for(int yy=0;yy<Math.min(h,radius+1);yy++)addRow(cols,base,w,yy,1);
  float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],q=new float[6],mix=new float[6];int[]co={1,0,2,-1,1,1,0,1,1};float[]Y=IdealMixedInk.Y;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);
   if(y>0){if(y-radius-1>=0)addRow(cols,base,w,y-radius-1,-1);if(y+radius<h)addRow(cols,base,w,y+radius,1);}
   int dir=y%2==0?1:-1,start=dir==1?0:w-1;
   int vrows=Math.min(h,y+radius+1)-Math.max(0,y-radius);
   Arrays.fill(counts,0);
   for(int xx=Math.max(0,start-radius);xx<Math.min(w,start+radius+1);xx++)
    for(int k=0;k<6;k++)counts[k]+=cols[k][xx];
   for(int x=start;x>=0&&x<w;x+=dir){
   if(x!=start){
    int leaving=x-dir*(radius+1),entering=x+dir*radius;
    for(int k=0;k<6;k++){if(leaving>=0&&leaving<w)counts[k]-=cols[k][leaving];if(entering>=0&&entering<w)counts[k]+=cols[k][entering];}
   }
   int i=y*w+x,c=p[i],l=Quality.luma(c),old=Vision.ink(base,i),r=c>>16&255,g=c>>8&255,b=c&255,z=(x+1)*6;
   float a=mask(p,i,w,h,sd,ld);if(a<.02f){Arrays.fill(row,z,z+6,0);continue;}
   int n=(Math.min(w,x+radius+1)-Math.max(0,x-radius))*vrows;
   float meanY=0;
   for(int k=0;k<6;k++){q[k]=counts[k]/(float)n;meanY+=q[k]*Y[k];}
   // Redistribute the parent's own local coverage. Preserve its mean
   // tonal scale at first, then gently restore compressed light gradients.
   if(l<105){q[0]+=q[1];q[1]=0;}
   if(l<108&&b>=r-7){float mass=q[2]*transfer;q[2]-=mass;float blue=ramp((b-r+8)/23f);q[4]+=mass*(.5f+.5f*blue);q[5]+=mass*.25f*(1-blue);q[3]+=mass*.25f*(1-blue);}
   float cool=ramp((b-r-2)/13f)*ramp((b-g+1)/12f);float bad=q[3]*cool*.65f;q[3]-=bad;q[4]+=bad;bad=q[5]*cool*.50f;q[5]-=bad;q[4]+=bad;float actual=0;for(int k=0;k<6;k++)actual+=q[k]*Y[k];
   // Restore luminance lost by removing high-luminance opposing pigment;
   // brighten only the upper part of the source tonal ramp, not dark floor.
   float target=meanY+1.5f*ramp((l-48)/30f)*ramp((145-l)/38f);
   float delta=Math.max(0,target-actual);
   float zc=q[3]+q[4]+q[5];
   float br=zc>.005f?q[3]/zc:.25f,bg=zc>.005f?q[5]/zc:.25f,bb=zc>.005f?q[4]/zc:.50f;
   br*=1-cool;bg*=1-cool;bb=1-br-bg;float yb=br*Y[3]+bg*Y[5]+bb*Y[4];
   float move=Math.min(q[0],delta/Math.max(12,yb-Y[0]));q[0]-=move;q[3]+=move*br;q[5]+=move*bg;q[4]+=move*bb;
   if(l>=105){float after=0;for(int k=0;k<6;k++)after+=q[k]*Y[k];float wh=Math.min(q[0],Math.max(0,target-after)/(Y[1]-Y[0]));q[0]-=wh;q[1]+=wh;}
   // Use the physically constrained chroma estimate only when the
   // parent's redistributed pigment mix departs from source hue.
   float qY=0,qu=0,qv=0;for(int k=0;k<6;k++){qY+=q[k]*Y[k];qu+=q[k]*IdealMixedInk.U[k];qv+=q[k]*IdealMixedInk.V[k];}
   if(l<105){
    float u=r-g,v=b-g,expectU=u*.85f,expectV=v*.85f;
    float distance=(float)Math.hypot(qu-expectU,qv-expectV);
    if(distance>5){
     int targetRGB=Ultra.rgb(Render.clip(Math.round(qY+r-l)),Render.clip(Math.round(qY+g-l)),Render.clip(Math.round(qY+b-l)));
     IdealDaylightCoverage.darkWeights(targetRGB,.85f,.65f,mix,0);
     float t=ramp((distance-5)/20f)*gain;
     for(int k=0;k<6;k++)q[k]+=t*(mix[k]-q[k]);
    }
   }
   float ex=0;for(int k=0;k<6;k++){q[k]=a*q[k]+(k==old?1-a:0);float e=row[z+k];if(q[k]<=.00001f){ex+=e;e=0;}err[k]=q[k]+e;}
   int anchor=q[0]>q[4]?0:4;err[anchor]+=ex;float best=-Float.MAX_VALUE;int k=old;
   for(int j=0;j<6;j++)if(q[j]>.00001f){float s=err[j]+.09f*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(s>best){best=s;k=j;}}
   err[k]-=1;for(int j=0;j<co.length;j+=3){int xx=x+dir*co[j],yy=y+co[j+1];if(xx<0||xx>=w||yy>=h)continue;float m=co[j+2]/4f;float[]d=co[j+1]==0?row:next;for(int t=0;t<6;t++)d[(xx+1)*6+t]+=err[t]*m;}
   IdealMoonlitCoverage.put(out,i,k);
  }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}return out;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  byte[]candidate=render(source,baseline);
  if(IdealMixedInkProof.rejection(source,baseline,candidate,false)!=null
     ||IdealPastelHueProof.rejection(source,baseline,candidate)!=null
     ||IdealNightFloor.rejection(source,baseline,candidate)!=null)return baseline;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
