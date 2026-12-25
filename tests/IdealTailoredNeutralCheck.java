// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealTailoredNeutralCheck {
 static void require(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 static int[] fixture(int w,boolean horizontal,boolean negative,int route){
 int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
 int[] formal={0xff191b1d,0xff252629,0xff3d3231,0xff3c3548,0xff403c39,0xff484c4d,0xff57506b,0xff707173,0xff8b798a,0xff967f82,0xffa09890,0xffbf9380,0xffcfa380,0xffd6ab83,0xffd5b15e,0xffe6d0ab,0xffe4dfdb,0xffe7e3e4,0xfff2e8e3,0xfffaf2e8};
 int[] pale={0xff6d6c7a,0xff767585,0xff7f7e8e,0xff858589,0xff9392a2,0xffa8a7b6,0xffb9b8b7,0xffbdbbbc,0xffc9c8c6,0xffd1b9b0,0xffdbb7b0,0xffdca481,0xffe2d0b7,0xffb0b0c1,0xffece9e8,0xfff0efea,0xfff5f2f0,0xfff8f6f4,0xfffcfaf9,0xfffefdfc};
 int[] mixed={0xff14161c,0xff181e28,0xff192c4a,0xff2e3646,0xff402732,0xff4c2b25,0xff965046,0xffb95a4b,0xff884541,0xff73304c,0xff235f88,0xff398cba,0xff5c727d,0xffa07d69,0xffbe9b93,0xffd2b49d,0xffdacca8,0xffe1e1e4,0xffcad2de,0xffe7d0c4};
 if(route==4){mixed[12]=0xffd9dce5;mixed[15]=0xffe4d4bc;}
 int[] colors=route==1?formal:route==2?pale:mixed;
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int c=colors[horizontal?y*colors.length/h:x*colors.length/w],d=route>=2?0:(horizontal?x<w*65/100:y<h*65/100)?0:(x/s+y/s)%2==0?21:-21;
 c=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));if(negative)c=Ultra.rgb(Quality.luma(c),Quality.luma(c),Quality.luma(c));p[y*w+x]=c;}
 return p;}
 public static void main(String[]args){Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
 for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int route=1;route<=4;route++){
 int h=w*4/3;int[]p=fixture(w,horizontal,false,route);require(IdealTailoredNeutral.route(p,w,h)==route,"tailored route "+route+" "+w+" "+horizontal);require(IdealTailoredNeutral.route(fixture(w,horizontal,true,route),w,h)==0,"neutral negative");
 byte[]a=IdealTailoredNeutral.raster(p.clone(),ideal.prepareForRaster(p.length),route);Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
 require(Arrays.equals(a,l.renderColor(p.clone(),tables,Studio.PAPER)),"dispatch");require(Arrays.equals(a,IdealTailoredNeutral.raster(p.clone(),ideal.prepareForRaster(p.length),route)),"determinism");
 int gold=0,black=0;for(int i=0;i<p.length;i++){int k=Vision.ink(a,i);require(k>=0&&k<6,"six inks");if(k==2)gold++;if(k==0)black++;if(k==1&&Quality.luma(p[i])<68)throw new AssertionError("dark white");}require(gold>0&&black>0,"gold and black");
 }System.out.println("Tailored grey, pale and complementary mixed-light routes, neutral rejection, deterministic six inks and shadow guard passed.");
 }
}
