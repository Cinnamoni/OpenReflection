// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** High-key mixed warm/cool illustrated material. Compare source-local
 * area colour before feathering between two exact six-ink renders. Never
 * replace warm skin, neutral paper or cyan with new opposing specks. */
final class IdealPastelRegionCoverage{
 private IdealPastelRegionCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=50*n&&100L*s.gold>=10*n&&100L*s.gold<=40*n&&100L*s.cyan>=8*n&&100L*s.cyan<=40*n
   &&100L*s.red>=15*n&&100L*s.skin<=25*n&&100L*s.dark<=10*n&&100L*s.blue<=20*n&&100L*s.muted<=65*n;
 }
 static float r(float x){return IdealCyanMaterial.ramp(x);}
 static float hue(float u,float v,float a,float b){if(Math.hypot(a,b)<1)return 90;double q=Math.abs(Math.atan2(v,u)-Math.atan2(b,a));return (float)(Math.min(q,2*Math.PI-q)*180/Math.PI);}
 static byte[] region(int[]p,byte[]base,byte[]alt,int step){
  final float threshold=0,htol=0;
  int w=FrameTools.width(p),h=p.length/w,cw=(w+step-1)/step,ch=(h+step-1)/step;float[]m=new float[cw*ch],mm=new float[m.length];byte[]out=base.clone();
  for(int gy=0;gy<ch;gy++){FrameTools.checkpoint(gy*step);for(int gx=0;gx<cw;gx++){
   int n=0,R=0,G=0,B=0,br=0,bg=0,bb=0,ar=0,ag=0,ab=0;int badB=0,badA=0;int startx=gx*step,starty=gy*step;
   for(int y=starty;y<Math.min(h,starty+step);y++)for(int x=startx;x<Math.min(w,startx+step);x++){
    int i=y*w+x,c=p[i],u=Vision.ink(base,i),v=Vision.ink(alt,i),d=Studio.PAPER[u],e=Studio.PAPER[v],l=Quality.luma(c),f=IdealMixedInkProof.family(c);n++;
    R+=c>>16&255;G+=c>>8&255;B+=c&255;br+=d>>16&255;bg+=d>>8&255;bb+=d&255;ar+=e>>16&255;ag+=e>>8&255;ab+=e&255;
    if(l<65&&u==1||l>180&&u==0||f==5&&u==5||f==10&&u==2||f==11&&u==2)badB++;
    if(l<65&&v==1||l>180&&v==0||f==5&&v==5||f==10&&v==2||f==11&&v==2)badA++;
   }
   float sr=R/(float)n,sg=G/(float)n,sb=B/(float)n,B1=br/(float)n,B2=bg/(float)n,B3=bb/(float)n,A1=ar/(float)n,A2=ag/(float)n,A3=ab/(float)n;
   float be=(float)Math.sqrt((sr-B1)*(sr-B1)+(sg-B2)*(sg-B2)+(sb-B3)*(sb-B3)),ae=(float)Math.sqrt((sr-A1)*(sr-A1)+(sg-A2)*(sg-A2)+(sb-A3)*(sb-A3));
   float sY=.2126f*sr+.7152f*sg+.0722f*sb,bY=.2126f*B1+.7152f*B2+.0722f*B3,aY=.2126f*A1+.7152f*A2+.0722f*A3;
   float chrom=(float)Math.hypot(sr-sg,sb-sg),hB=hue(sr-sg,sb-sg,B1-B2,B3-B2),hA=hue(sr-sg,sb-sg,A1-A2,A3-A2);
   float chromErrB=(float)Math.hypot((sr-sg)-(B1-B2),(sb-sg)-(B3-B2)),chromErrA=(float)Math.hypot((sr-sg)-(A1-A2),(sb-sg)-(A3-A2));
   boolean ok=badA<=badB+Math.max(1,n*.005f)&&be-ae>=threshold&&Math.abs(aY-sY)<=Math.abs(bY-sY)+2;
   if(chrom>18)ok&=hA<=hB+htol&&chromErrA<=chromErrB+3;
   m[gy*cw+gx]=ok?1:0;
  }}
  // Discard isolated selections, connect only coherent material regions.
  for(int gy=0;gy<ch;gy++)for(int gx=0;gx<cw;gx++){float v=0;int n=0;for(int yy=Math.max(0,gy-1);yy<=Math.min(ch-1,gy+1);yy++)for(int xx=Math.max(0,gx-1);xx<=Math.min(cw-1,gx+1);xx++){v+=m[yy*cw+xx];n++;}mm[gy*cw+gx]=m[gy*cw+gx]*r((v/n-.25f)/.45f);}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){int i=y*w+x,old=Vision.ink(base,i),now=Vision.ink(alt,i),l=Quality.luma(p[i]);if(now==old||now==1&&l<76)continue;
   int c=p[i],pf=IdealPastelHueProof.family(c),G=c>>8&255,B=c&255;
   // Never introduce green in pink skin/warm material or new black
   // specks on high-key paper, even if a block-average score benefits.
   if(now==5&&((pf==4&&B>=G)||pf==8))continue;
   if(now==0&&l>180)continue;
   if(now==2&&(pf==3||pf==5||pf==6))continue;
   float fx=(x+.5f)/step-.5f,fy=(y+.5f)/step-.5f;int x0=Math.max(0,Math.min(cw-1,(int)Math.floor(fx))),x1=Math.min(cw-1,x0+1),y0=Math.max(0,Math.min(ch-1,(int)Math.floor(fy))),y1=Math.min(ch-1,y0+1);
   float tx=Math.max(0,Math.min(1,fx-x0)),ty=Math.max(0,Math.min(1,fy-y0));float k=(1-ty)*((1-tx)*mm[y0*cw+x0]+tx*mm[y0*cw+x1])+ty*((1-tx)*mm[y1*cw+x0]+tx*mm[y1*cw+x1]);
   k=r((k-.32f)/.36f);if((IdealMintGrain.blueNoiseThreshold(x+17,y+31)+1)*.5f<k)IdealMoonlitCoverage.put(out,i,now);
  }}return out;
 }


 /** Sample spatial gradients after 3px integration. This guards real
  * small outlines and checks for periodic tile-boundary grain. */
 static double[] edgeStats(int[]p,byte[]raw,int step){
  int w=FrameTools.width(p),h=p.length/w,sample=Math.max(2,Math.round(w*5/1200f));
  int[]d=Studio.unpack(raw,Studio.PAPER);double n=0,sx=0,sy=0,sx2=0,sy2=0,sxy=0,mae=0,seam=0,interior=0,ns=0,ni=0;
  int border=Math.max(1,step/12);
  for(int y=2;y<h-2;y+=sample){FrameTools.checkpoint(y);for(int x=2;x<w-2;x+=sample){
   int i=y*w+x;float a=edge(p,i,w),b=edge(d,i,w);
   if(a>=8){n++;sx+=a;sy+=b;sx2+=a*a;sy2+=b*b;sxy+=a*b;mae+=Math.abs(a-b);}
   if(a<3){int mx=x%step,my=y%step;boolean boundary=Math.min(mx,step-mx)<=border||Math.min(my,step-my)<=border;if(boundary){seam+=b;ns++;}else{interior+=b;ni++;}}
  }}
  double den=Math.sqrt(Math.max(0,(sx2-sx*sx/Math.max(1,n))*(sy2-sy*sy/Math.max(1,n))));double corr=den>1e-8?(sxy-sx*sy/n)/den:0;
  return new double[]{n,corr,mae/Math.max(1,n),ns,ni,seam/Math.max(1,ns),interior/Math.max(1,ni)};
 }
 private static float edge(int[]p,int i,int w){
  int dx=0,dy=0;for(int q=-1;q<=1;q++){int d=q*w;
   dx+=Quality.luma(p[i+d+2])+Quality.luma(p[i+d+1])-Quality.luma(p[i+d-1])-Quality.luma(p[i+d-2]);
   dy+=Quality.luma(p[i+q+2*w])+Quality.luma(p[i+q+w])-Quality.luma(p[i+q-w])-Quality.luma(p[i+q-2*w]);
  }return (Math.abs(dx)+Math.abs(dy))/18f;
 }
 static boolean edgeSafe(int[]p,byte[]b,byte[]a,int step){
  double[]old=edgeStats(p,b,step),now=edgeStats(p,a,step);
  if(old[0]>=30&&(now[1]<old[1]-.025||now[2]>old[2]+.3))return false;
  if(old[3]>=30&&old[4]>=30&&(now[5]>old[5]+.2||now[5]>now[6]*1.15+.15))return false;
  return true;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels);
  int step=Math.max(4,Math.round(FrameTools.width(source)*24/1200f));
  byte[]candidate=region(source,base,IdealDaylightCoverage.renderAutumnWash(source.clone()),step);
  if(Arrays.equals(base,candidate)||IdealMixedInkProof.rejection(source,base,candidate,false)!=null||IdealNightFloor.rejection(source,base,candidate)!=null||IdealPastelHueProof.rejection(source,base,candidate)!=null||!edgeSafe(source,base,candidate,step))return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];return candidate;
 }
}
