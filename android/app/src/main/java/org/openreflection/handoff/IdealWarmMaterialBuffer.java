// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Warm mixed material: use the independent physical warm coverage while
 * preserving true cool/green neighborhoods and genuine paper highlights.
 * Require local warm/neutral tonal structure and prior material proofs. */
final class IdealWarmMaterialBuffer {
 private IdealWarmMaterialBuffer(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.gold>=15*n&&100L*s.red>=20*n&&100L*s.warmDark>=8*n&&100L*s.muted>=35*n&&100L*s.skin>=15*n
    &&100L*s.bright>=5*n&&100L*s.bright<=45*n&&100L*s.dark<=20*n&&100L*s.blue<=10*n&&100L*s.cyan<=15*n&&100L*s.green<=12*n;
 }
 static byte[] render(int[]p,byte[]base){
  int w=FrameTools.width(p),h=p.length/w,s=w+1,rad=Math.max(1,Math.round(w*4/1200f));
  byte[]a=IdealDaylightCoverage.renderAutumnWash(p.clone());
  int[]mask=new int[s*(h+1)];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int n=0;for(int x=0;x<w;x++){
   int c=p[y*w+x],f=IdealMixedInkProof.family(c),g=IdealPastelHueProof.family(c);
   if(f>=10&&f<=12||g>=5&&g<=7)n++;
   int j=(y+1)*s+x+1;mask[j]=mask[j-s]+n;
  }}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),rr=c>>16&255,g=c>>8&255,b=c&255,span=Cartoon.spread(rr,g,b),old=Vision.ink(base,i),now=Vision.ink(a,i),family=IdealPastelHueProof.family(c);
   if(now==old)continue;
   int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1);
   int n=mask[y1*s+x1]-mask[y1*s+x0]-mask[y0*s+x1]+mask[y0*s+x0];
   boolean coolDark=l<108&&b>=rr-3&&g>=rr-5,blue=l>=108&&b-rr>10&&b-g>4,neutral=l>=108&&l<235&&span<=18;
   boolean warmDark=l<108&&rr-b>10&&g-b>3,skin=l>=95&&l<236&&rr-g>=7&&rr-g<=50&&g-b>=-5&&g-b<=38;
   if(n>0||l>238&&old==1||coolDark&&now==3){IdealMoonlitCoverage.put(a,i,old);continue;}
   boolean keep=(coolDark||blue||neutral)&&(now==2||now==5)||l<64&&now==1||coolDark&&now==1
      ||(warmDark||skin)&&(now==4||now==5)||(family==8||family==4&&b>=g)&&now==5
      ||l>235&&span<15&&old==1||l>180&&now==0||l<105&&now==1||family==5||family==6||family==7;
   if(keep&&(IdealMintGrain.blueNoiseThreshold(x+17,y+31)+1)*.5f<1)IdealMoonlitCoverage.put(a,i,old);
  }}
  return a;
 }
 static double[][] inspect(int[]p,byte[]raw){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*9/1200f));double[][]s=new double[2][8];
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int n=0,warm=0,neutral=0,min=255,max=0,first=-1,same=0;double src=0,dst=0;
   for(int yy=y;yy<Math.min(h,y+step);yy++)for(int xx=x;xx<Math.min(w,x+step);xx++){
    int i=yy*w+xx,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(raw,i);n++;
    if(r-b>10&&g-b>3&&l>=45&&l<230)warm++;
    if(Cartoon.spread(r,g,b)<=25&&l>=45&&l<230)neutral++;
    src+=l;dst+=Quality.luma(Studio.PAPER[k]);min=Math.min(min,l);max=Math.max(max,l);
    if(first<0)first=k;if(k==first)same++;
   }
   for(int f=0;f<2;f++){if((f==0?warm:neutral)*4<n*3)continue;double a=src/n,b=dst/n;double[]z=s[f];z[0]++;z[1]+=a;z[2]+=b;z[3]+=a*a;z[4]+=b*b;z[5]+=a*b;if(max-min>=10){z[6]++;if(same==n)z[7]++;}}
  }}
  double[][]ret=new double[2][4];
  for(int i=0;i<2;i++){double[]a=s[i];double n=a[0];if(n<12){ret[i][0]=n;continue;}double x=a[1]/n,y=a[2]/n,vx=a[3]/n-x*x,vy=a[4]/n-y*y;ret[i]=new double[]{n,(a[5]/n-x*y)/Math.sqrt(Math.max(.0001,vx*vy)),Math.sqrt(vy/Math.max(.0001,vx)),a[7]/Math.max(1,a[6])};}
  return ret;
 }
 static boolean safe(int[]p,byte[]base,byte[]a){
  double[][]before=inspect(p,base),after=inspect(p,a);
  for(int i=0;i<before.length;i++){double[]b=before[i],z=after[i];if(b[0]<12)continue;if(!Double.isFinite(z[1])||!Double.isFinite(z[2])||z[1]<b[1]-.012||z[2]<b[2]*.94||z[3]>b[3]+.01)return false;}
  return true;
 }

 static boolean improved(int[]p,byte[]base,byte[]a){
  if(Arrays.equals(base,a))return false;IdealProofContext proof=new IdealProofContext(p,base,a);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof)||IdealNightFloor.rejection(p,base,a)!=null||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null||!safe(p,base,a))return false;
  int w=FrameTools.width(p),h=p.length/w;return IdealLuminousGlass.glints(p,a,w,h)>=IdealLuminousGlass.glints(p,base,w,h);
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels),a=render(source,base);
  if(!improved(source,base,a))return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(a,i)];
  return a;
 }
}
