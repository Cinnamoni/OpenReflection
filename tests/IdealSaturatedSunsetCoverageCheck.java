// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSaturatedSunsetCoverageCheck{
 static void require(boolean b,String message){if(!b)throw new AssertionError(message);}
 static int[] fixture(int w){
  int h=w*4/3;int[]p=new int[w*h];
  int[]c={0xff341a0c,0xff85371a,0xffed5425,0xffef9b38,0xffffc348,0xffe97330,0xfffbaa69,0xffffe47a,0xffb94d3c,0xffed7564};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=c[x*c.length/w];return p;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static int[] direct(int[]p,byte[]base,int radius){
  int w=FrameTools.width(p),h=p.length/w;int[]a=p.clone();
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
   float sm=ramp((l-90)/15f)*ramp((245-l)/12f)*ramp((r-g-5)/6f)*ramp((55-r+g)/8f)*ramp((g-b+8)/8f)*ramp((42-g+b)/10f);
   float gm=ramp((l-95)/15f)*ramp((r-g-5)/6f)*ramp((50-r+g)/10f)*ramp((g-b-12)/12f);
   float dm=ramp((108-l)/20f),m=Math.max(dm*.85f,Math.max(sm,gm*.7f));if(m<=0)continue;
   long ss=0,dd=0;int n=0;
   for(int yy=Math.max(0,y-radius);yy<Math.min(h,y+radius+1);yy++)for(int xx=Math.max(0,x-radius);xx<Math.min(w,x+radius+1);xx++){
    int j=yy*w+xx;ss+=Quality.luma(p[j]);dd+=Quality.luma(Studio.PAPER[Vision.ink(base,j)]);n++;
   }
   float mean=ss/(float)n,pm=dd/(float)n,t=l+(pm-mean)*m+.6f*(l-mean)*dm;
   a[i]=Ultra.rgb(Render.clip(Math.round(t+r-l)),Render.clip(Math.round(t+g-l)),Render.clip(Math.round(t+b-l)));
  }return a;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300}){
   int[]p=fixture(w);int h=w*4/3;
   require(IdealSaturatedSunsetCoverage.accepts(IdealSamples.read(p,w,h)),"saturated sunset gate");
   int[]neg=p.clone();Arrays.fill(neg,0xff385165);
   require(!IdealSaturatedSunsetCoverage.accepts(IdealSamples.read(neg,w,h)),"muted blue exclusion");
   byte[]base=IdealDaylightCoverage.render(p.clone());
   for(int radius:new int[]{1,3,10})require(Arrays.equals(direct(p,base,radius),IdealSaturatedSunsetCoverage.adjust(p,base,radius)),"rolling source/parent mean reference");
   byte[]a=IdealSaturatedSunsetCoverage.render(p,base),b=IdealSaturatedSunsetCoverage.render(p,base);
   require(Arrays.equals(a,b),"packed deterministic");
   for(int i=0;i<p.length;i++)if(Quality.luma(p[i])>180&&Vision.ink(base,i)!=0)require(Vision.ink(a,i)!=0,"bright black guard");
   byte[]black=new byte[base.length];Arrays.fill(black,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   int[]q=p.clone();byte[]selected=IdealSaturatedSunsetCoverage.select(q,z->{Arrays.fill(z,Photo.palette[0]);return black;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Saturated sunset gate, exact rolling local target, highlight and preview guards verified.");
 }
}
