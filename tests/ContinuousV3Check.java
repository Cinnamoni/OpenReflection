// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.io.*;
import java.util.*;
class ContinuousV3Check {
 public static void main(String[] args)throws Exception{
  ContinuousV3Mode.load(new FileInputStream("android/app/src/main/assets/continuous_v3_coverage.bin.gz"));
  Look v=new Look();v.selectEditorProfile(Profile.values().length+3,0);assert v.continuousV3();
  v.selectTable(-1);v.adaptiveSharp=0;
  Look restored=new Look();Look.restore(restored,Look.encodeLook(v),new Panel[1]);assert restored.continuousV3();
  for(int w:new int[]{18,120,300,600,1200}){int h=w==18?27:w*4/3;int[] p=new int[w*h];for(int i=0;i<p.length;i++){int x=i%256;p[i]=0xff000000|x*0x10101;}
   byte[] raw=v.renderColor(p,new Panel[1],null,w,h);assert raw.length==p.length/2;
   for(int i=0;i<p.length;i++){int code=(raw[i/2]>>((i&1)==0?4:0))&15;assert code==0||code==1;assert p[i]==Photo.palette[code];}}
  FrameTools.superseded.set(()->true);try{ContinuousV3Mode.raster(new int[32],8,4);throw new AssertionError("not cancelled");}catch(java.util.concurrent.CancellationException expected){}finally{FrameTools.superseded.remove();}
  System.out.println("Paperlesspaper V3 profile, preset, dimensions, packed preview and cancellation passed");
 }
}
