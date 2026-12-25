// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import static org.openreflection.handoff.IdealLight.*;
/** Mixed warm/cool low-key illustration transport, with a source-local warm
 * shadow ray and an actual-paper proof guard. No source identity is used. */
final class IdealWarmDusk{
 private IdealWarmDusk(){}
 static boolean accepts(int[]src,int w,int h){
 int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,skin=0,cyan=0,blue=0,warmDark=0,red=0,gold=0;
 for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
 int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
 if(l<65)dark++;if(l>185)bright++;if(span<12)neutral++;if(span<38)muted++;
 if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
 if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(b-r>20&&b-g>12&&l>35)blue++;
 if(l<105&&r-b>9&&g-b>3)warmDark++;if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
 }}
 return n>0&&100L*dark>=25L*n&&100L*dark<=70L*n&&100L*bright<=25L*n&&100L*neutral<20L*n
 &&100L*muted>=45L*n&&100L*skin>=3L*n&&100L*cyan>=2L*n&&100L*blue>=2L*n
 &&100L*warmDark>=3L*n&&100L*red<=35L*n&&100L*gold<=20L*n;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static int mixWarmDark(int t,int c,int[][]pal,float f){int y=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;float gold=ramp((g-b-3)/18f),red=1-gold,ly=gold*155+red*85;float black=Math.max(0,Math.min(1,(ly-y)/Math.max(1,ly-48)));int z=0;for(int k=0;k<3;k++){float v=t>>(16-8*k)&255,m=black*pal[0][k]+(1-black)*(gold*pal[2][k]+red*pal[3][k]);z=z<<8|Render.clip(Math.round(v+(m-v)*f));}return z|0xff000000;}
 static byte[] raster(int[]pixels,Panel ideal){
 final float liftS=18,yellow=40000,red=50000,green=2500,white=100000,compactS=.65f,jitterS=.18f,neutralS=.5f,blueS=.75f,coolMix=0,retain=.3f,skinS=.5f,skinPen=15000,warmPen=15000,warmMix=.08f,woodS=.4f,woodLift=16;
 int w=FrameTools.width(pixels),h=pixels.length/w,radius=Math.max(2,Math.round(w*8/1200f));
 byte[]raw=new byte[pixels.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];
 int[][]pal=new int[6][3];for(int k=0;k<6;k++)for(int j=0;j<3;j++)pal[k][j]=ideal.component(k,j);
 int[]fs=Render.kernels[0],co={1,0,2,-1,1,1,0,1,1};
 final int size=16384,stride=16;int[]keys=new int[size],targets=new int[size];boolean[]valid=new boolean[size];float[]values=new float[size*stride];
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
 for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,key=0,t;
 int hash=c*0x9e3779b9;hash^=hash>>>16;int at=hash&(size-1),off=at*stride;
 float lift,m,rose,deep,neutral,sage,cool,wd,skin,wood,dark,jitA,jitB,first,whiteCost,baseFactor;
 // Cache only source-colour terms. Spatial gradient, blue noise and transported errors are always local.
 if(valid[at]&&keys[at]==c){t=targets[at];lift=values[off];m=values[off+1];rose=values[off+2];deep=values[off+3];neutral=values[off+4];sage=values[off+5];cool=values[off+6];wd=values[off+7];skin=values[off+8];wood=values[off+9];dark=values[off+10];jitA=values[off+11];jitB=values[off+12];first=values[off+13];whiteCost=values[off+14];baseFactor=values[off+15];}
 else{
 t=ideal.mapped(target(c));
 float sh=ramp((95-yy)/50f);lift=liftS*ramp((yy-8)/22f)*ramp((100-yy)/35f);
 m=rainBlueMask(c)*blueS;rose=rainRoseMask(c)*.25f;float warm=rainWarmMask(c)*.4f;
 if(m>0)t=rainBlueTarget(t,c,pal,m,.1f,0f);if(rose>0)t=rainRoseTarget(t,c,pal,rose);if(warm>0)t=rainWarmTarget(t,c,pal,warm,6f);
 deep=duskBlueMask(c)*ramp((110-yy)/45f)*.65f;if(deep>0)t=duskBlueTarget(t,c,pal,deep,10f);
 neutral=IdealNeutralPigment.mask(c)*neutralS;sage=stormSageMask(c)*.3f;if(sage>0)t=stormSageTarget(t,c,pal,sage);
 if(neutral>0)t=IdealNeutralPigment.target(t,c,pal,neutral);
 cool=Math.max(ramp((20-Cartoon.spread(r,g,b))/18f),ramp((b-r+4)/14f)*ramp((g-r+7)/15f))*ramp((130-yy)/35f);
 if(coolMix>0&&cool>0)t=IdealPaperMix.target(t,c,pal,cool,coolMix);
 wd=ramp((r-b-7)/18f)*ramp((g-b-2)/16f)*ramp((125-yy)/35f);skin=IdealWarmToneInk.mask(c);
 if(warmMix>0&&wd>0)t=mixWarmDark(t,c,pal,wd*warmMix);
 if(skinS>0&&skin>0)t=IdealWarmToneInk.target(t,c,pal,skin*skinS);
 wood=woodS*ramp((g-b-2)/16f)*ramp((r-b-2)/20f)*ramp((90-yy)/35f)*ramp((yy-10)/22f)*(1-.8f*skin);
 if(wood>0){float amount=Math.max(0,Math.min(1,(yy-16+woodLift)/55f)),redPart=Math.max(.15f,Math.min(.8f,.45f+(r-g)/60f));int z=0;
 for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,ray=pal[0][k]+amount*(redPart*pal[3][k]+(1-redPart)*pal[5][k]-pal[0][k]);z=z<<8|Render.clip(Math.round(u+(ray-u)*wood));}t=z|0xff000000;}

 dark=darkDuskCoatMask(c)*.9f;jitA=ramp((yy-12)/25f);jitB=ramp((246-yy)/35f);first=1-retain*sh;whiteCost=white*ramp((126-yy)/38f);
 baseFactor=Math.max(.85f*Math.max(Math.max(Math.max(m,deep),rose),.45f*neutral),.8f*dark);
 keys[at]=c;targets[at]=t;valid[at]=true;values[off]=lift;values[off+1]=m;values[off+2]=rose;values[off+3]=deep;values[off+4]=neutral;values[off+5]=sage;values[off+6]=cool;values[off+7]=wd;values[off+8]=skin;values[off+9]=wood;values[off+10]=dark;values[off+11]=jitA;values[off+12]=jitB;values[off+13]=first;values[off+14]=whiteCost;values[off+15]=baseFactor;
 }
 int g1=x>0&&x<w-1?Cartoon.distance(pixels[i-1],pixels[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(pixels[i-w],pixels[i+w]):0,lg=255;
 if(x>=radius&&x<w-radius&&y>=radius&&y<h-radius)lg=Math.max(Math.max(Cartoon.distance(c,pixels[i-radius]),Cartoon.distance(c,pixels[i+radius])),Math.max(Cartoon.distance(c,pixels[i-radius*w]),Cartoon.distance(c,pixels[i+radius*w])));
 float flat=ramp((65-Math.max(g1,g2))/55f),local=ramp((35-lg)/31f),jit=jitterS*IdealMintGrain.blueNoiseThreshold(x,y)*flat*local*jitA*jitB;
 for(int k=0;k<3;k++){pure[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]+(k==0?lift:0)));float axis=yy<110?pal[4][k]-pal[0][k]:pal[1][k]-pal[4][k];rgb[k]=Math.max(0,Math.min(255,pure[k]+jit*axis));key=(key<<6)|((int)rgb[k]>>2);}
 int ink=IdealTone.protectWhite(protectRain(ideal.choose(key),c,rgb,pal,m,rose,65000f),yy,rgb,pal,16);
 ink=IdealNeutralPigment.choose(ink,c,rgb,pal,neutral);if(sage>0)ink=protectStormSage(ink,rgb,pal,sage);
 ink=IdealTone.protectWhite(protectDarkDuskCoat(ink,c,rgb,pal,dark),yy,rgb,pal,16);
 if((cool>0&&(ink==2||ink==3||ink==5))||(ink==1&&yy<128)||((wd>0||skin>0)&&(ink==4||ink==5))){
  float best=Float.MAX_VALUE;int pick=ink;
  for(int k=0;k<6;k++){if(k==1&&yy<68)continue;float cost=IdealCoolShadowInk.distance(rgb,pal[k])+cool*(k==2?yellow:k==3?red:k==5?green:0)+wd*(k==4?warmPen:k==5?.7f*warmPen*(1-wood*.85f):0)+skin*(k==4?skinPen:k==5?.6f*skinPen:0)+(k==1?whiteCost:0);if(cost<best){best=cost;pick=k;}}
  ink=pick;
 }
 raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
 float base=baseFactor*ramp((35-Math.max(g1,g2))/30f),f=Math.max(base,compactS*flat);
 for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=fs[j+2]/16f*(1-f);float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1-.1f*dark);}
 if(f>0)for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float sc=co[j+2]/4f*f;float[]d=dy==0?row:next;for(int k=0;k<3;k++)d[q+dx*3+k]+=(pure[k]-pal[ink][k])*sc*(k==0?first:1-.1f*dark);}
 }float[]a=row;row=next;next=a;Arrays.fill(next,0);}
 for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }
 static boolean gold(int c){int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);boolean skin=l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38;return !skin&&l>100&&g-b>17&&r-g>7;}
 static double goldError(int[]p,byte[]raw,int w,int h){long count=0;double sum=0;int step=Math.max(2,Math.round(w*6/1200f));
 for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){int n=0,m=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
 for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){int i=yy*w+xx,c=p[i],d=Studio.PAPER[Vision.ink(raw,i)];n++;if(gold(c))m++;sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;}
 if(m*2<n)continue;double a=(sr-dr)/(double)n,b=(sg-dg)/(double)n,c=(sb-db)/(double)n;sum+=m*(a*a+b*b+c*c);count+=m;
 }}return count==0?0:Math.sqrt(sum/count);}
 static int[] warmSpots(int[]p,byte[]raw){int[]n=new int[4];for(int i=0;i<p.length;i++){int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(raw,i);
 if(l<108&&r-b>10&&g-b>3){if(k==4)n[0]++;if(k==5)n[1]++;}
 if(l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38){if(k==4)n[2]++;if(k==5)n[3]++;}}
 return n;}
 static byte[] choose(int[]p,byte[]base,byte[]a){int w=FrameTools.width(p),h=p.length/w;int[]b=IdealYellowFeedback.artifacts(p,base,w,h),z=IdealYellowFeedback.artifacts(p,a,w,h);int rem=b[0]-z[0];float unit=p.length/1920000f;
 if(b[0]<Math.max(30,Math.round(p.length*(3000f/1920000f)))||rem<.15f*b[0])return base;
 if(z[2]-b[2]>Math.max(2,64*unit)+.02f*rem||z[3]-b[3]>Math.max(2,200*unit)+.06f*rem||z[1]-b[1]>Math.max(2,100*unit)+.02f*rem)return base;
 if(Math.abs(z[4]-b[4])>Math.max(10,240*unit)+.025f*b[4]){double old=goldError(p,base,w,h),now=goldError(p,a,w,h);if(old<=0||now>old*.95)return base;}
 int[]wb=warmSpots(p,base),wa=warmSpots(p,a);for(int i=0;i<4;i++)if(wa[i]-wb[i]>Math.max(3,150*unit)+.02f*rem)return base;
 ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]d=new int[p.length];double[]x=ProofScore.autoMetrics(pp,base,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,d),y=ProofScore.autoMetrics(pp,a,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,d);
 if(y[0]-x[0]<.2||100*(y[1]-x[1])<.1)return base;return a;}

 /** Trial only when the original route has a substantial false-yellow burden. */
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,IdealYellowFeedback.Pass guarded){
 int w=FrameTools.width(pixels),h=pixels.length/w;int[]source=pixels.clone();
 byte[]baseline=parent.render(pixels);
 if(IdealYellowGrid.data()==null||IdealYellowFeedback.artifacts(source,baseline,w,h)[0]<Math.max(30,Math.round(pixels.length*(3000f/1920000f))))return baseline;
 int[]trial=source.clone();byte[]alternative=guarded.render(trial);
 if(choose(source,baseline,alternative)!=alternative)return baseline;
 System.arraycopy(trial,0,pixels,0,pixels.length);return alternative;
 }
}
