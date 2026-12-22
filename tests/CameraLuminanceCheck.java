// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
import java.util.zip.CRC32;
/** Independent synthetic paper responses; errors assess the actual six-ink raster,
 *  not just the intermediate LUT. No device measurement is claimed. */
final class CameraLuminanceCheck {
 static final double[] WEIGHT={.2126,.7152,.0722};
 static final int[] PAL=Studio.PAPER;
 static final int[] camera={0xff2a3034,0xffd5d9db};
 static double lin(int c,int shift){return CalibrationSheet.LINEAR[Ultra.ch(c,shift)];}
 static double rel(int c,int k,int[] anchors){int s=16-8*k;return Math.max(0,Math.min(1,(lin(c,s)-lin(anchors[0],s))/(lin(anchors[1],s)-lin(anchors[0],s))));}
 static double[] expected(double[] coverage){
  double[] rgb=new double[3];for(int k=0;k<3;k++)for(int ink=0;ink<6;ink++)rgb[k]+=coverage[ink]*rel(PAL[ink],k,PAL);
  return rgb;
 }
 static double[] response(double[] rgb,double gamma){
  double[] result=new double[3];for(int k=0;k<3;k++){double exp=gamma==2.0?new double[]{1.16,1.35,.85}[k]:gamma==3.0?new double[]{1.35,.92,1.1}[k]:gamma;result[k]=Math.pow(Math.max(0,Math.min(1,rgb[k])),exp);}return result;
 }
 static int[] samples(int count,double gamma){
  int[] result=new int[count];
  for(int i=0;i<count;i++){
   double[] coverage=new double[6];for(int k=0;k<6;k++)coverage[k]=CalibrationSheet.RECIPES[i][k]/8.;
   double[] rgb=response(expected(coverage),gamma);
   int c=0xff000000;for(int k=0;k<3;k++){int s=16-8*k;double lo=lin(camera[0],s),hi=lin(camera[1],s);c|=CalibrationSheet.encoded(lo+(hi-lo)*rgb[k])<<s;}
   result[i]=c;
  }
  return result;
 }
 static double[] coverage(Panel p,int input){
  int[] pixels=new int[16*128];Arrays.fill(pixels,p.mapped(input));p.uniformPatch(pixels);
  double[] c=new double[6];for(int pixel:pixels)for(int i=0;i<6;i++)if(Photo.palette[i]==pixel){c[i]+=1./pixels.length;break;}return c;
 }
 static double y(double[] p){return WEIGHT[0]*p[0]+WEIGHT[1]*p[1]+WEIGHT[2]*p[2];}
 static int rgb(double[] l){return Ultra.rgb(CalibrationSheet.encoded(l[0]),CalibrationSheet.encoded(l[1]),CalibrationSheet.encoded(l[2]));}
 static double lab(double[] a,double[] b){double[] x=Colour.lab(rgb(a)),y=Colour.lab(rgb(b));double d=0;for(int i=0;i<3;i++)d+=(x[i]-y[i])*(x[i]-y[i]);return Math.sqrt(d);}
 static double[] run(double gamma,int n){
  Panel reference=Prism.base(),calibrated=reference.cameraTable(samples(n,gamma));
  assert calibrated.mapped(0xff000000)==0xff000000;
  assert calibrated.mapped(0xffffffff)==0xffffffff;
  for(int i=0;i<6;i++)for(int k=0;k<3;k++)assert reference.component(i,k)==calibrated.component(i,k);
  for(int i=0;i<262144;i++)assert reference.choose(i)==calibrated.choose(i):"Ink selector changed";
  double grey=0,shade=0,highlight=0,color=0,lab=0;int grays=0,colors=0,sh=0,hi=0;
  int last=-1,reversals=0;
  for(int k=0;k<=255;k++){
   int c=calibrated.mapped(Ultra.rgb(k,k,k));int l=Quality.luma(c);if(l<last)reversals++;last=l;
   assert c==Ultra.rgb(l,l,l):"Grey cast";
   if(k%5!=0)continue;
   double desired=y(expected(coverage(reference,Ultra.rgb(k,k,k))));
   double actual=y(response(expected(coverage(calibrated,Ultra.rgb(k,k,k))),gamma));
   double e=Math.abs(desired-actual);grey+=e;grays++;if(k<=60){shade+=e;sh++;}if(k>=195){highlight+=e;hi++;}
  }
  for(int r=15;r<=255;r+=40)for(int g=15;g<=255;g+=40)for(int b=15;b<=255;b+=40){
   if(Cartoon.spread(r,g,b)<15)continue;int input=Ultra.rgb(r,g,b);
   double[] desired=expected(coverage(reference,input)),actual=response(expected(coverage(calibrated,input)),gamma);
   color+=Math.abs(y(desired)-y(actual));lab+=lab(desired,actual);colors++;
  }
  System.out.printf(Locale.ROOT,"gamma %.2f n %d grey %.5f shadow %.5f highlight %.5f colorY %.5f Lab %.5f rev %d%n",gamma,n,grey/grays,shade/sh,highlight/hi,color/colors,lab/colors,reversals);
  assert reversals==0:"Nonmonotone grey ramp";
  assert grey/grays<.012:"Grey luminance error";
  assert shade/sh<.020:"Shadow error";
  assert highlight/hi<.009:"Highlight error";
  assert color/colors<.04:"Coloured luminance error";
  return new double[]{grey/grays,shade/sh,highlight/hi,color/colors,lab/colors};
 }
 static void legacy(){
  OpenInk fit=new OpenInk(samples(6,1.32));CRC32 crc=new CRC32();
  for(int r=0;r<256;r+=17)for(int g=0;g<256;g+=17)for(int b=0;b<256;b+=17){
   int c=fit.target(r,g,b);crc.update(c>>16&255);crc.update(c>>8&255);crc.update(c&255);
  }
  assert crc.getValue()==2294227878L:"Six-solid legacy response changed";
 }
 static void noisy(){
  int[] p=samples(51,1.32);
  // A bad neutral reading must not produce a reversed or crushed tone curve.
  p[6]=p[8];p[7]=p[0];
  CameraLuminance model=new CameraLuminance(p);
  double previous=-1;
  for(int i=0;i<=1024;i++){
   double v=i/1024.,corrected=model.inverse(v);
   assert corrected>=previous;previous=corrected;
   assert Math.abs(corrected-v)<.26:"Unbounded neutral correction";
   assert model.forward(corrected)>=v-1e-6&&model.forward(corrected)<=v+1e-6;
  }
  assert model.inverse(0)==0&&model.inverse(1)==1;
  OpenInk fit=new OpenInk(p);int before=-1;
  for(int i=0;i<256;i++){
   int q=fit.target(i,i,i),l=Quality.luma(q);
   assert q==Ultra.rgb(l,l,l)&&l>=before;before=l;
   if(i==0||i==255)assert l==i;
  }
 }
 public static void main(String[] a){
  legacy();noisy();
  double[] total=new double[5];int count=0;
  for(double gamma:new double[]{.72,1.0,1.32,2.0,3.0})for(int n:new int[]{51,96}){
   double[] errors=run(gamma,n);for(int k=0;k<5;k++)total[k]+=errors[k];count++;
  }
  // Same fixed fixture before this change: .044993 mean neutral luminance
  // error and .048325 coloured error. Keep ample margins for raster rounding.
  assert total[0]/count<.0055;
  assert total[3]/count<.024;
  assert total[4]/count<.034;
  System.out.println("Camera luminance: five simulated responses, monotonic neutral ramps, endpoints, preserved selectors and exact six-solid fallback passed");
 }
}
