// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Canopy tones with mixed yellow-green and cool foliage: solve actual
 * six-pigment coverage while preserving neutral gradients and detail.
 * Only accept a complete candidate that improves independent material
 * and pigment proofs; otherwise return the exact previous renderer. */
final class IdealCanopyCoverage{
 private IdealCanopyCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.green>=35*n&&100L*s.green<=95*n&&100L*s.dark<=35*n
    &&100L*s.bright>=3*n&&100L*s.bright<=50*n&&100L*s.blue<=12*n&&100L*s.red<=12*n
    &&100L*s.muted<=55*n&&100L*s.gold>=1*n&&100L*s.skin<=12*n&&100L*s.warmDark>=10*n;
 }
 static float r(float x){return IdealCyanMaterial.ramp(x);}
 static void weights(int c,float cyanSat,float cyanHue,float paper,float floor,float guard,float yfrac,float sat,float shadow,float[]m,int o,float[]direct,float[]dark){
  int cc=c;
  int cr=c>>16&255,cg=c>>8&255,cb=c&255,cl=Quality.luma(c);
  float cm=r((cg-cr-5)/14f)*r((cb-cr-5)/14f)*r((55-Math.abs(cb-cg))/15f)*r((cl-85)/25f);
  float satC=1+cyanSat*cm;
  if(cm>0){int rr=Math.max(0,Math.min(255,Math.round(cl+(cr-cl)*satC))),gg=Math.max(0,Math.min(255,Math.round(cl+(cg-cl)*satC-cyanHue*cm*.25f))),bb=Math.max(0,Math.min(255,Math.round(cl+(cb-cl)*satC+cyanHue*cm)));cc=(c&0xff000000)|(rr<<16)|(gg<<8)|bb;}
  IdealGoldRoseCoverage.weight(cc,.4f,-4,paper,.5f,shadow,.35f,sat,.2f,m,o,direct,dark);
  int f=IdealPastelHueProof.family(c),R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c);
  if(l<105){float a=m[o+1]*floor*r((105-l)/15f);m[o+1]-=a;m[o]+=a;}
  if(f==8||(f==4&&B>=G)){
   float rm=m[o+5]*guard;m[o+5]-=rm;
   float q=yfrac*r((l-80)/75f);m[o+2]+=rm*q;
   float left=rm*(1-q);float white=r((l-120)/85f)*.4f;float red=r((R-G-4)/20f)*.5f;
   m[o+1]+=left*white;m[o+3]+=left*(1-white)*red;m[o]+=left*(1-white)*(1-red);
  }
 }
 static byte[] render(int[]p,float cyanSat,float cyanHue,float paper,float floor,float guard,float yfrac,float sat,float shadow,int kernel,float jitter){
  int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[(p.length+1)/2];float[]row=new float[(w+2)*6],next=row.clone(),err=new float[6],memo=new float[16384*6],d=new float[6],dark=new float[6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]taps=switch(kernel){case 0->new int[]{1,0,2,-1,1,1,0,1,1};case 1->new int[]{1,0,3,-1,1,1,0,1,3,1,1,1};default->new int[]{1,0,3,-1,1,2,0,1,2,1,1,1};};float div=kernel==0?4:8;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,c=p[i],z=(x+1)*6,sl=c*0x9e3779b9>>>18,o=sl*6;
   if(!valid[sl]||keys[sl]!=c){valid[sl]=true;keys[sl]=c;weights(c,cyanSat,cyanHue,paper,floor,guard,yfrac,sat,shadow,memo,o,d,dark);}
   float residual=0;int anchor=0;for(int k=0;k<6;k++){float f=memo[o+k],v=row[z+k];if(f<=.00001f){residual+=v;v=0;}err[k]=f+v;if(f>memo[o+anchor])anchor=k;}
   err[anchor]+=residual;float best=-Float.MAX_VALUE;int pick=anchor;
   for(int k=0;k<6;k++){if(memo[o+k]<=.00001f)continue;float score=err[k]+jitter*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(score>best){best=score;pick=k;}}
   err[pick]-=1;IdealMoonlitCoverage.put(raw,i,pick);
   for(int j=0;j<taps.length;j+=3){int dx=dir*taps[j],dy=taps[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float q=taps[j+2]/div;float[]dest=dy==0?row:next;for(int k=0;k<6;k++)dest[z+dx*6+k]+=err[k]*q;}
  }float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);}
  return raw;
 }
 static byte[] preserveNeutral(int[]p,byte[]b,byte[]a){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*9/1200f));
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){int n=0,neutral=0,lo=255,hi=0,first=-1,same=0;
    for(int yy=y;yy<Math.min(h,y+step);yy++)for(int xx=x;xx<Math.min(w,x+step);xx++){int i=yy*w+xx,c=p[i],R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c),k=Vision.ink(a,i);n++;if(Cartoon.spread(R,G,B)<=25&&l>=45&&l<230)neutral++;lo=Math.min(lo,l);hi=Math.max(hi,l);if(first<0)first=k;if(k==first)same++;}
    if(neutral*4>=n*3&&hi-lo>=10&&same==n)for(int yy=y;yy<Math.min(h,y+step);yy++)for(int xx=x;xx<Math.min(w,x+step);xx++){int i=yy*w+xx;IdealMoonlitCoverage.put(a,i,Vision.ink(b,i));}
  }}return a;
 }

 static byte[] candidate(int[]p,byte[]base){
  return preserveNeutral(p,base,render(p,.5f,-12,0,.4f,.3f,.45f,.03f,.2f,0,0));
 }
 static boolean improved(int[]p,byte[]base,byte[]a){
  if(java.util.Arrays.equals(base,a))return false;
  IdealProofContext proof=new IdealProofContext(p,base,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,base,a)!=null
    ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null)return false;
  boolean[]m=IdealGoldRoseCoverage.bad(IdealMixedInkProof.material(p,base),IdealMixedInkProof.material(p,a),true,p.length,.9f);
  boolean[]n=IdealGoldRoseCoverage.bad(IdealPastelHueProof.material(p,base),IdealPastelHueProof.material(p,a),false,p.length,.9f);
  for(boolean b:m)if(b)return false;for(boolean b:n)if(b)return false;
  int w=FrameTools.width(p),h=p.length/w;
  if(!IdealPastelRegionCoverage.edgeSafe(p,base,a,Math.max(4,Math.round(w*24/1200f)))
    ||!IdealVioletShadowField.structurePreserved(p,base,a)||!IdealWarmMaterialBuffer.safe(p,base,a)
    ||!IdealBlueShadowGradient.structurePreserved(p,base,a)||!IdealGoldRoseCoverage.cobalt(p,base,a))return false;
  int old=IdealLuminousGlass.glints(p,base,w,h),now=IdealLuminousGlass.glints(p,a,w,h);
  return now>=old-Math.max(10,100*p.length/1920000f)-.015f*old;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]base=parent.render(pixels),a=candidate(p,base);
  if(!improved(p,base,a))return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
