// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Source-referred crimson ink mixture, feathered away from textured
 * edges. Restricted by the caller to high-key scenes with broad sage. */
final class Crimson {
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static void apply(int[] src,int[] pixels,byte[] raw,int w,int strength){
  int h=src.length/w;float[] row=new float[(w+2)*6],next=new float[row.length],p=new float[6];
  final float opacity=.65f,scale=.58f,light=.62f;
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
   for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
    float fade=ramp((r-g-35)/30f)*ramp((b-g+4)/14f)*ramp((l-42)/19f)*ramp((170-l)/30f)*strength/100f;
    if(x>2&&x<w-3&&y>2&&y<h-3){
      int gap=Math.max(Math.max(Cartoon.distance(c,src[i-2]),Cartoon.distance(c,src[i+2])),
        Math.max(Cartoon.distance(c,src[i-2*w]),Cartoon.distance(c,src[i+2*w])));
      fade*=ramp((18-gap)/13f);
    }
    fade*=opacity;
    if(fade<=0)continue;
    float blue=Math.max(0,(b-g)*.6f/40f);
    float red=Math.max(0,((r-g)*scale+24*blue)/112f);
    float white=Math.max(0,Math.min(1-red-blue,(light*l-39.6f*red-36.7f*blue)/176f));
    float sum=red+blue+white;if(sum>1){red/=sum;blue/=sum;white/=sum;sum=1;}
    Arrays.fill(p,0);p[0]=(1-sum)*fade;p[1]=white*fade;p[3]=red*fade;p[4]=blue*fade;p[Vision.ink(raw,i)]+=1-fade;
    int q=6*(x+1),win=0;float best=-100;
    for(int j=0;j<6;j++){
      float score=p[j]+row[q+j]+.10f*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);
      if(p[j]>.00001f&&score>best){best=score;win=j;}
    }
    for(int j=0;j<6;j++){float e=Math.max(-1,Math.min(1,p[j]+row[q+j]-(j==win?1:0)));row[q+dir*6+j]+=e*7/16;next[q-dir*6+j]+=e*3/16;next[q+j]+=e*5/16;next[q+dir*6+j]+=e/16;}
    int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[win]<<shift));pixels[i]=Photo.palette[win];
   }
   float[] swap=row;row=next;next=swap;Arrays.fill(next,0);
  }
 }
 private Crimson(){}
}
