// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Pale green/yellow artwork: diffuse bounded physical pigment coverage,
 * keeping the existing neutral and dark anchors. The tiny warm-shadow
 * correction uses an integrated colour objective, not a change of LUT.
 * The original packed parent remains the fallback for every rejected trial. */
final class IdealGreenWashCoverage {
 private IdealGreenWashCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=45*n&&100L*s.bright<=85*n&&100L*s.green>=18*n&&100L*s.green<=70*n
     &&100L*s.dark<=8*n&&100L*s.muted>=25*n&&100L*s.muted<=85*n&&100L*s.gold>=4*n&&100L*s.gold<=30*n
     &&100L*s.cyan<=25*n&&100L*s.blue<4*n&&100L*s.red<12*n;
 }

 private static float r(float x){return IdealCyanMaterial.ramp(x);}
 private static void transfer(float[]m,int o,int from,int to,float f){float v=m[o+from]*Math.max(0,Math.min(1,f));m[o+from]-=v;m[o+to]+=v;}
 private static void weights(int c,float sat,float cw,float shift,float boost,int guard,float[]m,int o,float[]d,float yellow){
 int l=Quality.luma(c),rr=c>>16&255,g=c>>8&255,b=c&255,span=Cartoon.spread(rr,g,b);float green=r((g-rr+4)/16f)*r((g-b-5)/20f),warm=r((rr-g-3)/12f)*r((g-b+3)/16f),cool=r((b-rr-4)/12f)*r((b-g-2)/12f),neutral=r((20-span)/9f),paper=r((l-175)/45f);
 IdealMixedInk.weights(c,shift,sat+.10f*green,cw,90,18,m,o,d);
 // Avoid black specks in white paper; keep true dark pigment, and do not
 // force a cool pigment into genuine warm or dark material.
 transfer(m,o,0,1,boost*paper);
 if(guard>=1){
  float yellowGuard=Math.max(cool,neutral)*r((220-l)/25f);transfer(m,o,2,l>155?1:0,yellowGuard);
  transfer(m,o,5,l>160?1:0,Math.max(warm,neutral)*.85f);
  transfer(m,o,4,l>160?1:0,warm*.90f);
 }
 if(guard>=2){ float a=(guard-1)*.18f;
  int f=IdealPastelHueProof.family(c);if(f==5||f==6||f==3)transfer(m,o,2,l>155?1:0,a);
  if(f==8||f==4&&b>=g){float rm=m[o+5]*a;m[o+5]-=rm;float y=r((l-95)/65f);m[o+2]+=rm*y*yellow;m[o+1]+=rm*y*(1-yellow);m[o]+=rm*(1-y);}
  if(f==1)for(int k=0;k<6;k++)if(k!=1)transfer(m,o,k,1,1);
  if(f==2)for(int k:new int[]{2,3,5})transfer(m,o,k,l>155?1:0,a);
  if(l>180&&f==8)transfer(m,o,4,1,a);
 }
 if(l>180)transfer(m,o,0,1,.9f);
 }
 private static byte[] coverage(int[]p,byte[]base,float sat,float cw,float shift,float boost,int cut,int guard,boolean fs,int neutral,float yellow){int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],d=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]taps=fs?Render.kernels[0]:new int[]{1,0,2,-1,1,1,0,1,1};float div=fs?16:4;
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){int i=y*w+x,c=p[i],l=Quality.luma(c),z=(x+1)*6,slot=c*0x9e3779b9>>>18,o=slot*6;
 if(l<=cut||(l<235&&Cartoon.spread(c>>16&255,c>>8&255,c&255)<=neutral)){IdealMoonlitCoverage.put(raw,i,Vision.ink(base,i));continue;}
 if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;weights(c,sat,cw,shift,boost,guard,memo,o,d,yellow);}
 float t=0;int anchor=0;for(int k=0;k<6;k++){float f=memo[o+k],v=row[z+k];if(f<=.00001f){t+=v;v=0;}err[k]=f+v;if(f>memo[o+anchor])anchor=k;}err[anchor]+=t;
 float best=-Float.MAX_VALUE;int pick=anchor;for(int k=0;k<6;k++){if(memo[o+k]<=.00001f)continue;float score=err[k]+.025f*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(score>best){best=score;pick=k;}}err[pick]-=1;
 for(int q=0;q<taps.length;q+=3){int dx=dir*taps[q],dy=taps[q+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float f=taps[q+2]/div;float[]dest=dy==0?row:next;for(int k=0;k<6;k++)dest[z+dx*6+k]+=err[k]*f;}
 IdealMoonlitCoverage.put(raw,i,pick);
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}
 return raw;}

 private static float loss(float y,float u,float v,float ty,float tu,float tv,float cw){float a=y-ty,b=u-tu,c=v-tv;return a*a+cw*(b*b+c*c);}
 private static byte[] repair(int[]p,byte[]out,int step,float budget,float cw,float keep,int variant){int w=FrameTools.width(p),h=p.length/w;float[]Y=IdealMixedInk.Y,U=IdealMixedInk.U,V=IdealMixedInk.V;byte[]a=out.clone();
 for(int by=0;by<h;by+=step){FrameTools.checkpoint(by);for(int bx=0;bx<w;bx+=step){int x1=Math.min(w,bx+step),y1=Math.min(h,by+step),n=(x1-bx)*(y1-by);float sy=0,su=0,sv=0,dy=0,du=0,dv=0;int mn=255,mx=0,eligible=0;
 for(int y=by;y<y1;y++)for(int x=bx;x<x1;x++){int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(a,i);sy+=l;su+=r-g;sv+=b-g;dy+=Y[k];du+=U[k];dv+=V[k];mn=Math.min(mn,l);mx=Math.max(mx,l);if(l>=64&&l<108&&r-b>10&&g-b>3&&k==4)eligible++;}
 if(eligible==0||mx-mn>35)continue;float ty=dy+keep*(Math.max(sy,48*n)-dy),tu=du+keep*(su-du),tv=dv+keep*(sv-dv);
 for(int yy=by;yy<y1;yy++)for(int xx=bx;xx<x1;xx++){int x=(yy%2==0?xx:x1-1-(xx-bx)),i=yy*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(a,i);if(l<64||l>=108||r-b<=10||g-b<=3||old!=4)continue;
 float best=loss(dy,du,dv,ty,tu,tv,cw)+budget*n;int pick=old;
 for(int k:new int[]{0,3,2}){if(k==2&&(variant==0||l<95||r-g<7||g-b<12))continue;if(k==3&&variant==2&&r<g+2)continue;float q=loss(dy+Y[k]-Y[old],du+U[k]-U[old],dv+V[k]-V[old],ty,tu,tv,cw);if(q<best){best=q;pick=k;}}
 if(pick!=old){dy+=Y[pick]-Y[old];du+=U[pick]-U[old];dv+=V[pick]-V[old];IdealMoonlitCoverage.put(a,i,pick);}
 }
 }}return a;}

 static byte[] raster(int[]source,byte[]baseline){
  byte[]trial=coverage(source,baseline,.85f,.35f,4,0,112,3,false,12,.6f);
  return repair(source,trial,6,0,.35f,.5f,1);
 }
 static boolean improved(int[]source,byte[]baseline,byte[]candidate){
  if(Arrays.equals(baseline,candidate))return false;
  IdealProofContext proof=new IdealProofContext(source,baseline,candidate);
  return IdealSaturatedBlueBudget.noNewArtifacts(proof)
    &&IdealNightFloor.rejection(source,baseline,candidate)==null
    &&IdealPastelHueProof.rejection(proof)==null
    &&IdealMixedInkProof.rejection(proof)==null;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  byte[]candidate=raster(source,baseline);
  if(!improved(source,baseline,candidate))return baseline;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
