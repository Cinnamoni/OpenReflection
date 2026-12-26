// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWarmGoldCoverageCheck {
 static void require(boolean b,String message){if(!b)throw new AssertionError(message);}
 static int[] fixture(int w){
  int h=w*4/3;int[]p=new int[w*h];
  int[]c={0xff341d1b,0xff672828,0xffbe6650,0xffc5afa2,0xffd78c41,0xffdb9a51,0xffedcf98,0xffb15438,0xff546da8,0xffd5c1b6};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=c[x*c.length/w];return p;
 }
 static int[] direct(int[]p,byte[]base,int radius){
  int w=FrameTools.width(p),h=p.length/w;int[]out=p.clone();
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c);if(l>=95)continue;
   long a=0,b=0;int n=0;
   for(int yy=Math.max(0,y-radius);yy<Math.min(h,y+radius+1);yy++)for(int xx=Math.max(0,x-radius);xx<Math.min(w,x+radius+1);xx++){
    int j=yy*w+xx;a+=Quality.luma(p[j]);b+=Quality.luma(Studio.PAPER[Vision.ink(base,j)]);n++;
   }
   float mean=a/(float)n,parent=b/(float)n,t=l+((parent-mean)*.8f+(l-mean)*.3f)*IdealCyanMaterial.ramp((95-l)/20f);
   out[i]=Ultra.rgb(Render.clip(Math.round(t+((c>>16&255)-l))),Render.clip(Math.round(t+((c>>8&255)-l))),Render.clip(Math.round(t+((c&255)-l))));
  }return out;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300}){
   int[]p=fixture(w);int h=w*4/3;
   require(IdealWarmGoldCoverage.accepts(IdealSamples.read(p,w,h)),"warm gold and blue gate");
   int[]neg=p.clone();Arrays.fill(neg,0xffc5afa2);
   require(!IdealWarmGoldCoverage.accepts(IdealSamples.read(neg,w,h)),"monotone exclusion");
   byte[]base=IdealDaylightCoverage.render(p.clone());
   for(int radius:new int[]{1,3,12})require(Arrays.equals(direct(p,base,radius),IdealNeonShadowCoverage.adjust(p,base,radius,.8f,0,95,.3f)),"rolling shape exact");
   byte[]black=new byte[base.length];Arrays.fill(black,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   int[]q=p.clone();byte[]selected=IdealWarmGoldCoverage.select(q,z->{Arrays.fill(z,Photo.palette[0]);return black;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Warm gold gate, rolling local contrast reference, negative control, packed preview verified.");
 }
}
