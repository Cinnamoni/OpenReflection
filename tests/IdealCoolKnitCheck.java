// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCoolKnitCheck {
 private static final int[] PALETTE={0xff344052,0xff392948,0xff5576a0,0xff6d607f,0xff8caacd,
     0xff9baabc,0xff5f6a7f,0xffb57ca4,0xffc8aba6,0xffc2d3e4};
 private static void require(boolean pass,String message){if(!pass)throw new AssertionError(message);}
 private static int[] fixture(int w,boolean horizontal,boolean warm){
  int h=w*4/3;int[]p=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int k=horizontal?Math.min(9,y*10/h):Math.min(9,x*10/w),c=PALETTE[k];
   if(warm)c=Ultra.rgb(c&255,c>>8&255,c>>16&255);p[y*w+x]=c;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();
  for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true}){
   int h=w*4/3;int[] p=fixture(w,horizontal,false);
   require(IdealCoolKnit.accepts(p,w,h),"cool rose/violet material family at "+w+" "+horizontal);
   require(!IdealCoolKnit.accepts(fixture(w,horizontal,true),w,h),"warm hue control rejected");
   byte[] direct=IdealCoolKnit.raster(p.clone(),ideal);
   require(Arrays.equals(direct,IdealLight.raster(p.clone(),ideal)),"base-light route selects exact compact mixture");
   require(Arrays.equals(direct,IdealShadow.raster(p.clone(),ideal,true,1,false,true)),"cool shadow route selects same mixture");
   for(int i=0;i<p.length;i++)if(Quality.luma(p[i])<64)require(Vision.ink(direct,i)!=1,"protect deep shadow white dots");
  }
  System.out.println("Blue winter material palette, warm controls, scale/orientation routing and protected deep shadows passed.");
 }
}
