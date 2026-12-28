// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Fine-grained red/gold illumination: project warm source chroma through
 * the physical six-pigment mix, then diffuse continuous spectral targets.
 * Retain the established Ember renderer whenever independent material,
 * shadow, glint or pigment proofs reject the trial. */
final class IdealEmberWarmTarget{
 private IdealEmberWarmTarget(){}
 // Broad source-statistics envelope; apply the established Ember
 // texture/colour classifier before rendering the additional trial.
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=8*n&&100L*s.dark<=30*n&&100L*s.bright>=8*n&&100L*s.bright<=40*n
   &&100L*s.muted>=12*n&&100L*s.muted<=40*n&&100L*s.red>=45*n&&100L*s.gold>=24*n&&100L*s.skin>=10*n
   &&100L*s.green<=4*n&&100L*s.cyan<=4*n&&100L*s.blue<=7*n;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static float goldMask(int c){int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;return ramp((g-b-8)/27f)*ramp((r-g-3)/15f)*ramp((120-(r-g))/48f)*ramp((yy-65)/45f)*ramp((254-yy)/25f);}
 static float redMask(int c){int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;return ramp((r-g-22)/30f)*ramp((r-b-25)/35f)*ramp((24-g+b)/20f)*ramp((yy-25)/30f)*ramp((240-yy)/40f);}
 static byte[] raster(int[]p,Panel ideal){
 final float goldGuard=.5f,skinS=.35f,warmP=120000,compactS=.95f,jitterS=.07f,physical=.55f,saturation=.75f;
 final float goldS=.2f,goldLift=8,darkLift=12,skinLift=1,neutralS=.25f,redS=0,spread=45,whiteP=90000,coolP=90000,heatP=15000,glintS=0,brightLift=0,warmDarkP=50000,nearP=600000,warmDarkS=.15f;
 int w=FrameTools.width(p),h=p.length/w;byte[] raw=new byte[p.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int i=0;i<6;i++)for(int k=0;k<3;k++)pal[i][k]=ideal.component(i,k);
 int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
 // Exact render-local cache for source-only targets and masks. Collisions
 // recompute; neighborhood glints, thresholds and residuals are never cached.
 final int cacheSize=16384,stride=6;
 float[] weights=new float[6],direct=new float[6];
 int[] cacheKeys=new int[cacheSize],cacheTargets=new int[cacheSize];boolean[] cacheValid=new boolean[cacheSize];float[] cacheMasks=new float[cacheSize*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),key=0,t,r=c>>16&255,g=c>>8&255,b=c&255;
  int hash=c*0x9e3779b9;hash^=hash>>>16;int slot=hash&(cacheSize-1),off=slot*stride;
  float gold,skin,red,warmDark,cool,near;
  if(cacheValid[slot]&&cacheKeys[slot]==c){
   t=cacheTargets[slot];gold=cacheMasks[off];skin=cacheMasks[off+1];red=cacheMasks[off+2];warmDark=cacheMasks[off+3];cool=cacheMasks[off+4];near=cacheMasks[off+5];
  }else{
  t=ideal.mapped(IdealLight.target(c));
  gold=goldMask(c);skin=IdealWarmToneInk.mask(c);red=redMask(c);float neutral=IdealNeutralPigment.mask(c),dark=ramp((yy-8)/22f)*ramp((100-yy)/35f);
  float water=ramp((g-r-4)/20f)*ramp((b-r-4)/22f)*ramp((b-g+18)/24f)*ramp((yy-35)/35f)*ramp((230-yy)/35f);
  float skinWide=ramp((r-g-3)/12f)*ramp((57-r+g)/14f)*ramp((g-b+5)/15f)*ramp((43-g+b)/18f)*ramp((yy-90)/25f)*ramp((245-yy)/25f);
  float f=goldS*gold*(1-goldGuard*skinWide),f2=.16f*water,u=t>>8&255,v=t&255;
  t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+darkLift*dark+goldLift*(gold+water))),Render.clip(Math.round(u+(pal[2][1]-u)*f+(pal[4][1]-u)*f2)),Render.clip(Math.round(v+(pal[2][2]-v)*f+(pal[4][2]-v)*f2)));
  if(skinS>0&&skin>0)t=IdealWarmToneInk.target(t,c,pal,skinS*skin);
  if(physical>0){
   float mask=skinWide*ramp((40-g+b)/18f),rose=ramp((r-g-5)/12f)*ramp((b-g+6)/12f)*ramp((r-b+10)/15f)*ramp((yy-92)/25f)*ramp((242-yy)/25f);
   mask=Math.max(mask,rose*.7f);
   if(mask>0){
    IdealMixedInk.weights(c,0,saturation,.5f,72,16,weights,0,direct);
    int z=0;for(int k=0;k<3;k++){float want=0;for(int j=0;j<6;j++)want+=weights[j]*pal[j][k];float orig=t>>(16-8*k)&255;z=z<<8|Render.clip(Math.round(orig+physical*mask*(want-orig)));}t=z|0xff000000;
   }
  }
  if(neutralS>0&&neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutralS*neutral);
  if(redS>0&&red>0)t=IdealCoralPortrait.coralTarget(t,c,pal,red,0,redS);
  warmDark=ramp((r-b-8)/22f)*ramp((g-b-1)/16f)*ramp((118-yy)/35f);
  if(warmDarkS>0&&warmDark>0){float redW=Math.max(0,Math.min(1,(yy-30)/68f)),greenW=ramp((g-b-18)/38f)*.2f;int z=0;for(int k=0;k<3;k++){float a=t>>(16-8*k)&255,d=(1-redW)*pal[0][k]+redW*((1-greenW)*pal[3][k]+greenW*pal[2][k]);z=z<<8|Render.clip(Math.round(a+(d-a)*warmDark*warmDarkS));}t=z|0xff000000;}
  float lift=skinLift*skin+glintS*0f+brightLift*ramp((yy-150)/45f)*ramp((249-yy)/20f);if(lift!=0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+lift)),t>>8&255,t&255);
  cool=ramp((b-r+8)/15f)*ramp((g-r+8)/15f)*ramp((130-yy)/40f);
  near=ramp((b-r+10)/14f)*ramp((g-r+10)/14f)*ramp((138-yy)/28f);
  cacheKeys[slot]=c;cacheTargets[slot]=t;cacheValid[slot]=true;
  cacheMasks[off]=gold;cacheMasks[off+1]=skin;cacheMasks[off+2]=red;cacheMasks[off+3]=warmDark;cacheMasks[off+4]=cool;cacheMasks[off+5]=near;
  }
  float glint=0;if(x>1&&x<w-2&&y>1&&y<h-2){float around=(Quality.luma(p[i-2])+Quality.luma(p[i+2])+Quality.luma(p[i-2*w])+Quality.luma(p[i+2*w]))*.25f;glint=ramp((yy-around-10)/35f)*ramp((yy-90)/45f);}
  int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
  // Smooth-source threshold decorrelation, with original residuals retained.
  float jit=jitterS*IdealMintGrain.blueNoiseThreshold(x,y)*ramp((20-gap)/17f)*ramp((yy-45)/30f)*ramp((250-yy)/28f)*Math.max(Math.max(red,gold),skin);
  int axisPigment=gold>red?2:3;
  for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));pure[k]=rgb[k];rgb[k]=Math.max(0,Math.min(255,rgb[k]+jit*(pal[1][k]-pal[axisPigment][k])));key=key<<6|((int)rgb[k]>>2);}
  int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,pal,4);
  // Joint source-aware costs prevent a white fallback from reintroducing
  // yellow or cool pigments into warm shadow material.
  if(ink==1&&yy<110||((ink==2||ink==3||ink==5)&&cool>0)||((ink==4||ink==5)&&(skin>0||gold>0||red>0||warmDark>0))||((ink==2||ink==3||ink==5)&&near>0)){
   float best=Float.MAX_VALUE;int pick=ink;
   for(int k=0;k<6;k++){if(k==1&&yy<=68)continue;float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==1?whiteP*ramp((110-yy)/32f)*(1-.65f*glint):0)+(k==2?coolP*cool+nearP*near:k==3?coolP*.7f*cool+nearP*.5f*near:k==5?coolP*.6f*cool+nearP*.5f*near:0)+(k==4||k==5?warmP*skin+heatP*Math.max(gold,red)+warmDarkP*warmDark:0);if(d<best){best=d;pick=k;}}ink=pick;
  }
  for(int k=0;k<3;k++)rgb[k]=pure[k];raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
  float blend=Math.min(1,compactS*Math.max(Math.max(gold,red),skin)*ramp((spread-gap)/(spread-5)));
  for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-blend);float[] dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale*(k==0?1-.22f*ramp((95-yy)/50f):1);}
  if(blend>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*blend;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale*(k==0?1-.22f*ramp((95-yy)/50f):1);}
 }float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 return raw;
 }

 static boolean improved(int[]source,byte[]baseline,byte[]candidate){
  if(Arrays.equals(baseline,candidate))return false;
  IdealProofContext proof=new IdealProofContext(source,baseline,candidate);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof))return false;
  if(IdealNightFloor.rejection(source,baseline,candidate)!=null||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null)return false;
  int w=FrameTools.width(source),h=source.length/w,b=IdealLuminousGlass.glints(source,baseline,w,h),a=IdealLuminousGlass.glints(source,candidate,w,h);
  return b-a<=Math.max(10,100*source.length/1920000f)+.015f*b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int w=FrameTools.width(pixels),h=pixels.length/w;
  if(!IdealEmberMaterial.accepts(pixels,w,h))return parent.render(pixels);
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels),candidate=raster(source,Skipper.ideal());
  if(!improved(source,baseline,candidate))return baseline;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
