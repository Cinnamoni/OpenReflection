// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealAmberArchitectureCheck {
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 static int[] fixture(int w,boolean vertical,boolean grey){
  int h=w*4/3;int[]p=new int[w*h];
  int[]colors={0xff301a15,0xff362217,0xff38221a,0xff41271c,0xff40251b,0xff351d18,0xff291e23,0xff31232c,0xff40312e,0xff3b2820,0xff9a3821,0xffb65d2d,0xffbd773b,0xffc78b42,0xffd7a458,0xffefc465,0xfff6d591,0xfff9dfb4,0xfffcf1dc,0xff284d39};
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[vertical?y*colors.length/h:x*colors.length/w];if(grey)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(boolean vertical:new boolean[]{false,true}){
   int h=w*4/3;int[]p=fixture(w,vertical,false);require(IdealAmberArchitecture.accepts(p,w,h),"amber fixture "+w+" "+vertical);require(!IdealAmberArchitecture.accepts(fixture(w,vertical,true),w,h),"neutral negative");
   require(!IdealRainShadows.accepts(p,w,h)&&!IdealVioletDuskLandscape.accepts(p,w,h),"disjoint outer routes");
   int[]q=IdealAmberArchitecture.adjust(p);
   require(Arrays.equals(q,IdealAmberArchitecture.adjust(p)),"deterministic source correction");
   int changed=0;for(int i=0;i<q.length;i++){int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);if(l<=95||g-b<=4||r-g<=-3||l==255)require(q[i]==p[i],"shadow, green and white source exact");if(q[i]!=p[i])changed++;}
   require(changed>0,"gold correction active");
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   q=p.clone();byte[]chosen=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(chosen,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded dispatch deterministic");
   for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(chosen,i)],"guarded packed display");
  }
  System.out.println("Amber gate, gold-only input correction, disjoint routes and packed output passed.");
 }
}
