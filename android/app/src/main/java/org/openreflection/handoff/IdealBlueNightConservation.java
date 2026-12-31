// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Preserve cool night gradients without replacing real highlights, dark
 * structure or warm details. An independent physical-coverage proposal must
 * pass the existing full proof and a bright neutral structure/spot budget.
 * The outer Quality dispatch returns the exact parent on rejection. */
final class IdealBlueNightConservation {
 private IdealBlueNightConservation(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=50*n&&100L*s.deep<=35*n&&100L*s.cool>=60*n
    &&100L*s.cyan>=30*n&&100L*s.blue>=35*n&&100L*s.bright<=12*n
    &&100L*s.red<=18*n&&100L*s.green<=8*n&&100L*s.warmDark<=5*n;
 }

 /** Hold the parent in neighbourhoods of genuine shadow and highlight detail,
  * and reject opposing new red pigment in cool source material. */
 static byte[] conserve(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p),h=p.length/w,s=w+1,rad=Math.max(1,Math.round(w*2/1200f));
  byte[]a=donor.clone();int[]sum=new int[s*(h+1)];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int n=0;for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
   if(l<108&&b-r>16&&b-g>10&&Vision.ink(a,i)==3&&Vision.ink(base,i)!=3)
    IdealMoonlitCoverage.put(a,i,Vision.ink(base,i));
   if(l<=38||l>=145)n++;
   sum[(y+1)*s+x+1]=sum[y*s+x+1]+n;
  }}
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
   int x0=Math.max(0,x-rad),x1=Math.min(w,x+rad+1),y0=Math.max(0,y-rad),y1=Math.min(h,y+rad+1);
   if(sum[y1*s+x1]-sum[y0*s+x1]-sum[y1*s+x0]+sum[y0*s+x0]>0)
    IdealMoonlitCoverage.put(a,i,Vision.ink(base,i));
   if(Vision.ink(a,i)==3&&Vision.ink(base,i)!=3&&l<108&&b-r>=5&&r<=g)
    IdealMoonlitCoverage.put(a,i,4);
  }}
  return a;
 }
 static long[] spots(int[]p,byte[]a){
  int w=FrameTools.width(p);long[]n=new long[5];
  for(int i=0;i<p.length;i++){if(i%w==0)FrameTools.checkpoint(i/w);
   int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),k=Vision.ink(a,i);
   if(l<64&&k==1)n[0]++;
   if(l<108&&b>=r-3&&g>=r-5){
    if(k==3)n[1]++;if(k==2)n[2]++;if(k==5)n[3]++;if(k==1)n[4]++;
   }
  }return n;
 }
 static boolean spotsSafe(int[]p,byte[]b,byte[]a){
  long[]old=spots(p,b),now=spots(p,a);
  for(int j=0;j<5;j++)if(now[j]>old[j]+Math.max(4,old[j]/40))return false;
  return true;
 }
 static double[][] inspect(int[]p,byte[]a){
  int w=FrameTools.width(p),h=p.length/w,step=Math.max(4,Math.round(w*9/1200f));double[][]s=new double[3][8];
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   int n=0,bright=0,neutral=0,warm=0,min=255,max=0,first=-1,same=0;double src=0,dst=0;
   for(int yy=y;yy<Math.min(h,y+step);yy++)for(int xx=x;xx<Math.min(w,x+step);xx++){
    int i=yy*w+xx,c=p[i],R=c>>16&255,G=c>>8&255,B=c&255,l=Quality.luma(c),span=Cartoon.spread(R,G,B),ink=Vision.ink(a,i);n++;
    if(l>=188&&span<=35)bright++;
    if(l>=205&&span<=24)neutral++;
    if(l>=188&&span<=35&&R-B>=4&&G-B>=2)warm++;
    src+=l;dst+=Quality.luma(Studio.PAPER[ink]);min=Math.min(min,l);max=Math.max(max,l);
    if(first<0)first=ink;if(ink==first)same++;
   }
   for(int f=0;f<3;f++){if((f==0?bright:f==1?neutral:warm)*4<n*3)continue;double v=src/n,z=dst/n;double[]q=s[f];q[0]++;q[1]+=v;q[2]+=z;q[3]+=v*v;q[4]+=z*z;q[5]+=v*z;if(max-min>=10){q[6]++;if(same==n)q[7]++;}}
  }}
  double[][]ret=new double[3][4];for(int f=0;f<3;f++){double[]a0=s[f];double n=a0[0];if(n<12){ret[f][0]=n;continue;}double x=a0[1]/n,y=a0[2]/n,vx=a0[3]/n-x*x,vy=a0[4]/n-y*y;ret[f]=new double[]{n,(a0[5]/n-x*y)/Math.sqrt(Math.max(.0001,vx*vy)),Math.sqrt(vy/Math.max(.0001,vx)),a0[7]/Math.max(1,a0[6])};}return ret;
 }
 static boolean brightSafe(int[]p,byte[]b,byte[]a){double[][]old=inspect(p,b),now=inspect(p,a);for(int f=0;f<3;f++){if(old[f][0]<12)continue;if(now[f][1]<old[f][1]-.025||now[f][2]<old[f][2]*.85||now[f][3]>old[f][3]+.02)return false;}return true;}

 static byte[] choose(int[]p,byte[]b){
  byte[]a=conserve(p,b,IdealDaylightCoverage.render(p.clone()));
  return spotsSafe(p,b,a)&&IdealSnowVioletTone.blueRedBudget(p,b,a)
    &&IdealAuroraCoverage.improved(p,b,a)&&brightSafe(p,b,a)?a:b;
 }
}
