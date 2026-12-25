// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealHighKeyVividCheck {
 private static final int[] PALETTE={0xfff0f1ff,0xff1b2766,0xffbccdea,0xff354ebc,
    0xfff0f1ff,0xff7d4fb0,0xfff0cde6,0xff456dcf,0xfff0f1ff,0xffcb83d0};
 private static void require(boolean pass,String message){if(!pass)throw new AssertionError(message);}
 private static int[] fixture(int w,boolean horizontal,boolean warm,boolean flat){
  int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[] p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=flat?(horizontal?Math.min(9,y*10/h):Math.min(9,x*10/w)):((x/step+3*(y/step))%10),c=PALETTE[k];
   if(warm)c=Ultra.rgb(c&255,c>>8&255,c>>16&255);p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[]p=fixture(w,horizontal,false,false);
   require(IdealHighKeyVivid.accepts(p,w,h),"high-key vivid family at "+w);
   require(!IdealHighKeyVivid.accepts(fixture(w,horizontal,true,false),w,h),"warm palette control");
   require(!IdealHighKeyVivid.accepts(fixture(w,horizontal,false,true),w,h),"flat gradient control");
   byte[] direct=IdealHighKeyVivid.raster(p.clone(),ideal);
   require(Arrays.equals(direct,IdealLight.raster(p.clone(),ideal)),"ordinary base-light entry uses vivid route");
   require(Arrays.equals(direct,IdealTone.raster(p.clone(),ideal,22)),"low-light tone entry uses vivid route");
   require(Arrays.equals(direct,IdealHighKeySilk.raster(p.clone(),ideal)),"silk entry uses vivid route");
   require(Arrays.equals(direct,IdealVioletReflection.raster(p.clone(),ideal)),"violet entry uses vivid route");
   for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)require(Vision.ink(direct,i)!=1,"protect deep blue shadows");
  }
  System.out.println("Vivid cool material, negative controls, scale and entry-point equality verified.");
 }
}
