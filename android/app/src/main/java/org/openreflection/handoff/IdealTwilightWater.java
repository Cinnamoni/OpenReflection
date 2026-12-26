// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Separate source-local deep blue, muted foliage, warm mineral and amber light. */
final class IdealTwilightWater{
 private IdealTwilightWater(){}
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] raster(int[]p,Panel ideal){
 final float blueS=.25f,goldS=.1f,compact=.2f,warmPen=4000,preserve=.6f,leafRay=.2f,warmGreen=2500;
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
 m=.7f*IdealShadow.coolNightMask(c)*(1-preserve*keepGreen);f=ramp((95-yy)/50f);
 lift=12*ramp((yy-8)/22f)*ramp((100-yy)/35f);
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
 if((wrongGreen>0&&ink==5)||(trueLeaf>0&&(ink==3||ink==4))||(warm>0&&(ink==4||ink==5))){
 float best=Float.MAX_VALUE;int pick=ink;for(int k=0;k<6;k++){if(k==1&&yy<68)continue;float cost=IdealCoolShadowInk.distance(rgb,pal[k])+warm*(k==4?warmPen:k==5?warmGreen:0)+(k==1?27000*m*ramp((125-yy)/35f):0);if(cost<best){best=cost;pick=k;}}
 ink=pick;}
 raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
 int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
 float cf=compact*ramp((45-gap)/40f),first=1-.22f*f,other=(1-.08f*f)*(1-.12f*m);
 for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-cf);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[z+dx*3+k]+=(rgb[k]-pal[ink][k])*sc*(k==0?first:other);}
 if(cf>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*cf;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[z+dx*3+k]+=(rgb[k]-pal[ink][k])*sc*(k==0?first:other);}
 }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;}
 static boolean accepts(int[]p,int w,int h){
 int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,green=0,cyan=0,gold=0,warm=0,cool=0,red=0,violet=0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
 int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
 if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
 if(g-r>8&&g-b>12&&l>40)green++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
 if(r-g>7&&g-b>17&&l>100)gold++;if(l<108&&r-b>10&&g-b>3)warm++;
 if(l<100&&b-r>8&&b-g>3)cool++;if(r-g>32&&r-b>35&&l>48)red++;
 if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
 }}
 return n>0&&100L*dark>=25L*n&&100L*dark<=85L*n&&100L*bright<=25L*n&&100L*muted>=27L*n&&100L*muted<75L*n
 &&(100L*green>=3L*n||100L*cool>=15L*n)&&100L*cyan>=5L*n&&100L*gold>=2L*n&&100L*warm>=3L*n&&100L*red>=2L*n&&100L*violet<15L*n;
 }
 static int family(int c){int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
 if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)return 0;
 if(g-r>7&&g-b>7)return l<65?1:2;
 if(r-g>7&&g-b>17&&l>100)return 3;
 if(r-g>12&&r-b>9&&l>35)return 4;
 if(b-r>9&&b-g>4)return l<65?5:6;
 if(g-r>8&&b-r>8)return 7;
 if(l<108&&r-b>10&&g-b>3)return 8;
 if(l>150&&Cartoon.spread(r,g,b)<25)return 9;
 if(Cartoon.spread(r,g,b)<25)return 10;return 11;}
 /** Spatial ink-mixture proof with separate dim-blue/green and illuminated families.
  * Very rare colours use the global speck/glint guard, not an unstable angle
  * measured from one or two blocks. */
 static double[][] material(int[]p,byte[]raw,int w,int h){
 int bins=12,step=Math.max(2,Math.round(w*6/1200f));long[]cnt=new long[bins],chromCnt=new long[bins];double[][]sum=new double[4][bins];int[]m=new int[bins];
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){Arrays.fill(m,0);int n=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
 for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){int i=yy*w+xx,c=p[i],d=Studio.PAPER[Vision.ink(raw,i)];n++;m[family(c)]++;sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;}
 double r=(sr-dr)/(double)n,g=(sg-dg)/(double)n,b=(sb-db)/(double)n,rgb=r*r+g*g+b*b;
 double u=(sr-sg)/(double)n,v=(sb-sg)/(double)n,du=(dr-dg)/(double)n,dv=(db-dg)/(double)n,ch=(u-du)*(u-du)+(v-dv)*(v-dv);
 double mag=Math.hypot(u,v),angle=Math.abs(Math.atan2(v,u)-Math.atan2(dv,du));angle=Math.min(angle,2*Math.PI-angle);if(Math.hypot(du,dv)<1)angle=Math.PI/2;
 for(int j=0;j<bins;j++)if(m[j]*2>=n){cnt[j]+=m[j];sum[0][j]+=m[j]*rgb;if(mag>=20){chromCnt[j]+=m[j];sum[1][j]+=m[j]*angle;sum[2][j]+=m[j]*ch;}}
 }}
 for(int j=0;j<bins;j++){sum[0][j]=cnt[j]==0?0:Math.sqrt(sum[0][j]/cnt[j]);sum[1][j]=chromCnt[j]==0?0:sum[1][j]*180/(Math.PI*chromCnt[j]);sum[2][j]=chromCnt[j]==0?0:Math.sqrt(sum[2][j]/chromCnt[j]);sum[3][j]=cnt[j];}
 return sum;
 }
 static int falseGreen(int[]p,byte[]raw){
 int count=0,w=FrameTools.width(p);for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
 if(Vision.ink(raw,i)==5&&((b-r>8&&b-g>4&&l<160)||(Cartoon.spread(r,g,b)<=18&&l<125)))count++;}return count;
 }
 static byte[] choose(int[]p,byte[]base,byte[]a){
 int w=FrameTools.width(p),h=p.length/w;int[]b=IdealYellowFeedback.artifacts(p,base,w,h),z=IdealYellowFeedback.artifacts(p,a,w,h),wb=IdealWarmDusk.warmSpots(p,base),wa=IdealWarmDusk.warmSpots(p,a);
 int bg=falseGreen(p,base),ag=falseGreen(p,a);
 int old=bg,now=ag;for(int i=0;i<4;i++){if(i!=1){old+=b[i];now+=z[i];}old+=wb[i];now+=wa[i];}int rem=old-now;float unit=p.length/1920000f;
 if(old<Math.max(3,Math.round(300*unit))||rem<.15f*old||z[0]>b[0]*.9f||z[2]>b[2])return base;
 if(ag>bg+Math.max(3,100*unit)||z[1]-b[1]>Math.max(3,150*unit)+.015f*b[1])return base;
 for(int i=2;i<4;i++)if(z[i]-b[i]>Math.max(3,100*unit)+.03f*rem)return base;
 for(int i=0;i<4;i++)if(wa[i]-wb[i]>Math.max(3,100*unit)+.03f*rem)return base;
 ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
 double[]x=ProofScore.autoMetrics(pp,base,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display),y=ProofScore.autoMetrics(pp,a,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
 if(y[0]-x[0]<.2||100*(y[1]-x[1])<.1)return base;
 double[][]before=material(p,base,w,h),after=material(p,a,w,h);
 for(int j=0;j<12;j++){
 if(before[3][j]<Math.max(12,p.length*.001))continue;
 if(after[0][j]>before[0][j]+Math.max(.8,.04*before[0][j]))return base;
 if(after[1][j]>before[1][j]+Math.max(2,.1*before[1][j]))return base;
 boolean hueBetter=before[1][j]>0&&after[1][j]<=before[1][j]*.9;
 double allowance=after[0][j]<=before[0][j]&&hueBetter?.12:.06;
 if(after[2][j]>before[2][j]+Math.max(1.5,allowance*before[2][j]))return base;
 }
 if(Math.abs(z[4]-b[4])>Math.max(10,240*unit)+.10f*b[4]&&after[0][3]>before[0][3]*.985)return base;
 int g0=IdealLuminousGlass.glints(p,base,w,h),g1=IdealLuminousGlass.glints(p,a,w,h);
 if(g0-g1>Math.max(10,100*unit)+.015f*g0)return base;
 return a;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,Panel ideal){
 int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
 if(IdealYellowGrid.data()==null)return baseline;
 int[]trial=source.clone();byte[]alternative=raster(trial,ideal);
 if(choose(source,baseline,alternative)!=alternative)return baseline;
 System.arraycopy(trial,0,pixels,0,pixels.length);return alternative;
 }
}
