// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Opposing warm lantern and cool night material illumination. Target the
 * source hue rather than the quantized error when choosing compatible ink;
 * keep physically meaningful shadow contrast and luminous detail through
 * independent material, spot and glint proofs. */
final class IdealLanternRadiance {
 private IdealLanternRadiance(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=25*n&&100L*s.dark<=70*n&&100L*s.deep>=4*n&&100L*s.deep<=35*n
    &&100L*s.bright>=1*n&&100L*s.bright<=25*n&&100L*s.red>=20*n&&100L*s.red<=65*n
    &&100L*s.gold>=8*n&&100L*s.gold<=38*n&&100L*s.blue>=3*n&&100L*s.blue<=40*n
    &&100L*s.green<=8*n&&100L*s.warmDark>=8*n&&100L*s.warmDark<=45*n
    &&100L*s.muted>=15*n&&100L*s.muted<=75*n&&100L*s.skin<=12*n;
 }
 static float ramp(float x){return IdealLanternGold.ramp(x);}
 static byte[] raster(int[]p,Panel ideal){
 final float skinPen=50000,warmPen=15000,skinTarget=0,extra=.7f,compact=.65f,jitter=.24f;
 final float goldS=.14f,redPen=60000,yellowPen=260000,violetS=0,whitePen=100000,greenPen=5000,blueS=1,liftS=10,roseS=.25f,warmS=.1f;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
 final int rad=Math.max(2,Math.round(w*8/1200f)),size=16384,stride=11;
 int[] keys=new int[size],targets=new int[size];boolean[] valid=new boolean[size];float[] values=new float[size*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t;
 int hash=c*0x9e3779b9;hash^=hash>>>16;int at=hash&(size-1),off=at*stride;
 float gold,cool,warm,skin,wj,localA,localB,jitA,jitB,first,whiteCost;
 // Source-referred target memo only; no pixel history or quantized choices.
 if(valid[at]&&keys[at]==c){t=targets[at];gold=values[off];cool=values[off+1];warm=values[off+2];skin=values[off+3];wj=values[off+4];localA=values[off+5];localB=values[off+6];jitA=values[off+7];jitB=values[off+8];first=values[off+9];whiteCost=values[off+10];}
 else {
 t=ideal.mapped(IdealLight.target(c));
 gold=ramp((g-b-8)/27f)*ramp((r-g-3)/15f)*ramp((120-(r-g))/48f)*ramp((yy-65)/45f)*ramp((254-yy)/25f);
 float water=ramp((g-r-4)/20f)*ramp((b-r-4)/22f)*ramp((b-g+18)/24f)*ramp((yy-35)/35f)*ramp((230-yy)/35f);
 float f=goldS*gold,f2=.16f*water;int u=t>>8&255,v=t&255;
 float lift=liftS*ramp((yy-8)/22f)*ramp((100-yy)/35f);
 t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+lift+8*(gold+water))),Render.clip(Math.round(u+(pal[2][1]-u)*f+(pal[4][1]-u)*f2)),Render.clip(Math.round(v+(pal[2][2]-v)*f+(pal[4][2]-v)*f2)));
 float blueMask=IdealLight.duskBlueMask(c)*ramp((150-yy)/45f)*blueS;if(blueMask>0)t=IdealLight.duskBlueTarget(t,c,pal,blueMask,10f);
 float rose=IdealLight.rainRoseMask(c)*roseS;if(rose>0)t=IdealLight.rainRoseTarget(t,c,pal,rose);float wt=IdealLight.rainWarmMask(c)*warmS;if(wt>0)t=IdealLight.rainWarmTarget(t,c,pal,wt,4);
 float violet=IdealBrightMixed.festivalVioletMask(c)*violetS;
 if(violet>0)t=IdealPrismaticMaterial.lavenderTarget(t,c,pal,violet,.08f);
 cool=ramp((b-r+3)/15f)*ramp((g-r+5)/11f)*ramp((130-yy)/30f);warm=ramp((r-b-7)/18f)*ramp((g-b-2)/16f)*ramp((125-yy)/35f);skin=IdealWarmToneInk.mask(c);float wide=ramp((r-g-4)/9f)*ramp((53-r+g)/12f)*ramp((g-b+6)/9f)*ramp((45-g+b)/12f)*ramp((yy-90)/28f)*ramp((246-yy)/22f);skin=Math.max(skin,extra*wide);if(skinTarget>0)t=IdealWarmToneInk.target(t,c,pal,skin*skinTarget);
 wj=ramp((r-b+4)/25f);localA=ramp((b-r+12)/25f);localB=ramp((142-yy)/48f);jitA=ramp((yy-12)/25f);jitB=ramp((248-yy)/25f);first=1-.22f*ramp((95-yy)/50f);whiteCost=whitePen*ramp((114-yy)/30f);
 keys[at]=c;targets[at]=t;valid[at]=true;values[off]=gold;values[off+1]=cool;values[off+2]=warm;values[off+3]=skin;values[off+4]=wj;values[off+5]=localA;values[off+6]=localB;values[off+7]=jitA;values[off+8]=jitB;values[off+9]=first;values[off+10]=whiteCost;
 }
 int g1=x>0&&x<w-1?Cartoon.distance(p[i-1],p[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(p[i-w],p[i+w]):0;
 int lg=255;if(localA>0&&localB>0&&x>=rad&&x<w-rad&&y>=rad&&y<h-rad)lg=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
 float flat=ramp((65-Math.max(g1,g2))/55f),local=ramp((24-lg)/20f)*localA*localB,jit=jitter*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*jitA*jitB;
 for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));float pigment=pal[4][k]+wj*(pal[3][k]-pal[4][k]);pigment+=gold*(pal[2][k]-pigment);float axis=yy<115?pigment-pal[0][k]:pal[1][k]-pigment;rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*axis));key=key<<6|((int)rgb[k]>>2);}
 int ink=ideal.choose(key);float least=Float.MAX_VALUE;
 if((ink==1&&yy<125)||(cool>0&&(ink==2||ink==3||ink==5))||((warm>0||skin>0)&&(ink==4||ink==5))){int pick=ink;for(int k=0;k<6;k++){if(k==1&&yy<68)continue;
 float cost=IdealCoolShadowInk.distance(rgb,pal[k])+cool*(k==2?yellowPen:k==3?redPen:k==5?greenPen:0)+warm*(k==4?warmPen:k==5?warmPen*.7f:0)+skin*(k==4?skinPen:k==5?skinPen*1.5f:k==0?skinPen*.06f:0)+(k==1?whiteCost:0);
 if(cost<least){least=cost;pick=k;}}ink=pick;}
 raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));float m=compact*flat;
 for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-m);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1);}
 if(m>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*m;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1);}
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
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
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels),candidate=raster(source.clone(),Skipper.ideal());
  if(!improved(source,baseline,candidate))return baseline;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
