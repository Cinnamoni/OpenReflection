// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Muted cyan/blue watercolor with genuine green materials: retain local
 * texture and light glints while restoring a source-opponent shadow mix. */
final class IdealCoolWatercolorCoverage{
 private IdealCoolWatercolorCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=20*n&&100L*s.bright<=70*n&&100L*s.cyan>=25*n
    &&100L*s.blue>=10*n&&100L*s.blue<=60*n&&100L*s.dark>=2*n&&100L*s.dark<=30*n
    &&100L*s.green>=1*n&&100L*s.green<=25*n&&100L*s.muted>=45*n
    &&100L*s.red<=8*n&&100L*s.gold<=8*n&&100L*s.skin<=8*n;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] raster(int[]p,Panel ideal){
 final float liftS=6,maskS=.7f,retain=.12f,blueS=.25f,compact=.2f,penalty=0;
 final float goldS=.1f,warmPen=4000,preserve=.6f,leafRay=.2f,warmGreen=2500;
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);
 int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
 // Exact source-colour memo only; error feedback, texture and ink choice are spatial.
 final int size=16384,stride=6;int[]keys=new int[size],targets=new int[size];boolean[]valid=new boolean[size];float[]masks=new float[size*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,z=(x+1)*3,c=p[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0;
 int hash=c*0x9e3779b9;hash^=hash>>>16;int at=hash&(size-1),off=at*stride,t;
 float m,f,lift,wrongGreen,trueLeaf,warm;
 if(valid[at]&&keys[at]==c){t=targets[at];m=masks[off];f=masks[off+1];lift=masks[off+2];wrongGreen=masks[off+3];trueLeaf=masks[off+4];warm=masks[off+5];}
 else{
 float keepGreen=ramp((g-r-3)/15f)*ramp((g-b-1)/16f);
 m=maskS*IdealShadow.coolNightMask(c)*(1-preserve*keepGreen);f=ramp((95-yy)/50f);
 lift=liftS*ramp((yy-8)/22f)*ramp((100-yy)/35f);
 t=IdealShadow.warmBeamTarget(ideal.mapped(IdealLight.target(c)),c,pal,m);
 float blue=blueS*ramp((b-r-5)/19f)*ramp((b-g-2)/14f)*ramp((yy-10)/20f)*ramp((140-yy)/45f);
 if(blue>0)t=IdealShadow.blueTwilightTarget(t,c,pal,blue);
 float lg=leafRay*keepGreen*ramp((yy-32)/30f)*ramp((140-yy)/45f);
 if(lg>0){
 // Source opponent hue projected onto the Ideal spectral black/green plus yellow or blue ray.
 float u=g-r,v=g-b,q=0;int otherInk=2;
 if(48*v>=40*u)q=Math.max(0,Math.min(.65f,(48*v-40*u)/Math.max(1,88*u+80*v)));
 else{otherInk=4;q=Math.max(0,Math.min(.65f,(40*u-48*v)/Math.max(1,80*u-24*v)));}
 float U=48+(otherInk==2?-80:-24)*q,V=40+(otherInk==2?88:-80)*q;
 float a=Math.max(0,Math.min(1,Math.max(u,v)/Math.max(1,Math.max(U,V))));
 int result=t&0xff000000;for(int k=0;k<3;k++){int val=t>>(16-8*k)&255;float target=pal[0][k]+a*((1-q)*pal[5][k]+q*pal[otherInk][k]-pal[0][k]);result|=Render.clip(Math.round(val+(target-val)*lg*(k==0?.1f:1)))<<(16-8*k);}t=result;
 }
 float gold=goldS*IdealShadow.warmBeamGoldMask(c);
 if(gold>0){int out=0;for(int k=0;k<3;k++){int v=t>>(16-8*k)&255;out=out<<8|Render.clip(Math.round(v+(pal[2][k]-v)*gold*(k==0?.1f:1)));}t=out|0xff000000;}
 lift*=1-.6f*blue;
 wrongGreen=ramp((b-r-4)/18f)*ramp((b-g+2)/13f)*ramp((130-yy)/40f);
 trueLeaf=ramp((g-r-5)/20f)*ramp((g-b-3)/20f)*ramp((130-yy)/45f);
 warm=ramp((r-b-6)/19f)*ramp((g-b-2)/15f)*ramp((125-yy)/40f);
 keys[at]=c;targets[at]=t;valid[at]=true;masks[off]=m;masks[off+1]=f;masks[off+2]=lift;masks[off+3]=wrongGreen;masks[off+4]=trueLeaf;masks[off+5]=warm;
 }
 for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[z+k]+(k==0?lift:0)));key=key<<6|((int)rgb[k]>>2);}
 int ink=IdealShadow.protectCoolNight(ideal.choose(key),c,rgb,pal,m);
 ink=IdealTone.protectWhite(ink,yy,rgb,pal,16);
 if((wrongGreen>0&&(ink==5||ink==2))||(trueLeaf>0&&(ink==3||ink==4))||(warm>0&&(ink==4||ink==5))){
 float best=Float.MAX_VALUE;int pick=ink;for(int k=0;k<6;k++){if(k==1&&yy<68)continue;float cost=IdealCoolShadowInk.distance(rgb,pal[k])+warm*(k==4?warmPen:k==5?warmGreen:0)+wrongGreen*(k==2?penalty:k==5?penalty*.3f:0)+(k==1?27000*m*ramp((125-yy)/35f):0);if(cost<best){best=cost;pick=k;}}
 ink=pick;}
 raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
 int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
 float cf=compact*ramp((45-gap)/40f),first=1-retain*f,other=(1-.08f*f)*(1-.12f*m);
 for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-cf);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[z+dx*3+k]+=(rgb[k]-pal[ink][k])*sc*(k==0?first:other);}
 if(cf>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*cf;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[z+dx*3+k]+=(rgb[k]-pal[ink][k])*sc*(k==0?first:other);}
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;}
 static boolean improved(int[]source,byte[]base,byte[]candidate){
  if(Arrays.equals(base,candidate))return false;
  IdealProofContext proof=new IdealProofContext(source,base,candidate);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof))return false;
  if(IdealNightFloor.rejection(source,base,candidate)!=null||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null)return false;
  int w=FrameTools.width(source),h=source.length/w,b=IdealLuminousGlass.glints(source,base,w,h),a=IdealLuminousGlass.glints(source,candidate,w,h);
  return b-a<=Math.max(10,100*source.length/1920000f)+.015f*b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels);
  byte[]candidate=raster(source.clone(),Skipper.ideal());
  if(!improved(source,base,candidate))return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
