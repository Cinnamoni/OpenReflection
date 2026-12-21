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
 static void autoCapture(Finder.Result found){
  AutoChartCapture gate=new AutoChartCapture();
  AutoChartCapture.State hold=AutoChartCapture.State.HOLD_STEADY,ready=AutoChartCapture.State.READY;
  float[] points=found.corners;
  assert gate.observe(points,1200,1600,true,1000)==hold;
  assert gate.observe(points,1200,1600,true,1260)==hold;
  assert gate.observe(points,1200,1600,true,1520)==ready;
  gate.reset();
  assert gate.observe(points,1200,1600,true,2000)==hold;
  assert gate.observe(null,1200,1600,true,2260)==AutoChartCapture.State.SEARCHING;
  assert gate.observe(points,1200,1600,true,2520)==hold;
  assert gate.observe(points,1200,1600,false,2780)==AutoChartCapture.State.SETTLING;
  assert gate.observe(points,1200,1600,true,3040)==hold;
  assert gate.observe(points,1200,1600,true,5000)==hold;
  float[] moved=points.clone();
  for(int i=0;i<8;i+=2)moved[i]+=30;
  // Moving the entire chart, including motion near the boundary, must never capture.
  assert gate.observe(moved,1200,1600,true,5260)!=ready;
  float[] smaller=points.clone();
  for(int i=0;i<8;i+=2){smaller[i]=600+(smaller[i]-600)*.3f;smaller[i+1]=800+(smaller[i+1]-800)*.3f;}
  assert gate.observe(smaller,1200,1600,true,5520)==AutoChartCapture.State.FRAME;
  float[] clipped=points.clone();clipped[0]=0;
  assert gate.observe(clipped,1200,1600,true,5780)==AutoChartCapture.State.FRAME;
  float[] rotated={points[6],points[7],points[4],points[5],points[2],points[3],points[0],points[1]};
  assert gate.observe(points,1200,1600,true,6040)==hold;
  assert gate.observe(rotated,1200,1600,true,6300)==hold;
  assert gate.observe(points,1200,1600,true,6560)==ready;
 }
 static byte video(int v){return (byte)Math.max(0,Math.min(255,v));}
 static void cameraStream(){
  // Simulate a sensor-oriented, padded YUV_420_888 camera stream.
  int w=1280,h=960,yStride=w+8,cStride=w+16;
  int[] photo=shot(w,h,Math.PI/2,.68,.02,4);
  byte[] yy=new byte[yStride*h],uu=new byte[cStride*h/2],vv=new byte[uu.length];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int c=photo[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255;
   yy[y*yStride+x]=video(((66*r+129*g+25*b+128)>>8)+16);
   if((y&1)==0&&(x&1)==0){
    int k=y/2*cStride+x;
    uu[k]=video(((-38*r-74*g+112*b+128)>>8)+128);
    vv[k]=video(((112*r-94*g-18*b+128)>>8)+128);
   }
  }
  ChartCameraPixels.Frame image=ChartCameraPixels.convert(
    new ChartCameraPixels.Plane(yy,yStride,1),new ChartCameraPixels.Plane(uu,cStride,2),
    new ChartCameraPixels.Plane(vv,cStride,2),0,0,w,h);
  assert image.width==w&&image.height==h;
  Finder.Result found=Finder.find(image.pixels,w,h);
  assert found!=null&&found.colors.length>=6:"Live YUV chart";
  AutoChartCapture gate=new AutoChartCapture();
  assert gate.observe(found.corners,w,h,true,1000)==AutoChartCapture.State.HOLD_STEADY;
  assert gate.observe(found.corners,w,h,true,1260)==AutoChartCapture.State.HOLD_STEADY;
  assert gate.observe(found.corners,w,h,true,1520)==AutoChartCapture.State.READY;
  // Cropping and interleaved chroma stride must leave pixel positions aligned.
  ChartCameraPixels.Frame crop=ChartCameraPixels.convert(
    new ChartCameraPixels.Plane(yy,yStride,1),new ChartCameraPixels.Plane(uu,cStride,2),
    new ChartCameraPixels.Plane(vv,cStride,2),6,10,20,30);
  assert crop.pixels[0]==image.pixels[10*w+6];
  assert crop.pixels[29*20+19]==image.pixels[39*w+25];
  System.out.println("Live YUV chart detection, padded planes, focus, movement and auto shutter checks passed");
 }
 public static void main(String[] args){
  Finder.Result direct=Finder.find(chart,1200,1600);
  assert direct!=null;
  autoCapture(direct);cameraStream();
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
