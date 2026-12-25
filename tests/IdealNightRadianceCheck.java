// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealNightRadianceCheck {
 private static void require(boolean condition,String detail){if(!condition)throw new AssertionError(detail);}
 private static final int[] COLORS={0xff142b6d,0xff192e83,0xff213b99,0xff0c3d63,0xff173770,
  0xff0e5294,0xff1c65bb,0xff2669c4,0xff18799d,0xffecf1f6,0xff102951,0xff173b95,
  0xff105572,0xff186a97,0xff2445a0,0xff153875,0xff2851aa,0xff214ea4,0xff153675,0xff173778};
 private static int[] fixture(int w,int type){
  int h=w*4/3;int[] p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=x*COLORS.length/w,c=COLORS[k];
   if(type==1)c=Ultra.rgb((c>>16&255)/4,(c>>8&255)/4,(c&255)/4);
   if(type==2)c=Ultra.rgb(Math.min(255,(c>>16&255)+100),Math.min(255,(c>>8&255)+100),Math.min(255,(c&255)+100));
   if(type==3)c=Ultra.rgb(c&255,c>>8&255,c>>16&255);
   if(type==4)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));
   if(type==5&&k!=9)c=0xff2437a0;
   if(type==6&&k==9&&!(x>w*46/100&&x<w*49/100&&y>h*45/100&&y<h*55/100))c=0xff245ba0;
   p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[] tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200}){
   int h=w*4/3;int[] p=fixture(w,0);require(IdealNightRadiance.accepts(p,w,h),"radiant night "+w);
   for(int t=1;t<=5;t++)require(!IdealNightRadiance.accepts(fixture(w,t),w,h),"negative "+t);
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   byte[] direct=IdealNightRadiance.raster(p.clone(),ideal.prepareForRaster(p.length));
   require(Arrays.equals(direct,l.renderColor(p.clone(),tables,Studio.PAPER)),"independent Ideal dispatch");
   require(Arrays.equals(direct,IdealNightRadiance.raster(p.clone(),ideal.prepareForRaster(p.length))),"deterministic");
   int white=0,blue=0,black=0,darkWhite=0;for(int i=0;i<p.length;i++){int ink=Vision.ink(direct,i);require(ink>=0&&ink<6,"six inks");if(ink==1){white++;if(Quality.luma(p[i])<64)darkWhite++;}if(ink==4)blue++;if(ink==0)black++;}
   require(white>0&&blue>0&&black>0&&darkWhite==0,"retain glints and blue/black shoulder");
   int[] dim=fixture(w,6);require(IdealNightRadiance.route(dim,w,h)==2,"dim blue night family "+w);
   byte[] d=IdealNightRadiance.raster(dim.clone(),ideal.prepareForRaster(dim.length),true);
   require(Arrays.equals(d,l.renderColor(dim.clone(),tables,Studio.PAPER)),"dim family dispatch");
   require(Arrays.equals(d,IdealNightRadiance.raster(dim.clone(),ideal.prepareForRaster(dim.length),true)),"dim deterministic");
   int deepWhite=0,opposingYellow=0,litWhite=0,blueDim=0;
   for(int i=0;i<dim.length;i++){int k=Vision.ink(d,i),c=dim[i],y=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;require(k>=0&&k<6,"six inks");
    if(k==1&&y<=68)deepWhite++;if(k==2&&y<108&&b>=r-3&&g>=r-5)opposingYellow++;if(k==1&&y>185)litWhite++;if(k==4)blueDim++;
   }
   require(deepWhite==0&&opposingYellow==0&&litWhite>0&&blueDim>0,"joint white/yellow guard preserves moon glint");
  }
  System.out.println("Radiant blue/cyan family, negative controls, deterministic physical pigment and night glints verified.");
 }
}
