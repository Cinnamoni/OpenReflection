// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealLuminousGlassCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 static int[] fixture(int w,boolean horizontal,boolean grey){
 int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[]colors={0xff30568b,0xff38659f,0xff5484c1,0xff6795d2,0xff84a7da,0xffa7c7ed,0xff4f90c8,0xff53a2d5,0xff79b5e0,0xff8fc4e7,0xffa0d2f1,0xffb3dbee,0xff74b8db,0xffb7c5ed,0xffe5b9e5,0xfff1c8ee,0xffd2b5da,0xffeaf4fa,0xfff7f7f7,0xffe3e9f1};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=(horizontal?x<w*75/100:y<h*75/100)?0:(x/step+y/step)%2==0?5:-5;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(grey)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}return p;
 }
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
 int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealLuminousGlass.accepts(p,w,h),"luminous source "+w+" "+horizontal);require(!IdealLuminousGlass.accepts(fixture(w,horizontal,true),w,h),"grayscale negative");require(!IdealWarmDusk.accepts(p,w,h)&&!IdealTexturedDusk.accepts(p,w,h)&&!IdealPrismaticMaterial.acceptsIvory(p,w,h)&&!IdealVividLandscape.accepts(p,w,h),"disjoint guarded routes");
 byte[]a=IdealLuminousGlass.raster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,IdealLuminousGlass.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic");
 int[]count=new int[6];for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"packed palette");count[k]++;require(k!=1||Quality.luma(p[i])>=64,"dark white");}require(count[1]>0&&count[4]>0&&count[3]>0,"white blue rose anchors");
 require(IdealLuminousGlass.glints(p,a,w,h)>0,"bright glints retained");
 Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);int[]q=p.clone();byte[]selected=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(selected,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded dispatch deterministic");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed display alignment");
 }
 System.out.println("Luminous glass source gates, disjoint routing, glints, six inks and deterministic packed display passed.");
 }
}
