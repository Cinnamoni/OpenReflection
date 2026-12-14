package org.openreflection.handoff;
import java.util.*;
class FinderCheck {
 static int[] chart=Studio.preview(LabSheet.chart(),Studio.PAPER);
 static int[] shot(int w,int h,double angle,double scale,double tilt,int noise){
  int[] out=new int[w*h];Random random=new Random(26);
  double cos=Math.cos(angle),sin=Math.sin(angle);
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   double dx=(x-w*.49)/scale,dy=(y-h*.51)/scale;
   double u=dx*cos+dy*sin,v=-dx*sin+dy*cos;
   double k=1-tilt*v/800;
   int c=0xff989898;int a=(int)Math.floor(600+u/k),b=(int)Math.floor(800+v/k);
   if(a>=0&&b>=0&&a<1200&&b<1600)c=chart[b*1200+a];
   int d=random.nextInt(2*noise+1)-noise+(int)(18.*x/w)-15;
   out[y*w+x]=Ultra.rgb((c>>16&255)+d,(c>>8&255)+d,(c&255)+d);
  }
  return out;
 }
 public static void main(String[] args){
  Finder.Result direct=Finder.find(chart,1200,1600);
  assert direct!=null;
  for(int i=0;i<6;i++)assert direct.colors[i]==Studio.PAPER[i];
  for(double angle:new double[]{0,.12,-.35,.7,Math.PI/2,Math.PI,Math.PI*1.5}){
   int w=1150,h=1150;
   int[] photo=shot(w,h,angle,.49,.12,8);
   Finder.Result result=Finder.find(photo,w,h);
   assert result!=null:angle;
   for(int i=0;i<6;i++)assert Cartoon.distance(result.colors[i],Studio.PAPER[i])<20;
  }
  int[] soft=shot(1000,1400,.055,.76,.074,12);
  int[] blur=soft.clone();
  for(int i=1001;i<soft.length-1001;i++){
   int r=0,g=0,b=0;
   for(int y=-1000;y<=1000;y+=1000)for(int x=-1;x<=1;x++){
    int c=soft[i+x+y];r+=c>>16&255;g+=c>>8&255;b+=c&255;
   }
   blur[i]=Ultra.rgb(r/9,g/9,b/9);
  }
  assert Finder.find(blur,1000,1400)!=null;
  int[] missing=chart.clone();
  for(int y=0;y<100;y++)Arrays.fill(missing,1200*y,1200*y+86,-1);
  assert Finder.find(missing,1200,1600)==null;
  assert Finder.find(new int[480000],600,800)==null;
  System.out.println("Auto chart location, perspective, rotation, lighting, missing marker and sampling passed");
 }
}
