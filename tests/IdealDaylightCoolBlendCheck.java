// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
final class IdealDaylightCoolBlendCheck {
 static void req(boolean yes,String why){if(!yes)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300,1200}){
   int h=w*4/3;
   int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   int[]colors={0xff207fa2,0xff285ba7,0xff375ea0,0xff4a9633,0xffcf952a};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x;p[i]=colors[Math.min(4,5*x/w)];
    IdealMoonlitCoverage.put(base,i,(x+y)%13==0?2:((x+y)%3==0?4:0));
   }
   req(IdealDaylightCoolBlend.accepts(IdealSamples.read(p,w,h)),"colorful mixed daylight");
   int[]source=p.clone();byte[]prior=base.clone();
   byte[]a=IdealDaylightCoolBlend.render(p,base),b=IdealDaylightCoolBlend.render(p,base);
   req(Arrays.equals(a,b)&&Arrays.equals(p,source)&&Arrays.equals(base,prior),"deterministic nonmutating");
   for(int i=0;i<p.length;i++)req(Vision.ink(a,i)>=0&&Vision.ink(a,i)<6,"valid six ink");
   Arrays.fill(p,0xff283b5b);
   req(!IdealDaylightCoolBlend.accepts(IdealSamples.read(p,w,h)),"night negative");
   byte[]green=base.clone();for(int i=0;i<p.length;i++)IdealMoonlitCoverage.put(green,i,5);
   req(!IdealDaylightCoolBlend.greenBudget(p,base,green),"reject new cool dark green");
   req(IdealDaylightCoolBlend.greenBudget(p,base,base),"exact parent allowed");
   byte[]black=base.clone();for(int i=0;i<p.length;i++)IdealMoonlitCoverage.put(black,i,0);
   int[]q=p.clone();byte[]out=IdealDaylightCoolBlend.select(q,v->{Arrays.fill(v,Photo.palette[0]);return black;});
   req(Arrays.equals(out,black),"proof rejection retains parent");
   for(int c:q)req(c==Photo.palette[0],"parent preview retained");
  }
  System.out.println("Daylight cool blend gate, deterministic coverage, green budget and proof fallback verified.");
 }
}
