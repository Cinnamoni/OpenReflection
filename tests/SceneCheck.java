package org.openreflection.handoff;
import java.io.*;
class SceneCheck {
 static int chroma(int c){return Cartoon.spread(c>>16&255,c>>8&255,c&255);}
 public static void main(String[] args)throws Exception{
  Panel panel=null;
  panel=OpenInk.tables(null)[0];
  for(int c:new int[]{0xff583524,0xffa4694f,0xffeeb696}){
   int t=Scene.tone(c,true);
   assert Quality.luma(t)>Quality.luma(c);
   assert chroma(t)<=chroma(c)+1;
  }
  for(int c:new int[]{0xff448a36,0xff5595d4})assert chroma(Scene.tone(c,false))>chroma(c);
  for(boolean portrait:new boolean[]{true,false}){
   int[] p=new int[1920000];
   for(int i=0;i<p.length;i++){
    int x=i%1200,y=i/1200;
    p[i]=y<20?-1:x<400?0xffad7051+(i%3)*65793:x<800?0xff448a36+(x%2)*0x2800:0xff5595d4+(y/20)*256;
   }
   Scene.prepare(p,0,20,1200,1600,65,20,portrait);
   assert p[19*1200+200]==-1;
   assert Cartoon.distance(p[120100],p[120101])<=2;
   assert Cartoon.distance(p[120500],p[120501])>=35;
   for(int k=0;k<(panel==null?1:2);k++){
    int[] out=p.clone();
    byte[] raw=Scene.raster(out,k==0?null:panel,100,portrait?42:72);
    for(int i=0;i<p.length;i++){
     int n=0;while(out[i]!=Photo.palette[n])n++;
     assert ((raw[i/2]>>((i%2==0)?4:0))&15)==Photo.codes[n];
    }
   }
  }
  System.out.println("Portrait and Landscape tone, texture, margins and packing passed");
 }
}
