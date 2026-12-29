// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** High-key rose, blue and warm-shadow illustration. Diffuse measured
 * six-ink coverage, then retain parent material where the donor's
 * whole-family hue or shadow proof fails. Reject any remaining
 * artifact, local structure or material regression. */
final class IdealSpringLightCoverage{
 private IdealSpringLightCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=30*n&&100L*s.bright<=70*n&&100L*s.dark>=5*n&&100L*s.dark<=25*n
    &&100L*s.blue>=15*n&&100L*s.blue<=50*n&&100L*s.violet>=5*n&&100L*s.violet<=30*n
    &&100L*s.rose>=10*n&&100L*s.rose<=40*n&&100L*s.green<=8*n&&100L*s.red>=10*n&&100L*s.skin<=25*n;
 }
 static float r(float x){return IdealCyanMaterial.ramp(x);}
 static void move(float[]m,int o,int from,int to,float q){float v=m[o+from]*r(q);m[o+from]-=v;m[o+to]+=v;}
 private static void weights(int c,float[]m,int o,float[]d,float[]dark){
  final float saturation=.85f,violetSat=.15f,skinGuard=.6f,paper=.35f,shadow=1f,cyanHue=8f;
  int R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c),f=IdealPastelHueProof.family(c);
  float violet=r((R-G+2)/14f)*r((B-G-2)/18f)*r((l-80)/30f);
  float cyan=r((G-R-4)/16f)*r((B-R-4)/16f)*r((50-Math.abs(G-B))/16f);
  int mod=c;
  if(cyan>0&&cyanHue!=0){int bb=Math.max(0,Math.min(255,Math.round(B+cyanHue*cyan)));mod=(c&0xffffff00)|bb;}
  IdealMixedInk.weightsWarmDaylight(mod,saturation+violetSat*violet,m,o,d);
  if(l<112){float blend=shadow*(1-r((l-90)/22f));IdealDaylightCoverage.darkWeights(c,.8f,.35f,dark,0);for(int k=0;k<6;k++)m[o+k]+=blend*(dark[k]-m[o+k]);}
  float cool=r((B-R+5)/16f)*r((B-G+2)/15f);
  float warm=r((R-G-5)/10f)*r((55-R+G)/16f)*r((G-B+5)/10f)*r((43-G+B)/18f)*r((l-93)/22f)*r((236-l)/20f);
  float n=r((18-Cartoon.spread(R,G,B))/14f);
  // Protect skin, neutral paper, and dark cool material before error propagation.
  float rm=m[o+4]*skinGuard*warm;m[o+4]-=rm;m[o+3]+=rm*.7f;m[o+1]+=rm*.3f;
  rm=m[o+5]*Math.max(warm*skinGuard,.85f*violet);m[o+5]-=rm;m[o+3]+=rm*warm;m[o+4]+=rm*(1-warm)*violet;m[o]+=rm*(1-warm)*(1-violet);
  rm=m[o+2]*Math.max(cool,r((B-R+3)/12f)*cyan);m[o+2]-=rm;float white=r((l-95)/95f);m[o+1]+=rm*white;m[o+4]+=rm*(1-white);
  rm=m[o+5]*cool*.7f*(1-cyan);m[o+5]-=rm;m[o+4]+=rm;
  rm=m[o+3]*cool*(1-violet)*r((R-G<2?1:0));m[o+3]-=rm;m[o+4]+=rm*.6f;m[o]+=rm*.4f;
  rm=m[o+1]*(l<64?1:l<105?.85f*r((105-l)/18f)+.15f*cool:0);m[o+1]-=rm;m[o]+=rm;
  rm=m[o]*paper*r((l-165)/35f);m[o]-=rm;m[o+1]+=rm;
  if(l>=232&&n>.9f){for(int k=0;k<6;k++)if(k!=1)move(m,o,k,1,n);}
 }
 private static byte[] render(int[]p){
  final float jitter=.035f;
  int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[(p.length+1)/2];float[]row=new float[(w+2)*6],next=row.clone(),err=new float[6],memo=new float[16384*6],d=new float[6],dark=new float[6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]taps={1,0,2,-1,1,1,0,1,1};final float div=4;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,c=p[i],z=(x+1)*6,sl=c*0x9e3779b9>>>18,o=sl*6;
   if(!valid[sl]||keys[sl]!=c){valid[sl]=true;keys[sl]=c;weights(c,memo,o,d,dark);}
   float residual=0;int anchor=0;for(int k=0;k<6;k++){float f=memo[o+k],v0=row[z+k];if(f<=.00001f){residual+=v0;v0=0;}err[k]=f+v0;if(f>memo[o+anchor])anchor=k;}
   err[anchor]+=residual;float best=-Float.MAX_VALUE;int pick=anchor;
   for(int k=0;k<6;k++){if(memo[o+k]<=.00001f)continue;float score=err[k]+jitter*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(score>best){best=score;pick=k;}}
   err[pick]-=1;IdealMoonlitCoverage.put(raw,i,pick);
   for(int j=0;j<taps.length;j+=3){int dx=dir*taps[j],dy=taps[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float q=taps[j+2]/div;float[]dest=dy==0?row:next;for(int k=0;k<6;k++)dest[z+dx*6+k]+=err[k]*q;}
  }float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);}
  return raw;
 }
 static byte[] repair(int[]p,byte[]b,byte[]d){
  final int rad=1;final float tol=.8f;
  boolean[]m=IdealGoldRoseCoverage.bad(IdealMixedInkProof.material(p,b),IdealMixedInkProof.material(p,d),true,p.length,tol);
  boolean[]n=IdealGoldRoseCoverage.bad(IdealPastelHueProof.material(p,b),IdealPastelHueProof.material(p,d),false,p.length,tol);
  boolean shade=IdealNightFloor.rejection(p,b,d)!=null;int w=FrameTools.width(p),h=p.length/w,s=w+1;int[]bad=new int[s*(h+1)];
  byte[]a=d.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int sum=0;for(int x=0;x<w;x++){
   int c=p[y*w+x],f=IdealMixedInkProof.family(c),pf=IdealPastelHueProof.family(c),l=Quality.luma(c);
   if(m[f]||n[pf]||shade&&l<110)sum++;
   bad[(y+1)*s+x+1]=bad[y*s+x+1]+sum;
  }}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),old=Vision.ink(b,i),now=Vision.ink(d,i);
   if(old==now)continue;
   int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1),nb=bad[y1*s+x1]-bad[y1*s+x0]-bad[y0*s+x1]+bad[y0*s+x0];
   boolean keep=nb>0&&nb*3>=(x1-x0)*(y1-y0);
   if(keep)IdealMoonlitCoverage.put(a,i,old);
  }}return a;
 }
 static byte[] candidate(int[]p,byte[]base){return repair(p,base,render(p));}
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
 static byte[] choose(int[]p,byte[]base){
  byte[]a=candidate(p,base);
  if(improved(p,base,a))return a;
  // Warm-material correction is a second independent source-based
  // route when the full daylight donor cannot preserve local hues.
  a=repair(p,base,IdealWarmMaterialBuffer.render(p,base));
  return improved(p,base,a)?a:base;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]p=pixels.clone();byte[]base=parent.render(pixels),a=choose(p,base);
  if(a==base)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
