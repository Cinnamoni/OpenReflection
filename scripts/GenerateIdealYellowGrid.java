// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.io.*;
import java.nio.file.*;
import java.util.Arrays;
import java.util.zip.GZIPOutputStream;
/** Reproduce ideal-yellow-grid.bin.gz after compiling the native Java classes.
 * Run: java -m jdk.compiler/com.sun.tools.javac.Main -cp <classes> -d <classes> scripts/GenerateIdealYellowGrid.java
 * java -cp <classes>:android/app/src/main/resources org.openreflection.handoff.GenerateIdealYellowGrid <output>
 */
public final class GenerateIdealYellowGrid {
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static final class Paper {
 static final int[] I={0,1,3,4,5};
 static final int N=32;static final float[][] weights=new float[N*N*N][5];
 static final float[][] P=new float[5][3];
 static {
  for(int i=0;i<5;i++)for(int k=0;k<3;k++)P[i][k]=(Studio.PAPER[I[i]]>>(16-8*k)&255)/255f;
  for(int r=0;r<N;r++)for(int g=0;g<N;g++)for(int b=0;b<N;b++){
   float[] t={r/(float)(N-1),g/(float)(N-1),b/(float)(N-1)},a=weights[(r*N+g)*N+b],z=new float[5],sort=new float[5];
   float y=.2126f*t[0]+.7152f*t[1]+.0722f*t[2];a[0]=1-y;a[1]=y;
   // Penalize isolated wrong-hue inks, but keep enough of the
   // non-yellow gamut for a luminance-accurate source mixture.
   float cool=ramp((t[2]-t[0]+.02f)/.15f),neutral=ramp((.12f-Math.max(Math.abs(t[0]-t[1]),Math.abs(t[1]-t[2])))/.10f);
   float[] cost={0,.24f*ramp((.48f-y)/.22f),.008f*cool,.004f*neutral,.014f*Math.max(cool,neutral)};
   for(int it=0;it<100;it++){
    float x=-t[0],q=-t[1],v=-t[2];for(int j=0;j<5;j++){x+=a[j]*P[j][0];q+=a[j]*P[j][1];v+=a[j]*P[j][2];}
    for(int j=0;j<5;j++)sort[j]=z[j]=a[j]-.18f*(2*(x*P[j][0]+q*P[j][1]+v*P[j][2])+cost[j]);
    Arrays.sort(sort);float sum=0,theta=0;for(int j=4;j>=0;j--){sum+=sort[j];float w=(sum-1)/(5-j);if(sort[j]>w)theta=w;}
    for(int j=0;j<5;j++)a[j]=Math.max(0,z[j]-theta);
   }
  }
 }
 }
 static final class Spectral {
 static final int N=32;
 static final float[][] model=new float[N*N*N][7]; // mean paper RGB, yellow, white, green, red
 static {
  Panel ideal=Skipper.ideal();float[][]P=new float[6][3],paper=new float[6][3];
  for(int i=0;i<6;i++)for(int k=0;k<3;k++){P[i][k]=ideal.component(i,k)/255f;paper[i][k]=(Studio.PAPER[i]>>(16-8*k)&255)/255f;}
  float[]a=new float[6],z=new float[6],sort=new float[6];
  for(int r=0;r<N;r++)for(int g=0;g<N;g++)for(int b=0;b<N;b++){
   float x0=r/(float)(N-1),y0=g/(float)(N-1),z0=b/(float)(N-1);Arrays.fill(a,1/6f);
   for(int it=0;it<90;it++){
    float x=-x0,y=-y0,v=-z0;for(int j=0;j<6;j++){x+=a[j]*P[j][0];y+=a[j]*P[j][1];v+=a[j]*P[j][2];}
    for(int j=0;j<6;j++)sort[j]=z[j]=a[j]-.18f*2*(x*P[j][0]+y*P[j][1]+v*P[j][2]);
    Arrays.sort(sort);float sum=0,theta=0;for(int j=5;j>=0;j--){sum+=sort[j];float w=(sum-1)/(6-j);if(sort[j]>w)theta=w;}
    for(int j=0;j<6;j++)a[j]=Math.max(0,z[j]-theta);
   }
   float[]m=model[(r*N+g)*N+b];for(int i=0;i<6;i++)for(int k=0;k<3;k++)m[k]+=a[i]*paper[i][k];m[3]=a[2];m[4]=a[1];m[5]=a[5];m[6]=a[3];
  }
 }
 }
 public static void main(String[]args)throws Exception{
  if(args.length!=1)throw new IllegalArgumentException("Provide output path");
  try(DataOutputStream out=new DataOutputStream(new BufferedOutputStream(new GZIPOutputStream(Files.newOutputStream(Path.of(args[0])))))){
   out.writeInt(0x49594731);out.writeInt(Paper.N);
   for(float[]w:Paper.weights)for(float f:w)out.writeFloat(f);
   for(float[]w:Spectral.model)for(float f:w)out.writeFloat(f);
  }
 }
}
