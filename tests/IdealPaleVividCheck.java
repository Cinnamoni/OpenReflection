// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealPaleVividCheck{
 private static void require(boolean ok,String message){if(!ok)throw new AssertionError(message);}
 private static int[] fixture(int w,int route,int negative){
  int h=w*4/3,s=Math.max(1,Math.round(w*4/1200f));int[]p=new int[w*h];
  int[] c={0xfff0eef1,0xffefedef,0xffeef1f6,0xfff3eef1,0xffe3cfd7,0xffccc2e8,
   0xffbbc9ee,0xffb8c9f0,0xffb7c1ea,0xffa99bdc,0xff9f92d8,0xff8a83d2,
   0xff779bd7,0xff6d80cb,0xff647bc4,0xff819adf,0xff9ba7df,0xffafaaeb,0xffddb9ce,0xffe7edf3};
  if(route==2)c[19]=0xffe8cca1;
  if(route==3){c[12]=0xff6aa6bd;c[13]=0xff61a7ce;c[14]=0xff66accb;c[15]=0xff76b3d1;c[16]=0xffa19bcf;}
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int k=(negative==1||y<h/2)?x*20/w:(x/s+3*(y/s))%20,v=c[k];
   if(negative==2)v=Ultra.rgb((v>>16&255)/3,(v>>8&255)/3,(v&255)/3);
   if(negative==3&&(k>=5&&k<=17))v=0xff99c26f;
   p[y*w+x]=v;
  }return p;
 }
 public static void main(String[]args){
  Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[]tables=new Panel[slot+1];tables[slot]=ideal;
  for(int w:new int[]{120,300,600,1200})for(int route=1;route<=3;route++){
   int h=w*4/3;int[]p=fixture(w,route,0);int match=IdealHighKeyVivid.paleVividRoute(p,w,h);
   require(match==route,"pale vivid family "+w+"/"+route+" got "+match);
   require(IdealHighKeyVivid.paleVividRoute(fixture(w,route,1),w,h)==0,"flat control");
   require(IdealHighKeyVivid.paleVividRoute(fixture(w,route,2),w,h)==0,"dark control");
   require(IdealHighKeyVivid.paleVividRoute(fixture(w,route,3),w,h)==0,"green control");
   byte[]direct=IdealCoolKnit.paleVividRaster(p.clone(),ideal.prepareForRaster(p.length),route);
   Look l=new Look();Look.frameDefault(l,true);l.profile=Profile.ANIME;l.auto=false;l.mode=SkipperHybrid.BALANCED;l.selectTable(slot);l.finishControls(0,false);
   require(Arrays.equals(direct,l.renderColor(p.clone(),tables,Studio.PAPER)),"Ideal dispatch");
   int white=0,blue=0,red=0;
   for(int i=0;i<p.length;i++){int n=Vision.ink(direct,i);require(n>=0&&n<6,"physical ink");if(p[i]==0xfff0eef1&&n==1)white++;if((p[i]&255)>(p[i]>>16&255)+40&&n==4)blue++;if(p[i]==0xffddb9ce&&n==3)red++;}
   require(white>0&&blue>0&&red>0,"preserve paper, blue and rose anchors");
  }
  System.out.println("Pale vivid blue/violet families, controls, texture, dispatch and anchors verified.");
 }
}
