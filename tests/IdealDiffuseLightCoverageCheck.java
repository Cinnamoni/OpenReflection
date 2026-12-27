// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class IdealDiffuseLightCoverageCheck {
 static void req(boolean yes,String why){if(!yes)throw new AssertionError(why);}
 public static void main(String[]args){
  for(int w:new int[]{120,300,1200}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,l=15+45*y/h;
    p[i]=Ultra.rgb(l,l+8,l+17);
    IdealMoonlitCoverage.put(base,i,(x+y)%13==0?2:((x+y)%3==0?4:0));
   }
   req(IdealDiffuseLightCoverage.accepts(IdealSamples.read(p,w,h)),"cool low-key gate");
   int[]original=p.clone();byte[]parent=base.clone();
   byte[]a=IdealDiffuseLightCoverage.render(p,base),b=IdealDiffuseLightCoverage.render(p,base);
   req(Arrays.equals(a,b),"deterministic serpentine rolling window");
   req(Arrays.equals(p,original)&&Arrays.equals(base,parent),"input and parent not mutated");
   for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);req(k>=0&&k<6&&k!=1,"six inks, no new paper-white on dark gradient");}
   int[]negative=p.clone();Arrays.fill(negative,0xffe6ba87);
   req(!IdealDiffuseLightCoverage.accepts(IdealSamples.read(negative,w,h)),"warm bright negative");
   Arrays.fill(negative,0xff302340);
   req(!IdealDiffuseLightCoverage.accepts(IdealSamples.read(negative,w,h)),"violet material negative");
   Arrays.fill(negative,0xff222222);
   req(!IdealDiffuseLightCoverage.accepts(IdealSamples.read(negative,w,h)),"neutral black negative");
   // A parent with no opposing pigment burden cannot be replaced by the trial.
   byte[]black=new byte[p.length/2];Arrays.fill(black,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   int[]q=p.clone();byte[]out=IdealDiffuseLightCoverage.select(q,v->{Arrays.fill(v,Photo.palette[0]);return black;});
   req(Arrays.equals(out,black),"proof rejection retains parent");
   for(int c:q)req(c==Photo.palette[0],"parent preview retained");
  }
  System.out.println("Diffuse light gate, rolling histogram, native/preview determinism and proof fallback verified.");
 }
}
