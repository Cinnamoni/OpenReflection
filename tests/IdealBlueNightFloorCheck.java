// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealBlueNightFloorCheck {
 static void req(boolean v,String msg){if(!v)throw new AssertionError(msg);}
 public static void main(String[]args){
  for(int w:new int[]{120,300,1200}){
   int h=w*4/3;int[]p=new int[w*h];byte[]base=new byte[p.length/2];
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,q=x*100/w;p[i]=q<60?0xff111125:q<80?0xff263c54:q<90?0xff2b3260:0xff767f9d;IdealMoonlitCoverage.put(base,i,0);}
   req(IdealBlueNightFloor.accepts(IdealSamples.read(p,w,h)),"dark cool gate");
   int[]q=p.clone();byte[]a=IdealBlueNightFloor.render(p,base),b=IdealBlueNightFloor.render(q,base);req(Arrays.equals(a,b)&&Arrays.equals(p,q),"deterministic and source unchanged");
   int blue=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);req(k>=0&&k<6,"six inks");if(Quality.luma(p[i])<64)req(k!=1,"no deep white");if(k==4)blue++;}req(blue>0,"cool material receives blue");
   int[]ng=p.clone();Arrays.fill(ng,0xfff8dfd2);req(!IdealBlueNightFloor.accepts(IdealSamples.read(ng,w,h)),"daylight rejected");Arrays.fill(ng,0xff403020);req(!IdealBlueNightFloor.accepts(IdealSamples.read(ng,w,h)),"warm night rejected");
   req(!IdealBlueNightFloor.accepts(IdealSamples.read(IdealNocturneCheck.fixture(w,false,false),w,h)),"complementary nocturne scene rejected");
   q=p.clone();byte[]out=IdealBlueNightFloor.select(q,v->{Arrays.fill(v,Photo.palette[0]);return base;});req(Arrays.equals(out,base),"no artifacts exact fallback");for(int c:q)req(c==Photo.palette[0],"fallback preview untouched");
  }
  System.out.println("Blue night floor gate, determinism, native inks, deep white and proof fallback passed.");
 }
}
