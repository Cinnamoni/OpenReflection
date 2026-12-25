// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWarmDuskCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 static int[] fixture(int w,boolean horizontal,boolean grey){
 int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[]colors={0xff191f29,0xff282e3a,0xff3b3021,0xff2e251c,0xff3d372b,0xff4e4537,0xff254257,0xff304e61,0xff375a6e,0xff516b7b,0xff635a4d,0xff74685c,0xff7e7169,0xff9a847c,0xffa9948a,0xffc1aa98,0xffccaa6e,0xffddc5aa,0xffa74642,0xff394e7e};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){
 int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=(horizontal?x<w*75/100:y<h*75/100)?0:(x/step+y/step)%2==0?5:-5;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));
 if(grey)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
 }return p;
 }
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
 int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealWarmDusk.accepts(p,w,h),"mixed low-key source "+w+" "+horizontal);
 require(!IdealWarmDusk.accepts(fixture(w,horizontal,true),w,h),"grayscale negative");
 require(!IdealTexturedDusk.accepts(p,w,h)&&!IdealPrismaticMaterial.acceptsIvory(p,w,h),"disjoint guarded routes");
 byte[]a=IdealWarmDusk.raster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,IdealWarmDusk.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic");
 int black=0,blue=0,red=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"packed palette");if(k==0)black++;if(k==4)blue++;if(k==3)red++;require(k!=1||Quality.luma(p[i])>=68,"dark white");}require(black>0&&blue>0&&red>0,"palette anchors");
 Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);int[]q=p.clone();byte[]selected=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(selected,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded route deterministic");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed display alignment");
 }
 System.out.println("Warm dusk source gate, disjoint routing, six-ink packing and dark-white rejection passed.");
 }
}
