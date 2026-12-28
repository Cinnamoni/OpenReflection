// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Mixed warm illumination on violet cloth: redistribute physically
 * reachable shadow pigments, remove incompatible blue/green in source
 * blush tones, and retain the old rendering when any material proof fails. */
final class IdealVioletWarmLight{
 private IdealVioletWarmLight(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=25*n&&100L*s.dark<=65*n&&100L*s.violet>=25*n&&100L*s.violet<=65*n
   &&100L*s.rose>=10*n&&100L*s.muted>=30*n&&100L*s.blue>=15*n&&100L*s.green<=8*n
   &&100L*s.gold<=25*n&&100L*s.cyan<=12*n&&100L*s.bright>=5*n&&100L*s.bright<=35*n;
 }
 static float r(float a){return IdealCyanMaterial.ramp(a);}
 static byte[] field(int[]p,byte[]base){
  final float sat=.65f,lift=.35f,green=.75f,strength=1f;final int cut=95,mode=0;final boolean violetOnly=false;
  int w=FrameTools.width(p),h=p.length/w;byte[]out=base.clone();float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],q=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];int[]taps=mode==0?new int[]{1,0,2,-1,1,1,0,1,1}:Render.kernels[0];float div=mode==0?4:16;
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,c=p[i],rr=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i),z=(x+1)*6,slot=c*0x9e3779b9>>>18,o=slot*6;
   float violet=r((b-g-3)/15f)*r((rr-g+4)/14f),cool=r((b-rr+4)/15f)*r((b-g+6)/18f);
   float f=strength*r((cut-l)/25f)*(violetOnly?violet*r((l-28)/20f):(.3f+.7f*Math.max(violet,cool)));if(old==1&&l<64)f=1;
   if(f<=.001f){Arrays.fill(row,z,z+6,0);continue;}
   if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;
    float tgt=48+(cut-48)*(float)Math.pow(l/(float)cut,.9f),t=l+lift*Math.max(0,tgt-l),s=1+.35f*Math.max(violet,cool);
    int adj=Ultra.rgb(Render.clip(Math.round(t+(rr-l)*s)),Render.clip(Math.round(t+(g-l)*s)),Render.clip(Math.round(t+(b-l)*s)));
    IdealDaylightCoverage.darkWeights(adj,sat,.5f,memo,o);
    float rm=memo[o+5]*green*Math.max(violet,.6f*cool);memo[o+5]-=rm;float red=r((rr-b+8)/22f)*violet;memo[o+3]+=rm*.65f*red;memo[o+4]+=rm*.65f*(1-red);memo[o]+=rm*.35f;
    memo[o]+=memo[o+1];memo[o+1]=0;
   }
   float ex=0;int anchor=0;for(int j=0;j<6;j++){q[j]=f*memo[o+j]+(j==old?1-f:0);if(l<64&&j==1){q[0]+=q[j];q[j]=0;}}
   for(int j=0;j<6;j++){float v=row[z+j];if(q[j]<=.00001f){ex+=v;v=0;}err[j]=q[j]+v;if(q[j]>q[anchor])anchor=j;}
   err[anchor]+=ex;int pick=anchor;float best=-Float.MAX_VALUE;for(int j=0;j<6;j++)if(q[j]>.00001f){float score=err[j]+.035f*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(score>best){best=score;pick=j;}}
   err[pick]-=1;IdealMoonlitCoverage.put(out,i,pick);
   for(int j=0;j<taps.length;j+=3){int dx=taps[j]*dir,dy=taps[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=taps[j+2]/div;float[]d=dy==0?row:next;for(int k=0;k<6;k++)d[z+dx*6+k]+=sc*err[k];}
  }float[]t=row;row=next;next=t;Arrays.fill(next,0);}return out;
 }

 static byte[] blush(int[]p,byte[]base){
  final int mode=0,low=105;final float strength=1f;
  int w=FrameTools.width(p),h=p.length/w;byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c),old=Vision.ink(base,i),ink=old;
   float skin=r((R-G-5)/10f)*r((G-B+5)/12f)*r((50-R+G)/12f)*r((38-G+B)/12f)*r((l-low)/25f)*r((236-l)/20f);
   float gold=r((R-B-9)/18f)*r((G-B-8)/14f)*r((l-low)/26f)*r((242-l)/20f);
   float pink=r((R-G-5)/12f)*r((B-G+8)/14f)*r((R-B+6)/18f)*r((l-low)/25f);
   float m=mode<3?skin:Math.max(skin,gold*.6f);
   if(old!=4&&old!=5||m<=.001f)continue;
   float rank=(IdealMintGrain.blueNoiseThreshold(x+17,y+31)+1)*.5f;
   if(rank>=strength*m)continue;
   float red=mode%3==0?1:mode%3==1?.55f+.45f*pink:.25f+.65f*pink;
   float d=(IdealMintGrain.blueNoiseThreshold(x+31,y+71)+1)*.5f;
   if(mode>=3&&gold>skin&&G-B>R-G+5)ink=d<.72f?2:0;
   else ink=d<red?3:d<red+.10f?1:0;
   if(l>185&&ink==0)ink=3;
   IdealMoonlitCoverage.put(a,i,ink);
  }}return a;
 }
 static byte[] guard(int[]p,byte[]base,byte[]a){
  final int mode=1;
  int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),old=Vision.ink(base,i),now=Vision.ink(a,i);
   boolean cd=l<108&&b>=r-3&&g>=r-5,blue=l>=108&&b-r>10&&b-g>4,neutral=Cartoon.spread(r,g,b)<=18&&l>=108&&l<235;
   if(old==now)continue;
   if((cd||blue||neutral)&&(now==3||now==2||now==5)){IdealMoonlitCoverage.put(a,i,mode==0?old:now==3?4:old);continue;}
   if(l<105&&now==1||l>235&&old==1)IdealMoonlitCoverage.put(a,i,old);
  }
  return a;
 }

 static byte[] render(int[]p,byte[]base){return guard(p,base,blush(p,field(p,base)));}
 static boolean improved(int[]p,byte[]base,byte[]a){
  if(Arrays.equals(base,a))return false;IdealProofContext proof=new IdealProofContext(p,base,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,base,a)!=null
     ||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null
     ||!IdealVioletShadowField.structurePreserved(p,base,a)||!IdealWarmMaterialBuffer.safe(p,base,a))return false;
  int w=FrameTools.width(p),h=p.length/w;return IdealLuminousGlass.glints(p,a,w,h)>=IdealLuminousGlass.glints(p,base,w,h);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){int[]p=pixels.clone();byte[]base=parent.render(pixels),a=render(p,base);if(!improved(p,base,a))return base;for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];return a;}
}
