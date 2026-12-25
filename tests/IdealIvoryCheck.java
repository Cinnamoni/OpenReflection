// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealIvoryCheck {
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 static int[] fixture(int w,boolean horizontal,boolean negative){
 int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[]colors={0xff282a2c,0xff303337,0xff383b3d,0xff233e58,0xff30576b,0xff547584,0xff5b8298,0xff2868b0,0xff387bbf,0xff83878b,0xff92999c,0xffafb3b7,0xffd4d8dc,0xffdce0e4,0xffd8d5db,0xffece9e8,0xfff2f1f0,0xfff3f3f2,0xffe8d3cf,0xffe2d9db};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){
 int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=(horizontal?x<w*75/100:y<h*75/100)?0:(x/step+y/step)%2==0?9:-9;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;
 }
 return p;}
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
 int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealPrismaticMaterial.acceptsIvory(p,w,h),"ivory source "+w+" "+horizontal);require(!IdealPrismaticMaterial.acceptsIvory(fixture(w,horizontal,true),w,h),"grayscale negative");require(!IdealTexturedDusk.accepts(p,w,h),"disjoint dusk source");
 byte[]a=IdealPrismaticMaterial.ivoryRaster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,IdealPrismaticMaterial.ivoryRaster(p.clone(),ideal.prepareForRaster(p.length))),"ivory deterministic");
 int black=0,blue=0,white=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");if(k==0)black++;if(k==4)blue++;if(k==1){white++;require(Quality.luma(p[i])>68,"dark white");}}require(black>0&&blue>0&&white>0,"palette anchors");
 Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);int[]q=p.clone();byte[]selected=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(selected,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded route deterministic");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"display and packed aligned");
 }System.out.println("Ivory source gate, disjoint dusk routing, deterministic guarded dispatch and dark-white rejection passed.");}
}
