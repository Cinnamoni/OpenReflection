// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealNightFloorCheck {
 static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 static int[] fixture(int w,int mode){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xff101d2b,0xff203343,0xff324656,0xff28364a,0xff15202d,0xff071421,0xff3d281e,0xff553e2a,0xffbf6d24,0xffffb24c};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=colors[x*colors.length/w];int j=(y/(Math.max(2,w/18)))%5-2;
   if(mode==1)c=0xffbcbcbc;
   else c=Ultra.rgb(Render.clip((c>>16&255)+j*3),Render.clip((c>>8&255)+j*3),Render.clip((c&255)+j*3));
   p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  for(int w:new int[]{120,150,300,600}){
   int h=w*4/3;int[]p=fixture(w,0);
   require(IdealNightFloor.accepts(IdealSamples.read(p,w,h)),"mixed dark source gate");
   require(!IdealNightFloor.accepts(IdealSamples.read(fixture(w,1),w,h)),"daylight exclusion");
   int[]adj=IdealNightFloor.adjust(p);
   require(Arrays.equals(adj,IdealNightFloor.adjust(p.clone())),"deterministic shadow floor");
   for(int i=0;i<p.length;i++)if(Quality.luma(p[i])>=96)require(p[i]==adj[i],"highlight unchanged");
   byte[]a=IdealDaylightCoverage.render(adj);
   for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)require(Vision.ink(a,i)!=1,"deep white guard");
   byte[]black=new byte[a.length];Arrays.fill(black,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
   int[]render=p.clone();byte[]selected=IdealNightFloor.select(render,v->{Arrays.fill(v,Photo.palette[0]);return black;});
   require(Arrays.equals(black,selected),"zero artifact parent unchanged");
   for(int i=0;i<render.length;i++)require(render[i]==Photo.palette[Vision.ink(selected,i)],"packed preview");
  }
  int w=600,h=800;int[]structured=new int[w*h];byte[]preserved=new byte[structured.length/2],crushed=preserved.clone();
  Arrays.fill(crushed,(byte)((Photo.codes[0]<<4)|Photo.codes[0]));
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x;boolean bright=(x/8)%2==1;
   structured[i]=bright?0xff404040:0xff303030;
   preserved[i/2]|=(byte)(Photo.codes[bright?4:0]<<((i&1)==0?4:0));
  }
  require(IdealNightFloor.rejection(structured,preserved,crushed)!=null,"reject crushed structure");
  System.out.println("Night source gate, deterministic dark floor, highlight retention, structural contrast and proof fallback passed.");
 }
}
