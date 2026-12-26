// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealNeonShadowCoverageCheck{
 static void require(boolean b,String s){if(!b)throw new AssertionError(s);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];int[]c={0xff100b2c,0xff110e48,0xff192d72,0xff32275d,0xff405bc5,0xff398fd1,0xff377fac,0xff8054b5,0xffc43578,0xffefba35,0xffd1e6fa,0xffb6b0af};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=mode==0?c[x*c.length/w]:mode==1?0xff385165:0xffe2a54c;return p;
 }
 static int[] slow(int[]p,byte[]base,int radius){
  int w=FrameTools.width(p),h=p.length/w;int[]a=p.clone();
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,c=p[i],l=Quality.luma(c);if(l>=100)continue;
   long ss=0,dd=0;int n=0;
   for(int yy=Math.max(0,y-radius);yy<Math.min(h,y+radius+1);yy++)for(int xx=Math.max(0,x-radius);xx<Math.min(w,x+radius+1);xx++){
    int j=yy*w+xx;ss+=Quality.luma(p[j]);dd+=Quality.luma(Studio.PAPER[Vision.ink(base,j)]);n++;
   }
   float mean=ss/(float)n,parent=dd/(float)n,t=l+(parent-mean)*.8f*IdealCyanMaterial.ramp((100-l)/20f);
   a[i]=Ultra.rgb(Render.clip(Math.round(t+((c>>16&255)-l))),Render.clip(Math.round(t+((c>>8&255)-l))),Render.clip(Math.round(t+((c&255)-l))));
  }return a;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealNeonShadowCoverage.accepts(IdealSamples.read(p,w,h)),"mixed neon gate");
   require(!IdealNeonShadowCoverage.accepts(IdealSamples.read(fixture(w,1),w,h)),"single muted blue exclusion");
   require(!IdealNeonShadowCoverage.accepts(IdealSamples.read(fixture(w,2),w,h)),"single warm hue exclusion");
   byte[]raw=IdealDaylightCoverage.render(p.clone());
   for(int radius:new int[]{1,3,12})require(Arrays.equals(slow(p,raw,radius),IdealNeonShadowCoverage.adjust(p,raw,radius,.8f,0,100)),"rolling shadow target equals direct window");
   byte[]black=new byte[raw.length];Arrays.fill(black,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   int[]q=fixture(w,0);byte[]selected=IdealNeonShadowCoverage.select(q,z->{Arrays.fill(z,Photo.palette[0]);return black;});
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  System.out.println("Neon source gate, exact rolling shadow target, negative controls and packed preview verified.");
 }
}
