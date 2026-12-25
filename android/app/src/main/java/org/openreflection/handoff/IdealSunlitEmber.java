// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** High-key saturated warm illustrations: preserve source-referred red
 * texture, gold illumination and fine skin without opposing cool specks. */
final class IdealSunlitEmber{
 private IdealSunlitEmber(){}
 static boolean accepts(int[]p,int w,int h){
 int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,red=0,gold=0,blue=0,cyan=0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
 int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
 if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
 if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
 if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
 }}
 return n>0&&100L*dark<12L*n&&100L*bright>=18L*n&&100L*red>=55L*n&&100L*gold>=35L*n
 &&100L*muted<22L*n&&100L*blue<8L*n&&100L*cyan<6L*n;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static float goldMask(int c){int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;return ramp((g-b-8)/27f)*ramp((r-g-3)/15f)*ramp((120-(r-g))/48f)*ramp((yy-65)/45f)*ramp((254-yy)/25f);}
 static float redMask(int c){int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;return ramp((r-g-22)/30f)*ramp((r-b-25)/35f)*ramp((24-g+b)/20f)*ramp((yy-25)/30f)*ramp((240-yy)/40f);}
 static byte[] raster(int[]p,Panel ideal){
 final float goldS=.22f,goldLift=8,skinS=.45f,skinLift=3,brightLift=14,compactS=.9f,jitterS=.06f,spread=70,redS=.12f,slope=16,goldDim=12,goldMix=.12f;final int center=140;
 final float darkLift=12,neutralS=.25f,whiteP=90000,coolP=90000,warmP=22000,heatP=15000,glintS=0,warmDarkP=50000,nearP=600000,warmDarkS=.15f; 
 int w=FrameTools.width(p),h=p.length/w;byte[] raw=new byte[p.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int i=0;i<6;i++)for(int k=0;k<3;k++)pal[i][k]=ideal.component(i,k);
 int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
 // Exact render-local cache for source-only targets and masks. Collisions
 // recompute; neighborhood glints, thresholds and residuals are never cached.
 final int cacheSize=16384,stride=6;
 int[] cacheKeys=new int[cacheSize],cacheTargets=new int[cacheSize];boolean[] cacheValid=new boolean[cacheSize];float[] cacheMasks=new float[cacheSize*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
  int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),key=0,t,r=c>>16&255,g=c>>8&255,b=c&255;
  int hash=c*0x9e3779b9;hash^=hash>>>16;int slot=hash&(cacheSize-1),off=slot*stride;
  float gold,skin,red,warmDark,cool,near;
  if(cacheValid[slot]&&cacheKeys[slot]==c){
   t=cacheTargets[slot];gold=cacheMasks[off];skin=cacheMasks[off+1];red=cacheMasks[off+2];warmDark=cacheMasks[off+3];cool=cacheMasks[off+4];near=cacheMasks[off+5];
  }else{
  t=ideal.mapped(IdealLight.target(c));
  gold=goldMask(c);skin=Math.max(IdealWarmToneInk.mask(c),.40f*ramp((r-g-10)/15f)*ramp((70-r+g)/25f)*ramp((g-b+5)/20f)*ramp((55-g+b)/20f)*ramp((yy-100)/45f)*ramp((248-yy)/32f));red=redMask(c);float neutral=IdealNeutralPigment.mask(c),dark=ramp((yy-8)/22f)*ramp((100-yy)/35f);
  float water=ramp((g-r-4)/20f)*ramp((b-r-4)/22f)*ramp((b-g+18)/24f)*ramp((yy-35)/35f)*ramp((230-yy)/35f);
  float f=goldS*gold,f2=.16f*water,u=t>>8&255,v=t&255;
  t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+darkLift*dark+goldLift*(gold+water))),Render.clip(Math.round(u+(pal[2][1]-u)*f+(pal[4][1]-u)*f2)),Render.clip(Math.round(v+(pal[2][2]-v)*f+(pal[4][2]-v)*f2)));
  if(skinS>0&&skin>0)t=IdealWarmToneInk.target(t,c,pal,skinS*skin);
  if(neutralS>0&&neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutralS*neutral);
  if(redS>0&&red>0)t=IdealCoralPortrait.coralTarget(t,c,pal,red,0,redS);
  float tonal=slope*red*Math.max(-1,Math.min(1,(yy-center)/45f));if(tonal!=0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+tonal)),t>>8&255,t&255);
  warmDark=ramp((r-b-8)/22f)*ramp((g-b-1)/16f)*ramp((118-yy)/35f);
  if(warmDarkS>0&&warmDark>0){float redW=Math.max(0,Math.min(1,(yy-30)/68f)),greenW=ramp((g-b-18)/38f)*.2f;int z=0;for(int k=0;k<3;k++){float a=t>>(16-8*k)&255,d=(1-redW)*pal[0][k]+redW*((1-greenW)*pal[3][k]+greenW*pal[2][k]);z=z<<8|Render.clip(Math.round(a+(d-a)*warmDark*warmDarkS));}t=z|0xff000000;}
  float trueGold=gold*ramp((g-b-20)/30f)*ramp((r-g-12)/25f)*(1-.8f*skin);
  if(goldMix>0&&trueGold>0){int L=t>>16&255,z=IdealLight.rainWarmTarget(t,c,pal,trueGold*goldMix,0);t=Ultra.rgb(L,z>>8&255,z&255);}
  float lift=skinLift*skin+glintS*0f+brightLift*ramp((yy-150)/45f)*ramp((249-yy)/20f)-goldDim*trueGold;if(lift!=0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+lift)),t>>8&255,t&255);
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
  float blend=Math.min(1,compactS*Math.max(.55f,Math.max(Math.max(gold,red),skin))*ramp((spread-gap)/(spread-5)));
  for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-blend);float[] dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale*(k==0?1-.22f*ramp((95-yy)/50f):1);}
  if(blend>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*blend;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale*(k==0?1-.22f*ramp((95-yy)/50f):1);}
 }float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
 for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }

 static int family(int c){int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
 if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<245)return 0;
 if(l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38)return 1;
 if(l>100&&g-b>17&&r-g>7)return 2;
 if(r-g>32&&r-b>35&&l>48)return 3;
 if(g-r>8&&g-b>12&&l>40)return 4;
 if(l>185&&Cartoon.spread(r,g,b)<25)return 5;
 return 6;}
 static double[] material(int[]p,byte[]raw,int w,int h){long[]cnt=new long[7];double[]sum=new double[7];int step=Math.max(2,Math.round(w*6/1200f));int[]m=new int[7];
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){Arrays.fill(m,0);int n=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
 for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){int i=yy*w+xx,c=p[i],d=Studio.PAPER[Vision.ink(raw,i)];n++;m[family(c)]++;sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;}
 double a=(sr-dr)/(double)n,b=(sg-dg)/(double)n,c=(sb-db)/(double)n,e=a*a+b*b+c*c;
 for(int j=0;j<7;j++)if(m[j]*2>=n){sum[j]+=m[j]*e;cnt[j]+=m[j];}
 }}for(int j=0;j<7;j++)sum[j]=cnt[j]==0?0:Math.sqrt(sum[j]/cnt[j]);return sum;}

 /** Protect the chroma of substantial source gold material in addition
  * to the luminance-sensitive local RGB proof. */
 static double[] goldChroma(int[]p,byte[]raw,int w,int h){
 long count=0;double sum=0;int step=Math.max(2,Math.round(w*6/1200f));
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
 int n=0,m=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
 for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){
 int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,d=Studio.PAPER[Vision.ink(raw,i)];n++;if(g-b>25&&r-g>7&&r-g<100&&Quality.luma(c)>100)m++;
 sr+=r;sg+=g;sb+=b;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;
 }
 if(m*2<n)continue;double a=(sr-sg-dr+dg)/(double)n,b=(sg-sb-dg+db)/(double)n;sum+=m*(a*a+b*b);count+=m;
 }}
 return new double[]{count,count==0?0:Math.sqrt(sum/count)};
 }
 /** Preserve the whole material family, not just a global score. The
  * alternative is considered only where warm/opponent defects decline. */
 static int burden(int[]a,int[]w){int n=0;for(int i=0;i<4;i++)n+=a[i]+w[i];return n;}
 static byte[] choose(int[]p,byte[]baseline,byte[]alternative){
 int w=FrameTools.width(p),h=p.length/w;int[]b=IdealYellowFeedback.artifacts(p,baseline,w,h),a=IdealYellowFeedback.artifacts(p,alternative,w,h),wb=IdealWarmDusk.warmSpots(p,baseline),wa=IdealWarmDusk.warmSpots(p,alternative);
 int oldBurden=burden(b,wb),rem=oldBurden-burden(a,wa);float unit=p.length/1920000f;
 if(oldBurden<Math.max(3,Math.round(p.length*(300f/1920000f)))||rem<.15f*oldBurden)return baseline;
 for(int i=0;i<4;i++)if(a[i]-b[i]>Math.max(3,100*unit)+.03f*rem||wa[i]-wb[i]>Math.max(3,100*unit)+.03f*rem)return baseline;
 ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
 double[]old=ProofScore.autoMetrics(pp,baseline,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display),now=ProofScore.autoMetrics(pp,alternative,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
 if(now[0]-old[0]<.2||100*(now[1]-old[1])<.1)return baseline;
 double[]before=material(p,baseline,w,h),after=material(p,alternative,w,h);
 for(int i=0;i<before.length;i++)if(after[i]>before[i]+Math.max(.5,.02*before[i]))return baseline;
 if(Math.abs(a[4]-b[4])>Math.max(10,240*unit)+.025f*b[4]&&(before[2]<=0||after[2]>before[2]*.985))return baseline;
 double[]gold0=goldChroma(p,baseline,w,h),gold1=goldChroma(p,alternative,w,h);
 // At the paper gamut boundary, a large independently measured
 // luminance/material gain can justify a bounded chroma compromise.
 float chromaAllowance=before[2]>0&&after[2]<=before[2]*.75?.65f:.45f;
 if(gold0[0]>=.10*p.length&&gold1[1]>gold0[1]+Math.max(2,chromaAllowance*gold0[1]))return baseline;
 int g0=IdealLuminousGlass.glints(p,baseline,w,h),g1=IdealLuminousGlass.glints(p,alternative,w,h);if(g0-g1>Math.max(10,100*unit)+.01f*g0)return baseline;
 return alternative;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,IdealYellowFeedback.Pass guarded){
 int w=FrameTools.width(pixels),h=pixels.length/w;int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
 int count=burden(IdealYellowFeedback.artifacts(source,baseline,w,h),IdealWarmDusk.warmSpots(source,baseline));
 if(IdealYellowGrid.data()==null||count<Math.max(3,Math.round(pixels.length*(300f/1920000f))))return baseline;
 int[]trial=source.clone();byte[]alternative=guarded.render(trial);
 if(choose(source,baseline,alternative)!=alternative)return baseline;
 System.arraycopy(trial,0,pixels,0,pixels.length);return alternative;
 }
}
