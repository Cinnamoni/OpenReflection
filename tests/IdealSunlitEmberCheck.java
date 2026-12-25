// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealSunlitEmberCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 static int[] fixture(int w,boolean horizontal,boolean grey){
 int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[]colors={0xff9f4e38,0xffbd5340,0xffce6652,0xffde775d,0xffdf815f,0xffdc9c5c,0xffe9a45a,0xffedb060,0xfff2b979,0xffeebc88,0xfff7ce8c,0xfff7db9e,0xfffbe1bc,0xffffd9aa,0xfffdf0cf,0xffe0a587,0xfff1b5a5,0xffee9da9,0xffdea1a9,0xffb86c65};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=(horizontal?x<w*75/100:y<h*75/100)?0:(x/step+y/step)%2==0?5:-5;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(grey)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}return p;
 }
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
 int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealSunlitEmber.accepts(p,w,h),"saturated sunlit source "+w+" "+horizontal);require(!IdealSunlitEmber.accepts(fixture(w,horizontal,true),w,h),"grayscale negative");require(!IdealWarmDusk.accepts(p,w,h)&&!IdealTexturedDusk.accepts(p,w,h)&&!IdealPrismaticMaterial.acceptsIvory(p,w,h)&&!IdealVividLandscape.accepts(p,w,h)&&!IdealLuminousGlass.accepts(p,w,h),"disjoint guarded routes");
 byte[]a=IdealSunlitEmber.raster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,IdealSunlitEmber.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic");
 int[]count=new int[6];for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six ink packing");count[k]++;require(k!=1||Quality.luma(p[i])>=64,"dark white");}require(count[1]>0&&count[2]>0&&count[3]>0,"white gold red anchors");
 byte[]allGold=new byte[p.length/2],allBlack=new byte[p.length/2];Arrays.fill(allGold,(byte)(Photo.codes[2]*17));Arrays.fill(allBlack,(byte)(Photo.codes[0]*17));require(IdealSunlitEmber.material(p,allGold,w,h)[2]<IdealSunlitEmber.material(p,allBlack,w,h)[2],"gold material metric");
 Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);int[]q=p.clone();byte[]selected=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(selected,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded dispatch deterministic");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed display alignment");
 }
 System.out.println("Sunlit ember gates, material metric, six inks and deterministic packed display passed.");
 }
}
