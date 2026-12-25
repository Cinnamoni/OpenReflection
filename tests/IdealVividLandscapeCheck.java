// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealVividLandscapeCheck{
 static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 static int[] fixture(int w,boolean horizontal,boolean grey){
 int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[]colors={0xff27558a,0xff1877bb,0xff3799d2,0xff4faadd,0xff57c3d6,0xff85dde8,0xff9de8ec,0xff5899ae,0xff355e76,0xff479b59,0xff73b64a,0xff94c858,0xff58bf87,0xffaacb60,0xffdaca65,0xffefc45e,0xffffde8b,0xffefe4ae,0xfff4f3e7,0xffb6505f};
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=(horizontal?x<w*75/100:y<h*75/100)?0:(x/step+y/step)%2==0?6:-6;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(grey)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}return p;
 }
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
 int h=w*4/3;int[]p=fixture(w,horizontal,false);require(IdealVividLandscape.accepts(p,w,h),"vivid source "+w+" "+horizontal);
 require(!IdealVividLandscape.accepts(fixture(w,horizontal,true),w,h),"grayscale negative");require(!IdealWarmDusk.accepts(p,w,h)&&!IdealTexturedDusk.accepts(p,w,h)&&!IdealPrismaticMaterial.acceptsIvory(p,w,h),"disjoint guarded routes");
 byte[]a=IdealVividLandscape.raster(p.clone(),ideal.prepareForRaster(p.length));require(Arrays.equals(a,IdealVividLandscape.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic");
 int[]count=new int[6];for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");count[k]++;require(k!=1||Quality.luma(p[i])>=64,"dark white");}require(count[2]>0&&count[4]>0&&count[5]>0&&count[1]>0,"gold blue green white anchors");
 byte[]allGold=new byte[p.length/2],allBlack=new byte[p.length/2];Arrays.fill(allGold,(byte)(Photo.codes[2]*17));Arrays.fill(allBlack,(byte)(Photo.codes[0]*17));require(IdealVividLandscape.material(p,allGold,w,h)[3]<IdealVividLandscape.material(p,allBlack,w,h)[3],"gold material metric distinguishes true pigment");
 Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);int[]q=p.clone();byte[]selected=l.renderColor(q,tables,Studio.PAPER);require(Arrays.equals(selected,l.renderColor(p.clone(),tables,Studio.PAPER)),"guarded dispatch deterministic");for(int i=0;i<q.length;i++)require(q[i]==Photo.palette[Vision.ink(selected,i)],"packed display alignment");
 }
 System.out.println("Vivid landscape gates, material metric, disjoint routing, six-ink packing and determinism passed.");
 }
}
