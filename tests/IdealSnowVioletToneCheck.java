// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSnowVioletToneCheck {
 static void req(boolean yes,String message){if(!yes)throw new AssertionError(message);}
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static int ref(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  float mask=ramp((b-g-2)/16f)*ramp((r-g+4)/13f)*ramp((b-r+8)/14f),blue=ramp((b-r+5)/17f)*ramp((b-g-2)/15f);
  float d=l<92?(float)((48+(92-48)*Math.pow(l/(float)92,1.4)-l)*.75f):0;
  float f=1+.45f*Math.max(mask,.5f*blue);
  return Ultra.rgb(Render.clip(Math.round(l+(r-l)*f+d)),Render.clip(Math.round(l+(g-l)*f+d)),Render.clip(Math.round(l+(b-l)*f+d)));
 }
 public static void main(String[]args){
  for(int w:new int[]{120,300,1200}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   int[]pal={0xff141420,0xff283754,0xff51436f,0xff66528a,0xff9988bb};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x;p[i]=pal[Math.min(4,x*5/w)];IdealMoonlitCoverage.put(base,i,0);}
   req(IdealSnowVioletTone.accepts(IdealSamples.read(p,w,h)),"violet shadow gate");
   int[]q=IdealSnowVioletTone.adjust(p);for(int i=0;i<p.length;i++)req(q[i]==ref(p[i]),"exact lookup");
   byte[]a=IdealSnowVioletTone.render(p),b=IdealSnowVioletTone.render(p);
   req(Arrays.equals(a,b),"deterministic output");
   for(int i=0;i<p.length;i++)req(Vision.ink(a,i)>=0&&Vision.ink(a,i)<6,"six inks");
   int[]negative=p.clone();Arrays.fill(negative,0xffe2be75);req(!IdealSnowVioletTone.accepts(IdealSamples.read(negative,w,h)),"warm daylight rejected");
   Arrays.fill(negative,0xff27395f);byte[]red=base.clone();for(int i=0;i<p.length;i++)IdealMoonlitCoverage.put(red,i,3);
   req(!IdealSnowVioletTone.blueRedBudget(negative,base,red),"new opposing red rejected");
   req(IdealSnowVioletTone.blueRedBudget(negative,base,base),"exact parent retained");
   q=p.clone();byte[]out=IdealSnowVioletTone.select(q,v->{Arrays.fill(v,Photo.palette[0]);return base;});
   req(Arrays.equals(out,base),"no artifact burden, exact fallback");for(int c:q)req(c==Photo.palette[0],"parent preview retained");
  }
  System.out.println("Violet-tone gate, exact lift lookup, deterministic ink, red budget and fallback passed.");
 }
}
