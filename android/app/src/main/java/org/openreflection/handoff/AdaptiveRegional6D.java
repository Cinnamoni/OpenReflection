// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
public final class AdaptiveRegional6D {
 private final ContinuousV3Sparse model;
 private static final int[] CODE={1,0,3,2,5,6};
 private static final float[] W={7/16f,3/16f,5/16f,1/16f};
 public AdaptiveRegional6D(ContinuousV3Sparse model){this.model=model;}
 public byte[] render(int[] rgb,int width,int height){
 if(width<=0||height<=0||(long)width*height!=rgb.length)throw new IllegalArgumentException();
 byte[] out=new byte[rgb.length];float[] a=new float[(width+2)*6],b=a.clone(),v=new float[6],gate=new float[4];int[] dx=new int[4];
 for(int y=0;y<height;y++){FrameTools.checkpoint(y);int d=(y&1)==0?1:-1;dx[0]=d;dx[1]=-d;dx[2]=0;dx[3]=d;
 for(int x=d==1?0:width-1;x>=0&&x<width;x+=d){int id=y*width+x,c=rgb[id],r=c>>16&255,g=c>>8&255,bl=c&255;model.coverage(r*63f/255,g*63f/255,bl*63f/255,v);boolean gray=r==g&&g==bl;int n=0,kmax=gray?2:6;float sum=0;for(int k=0;k<6;k++){v[k]=k<kmax?v[k]+a[(x+1)*6+k]:0;if(v[k]>v[n]&&k<kmax)n=k;}out[id]=(byte)CODE[n];v[n]-=1;for(int k=0;k<kmax;k++)sum+=v[k];for(int k=0;k<kmax;k++)v[k]-=sum/kmax;
 float total=0,available=0;for(int j=0;j<4;j++){int xx=x+dx[j],yy=y+(j==0?0:1);gate[j]=0;if(xx<0||xx>=width||yy>=height)continue;int cc=rgb[yy*width+xx],dr=r-(cc>>16&255),dg=g-(cc>>8&255),db=bl-(cc&255);gate[j]=W[j]*(float)Math.exp(-(dr*dr+dg*dg+db*db)/2450.0);total+=gate[j];available+=W[j];}float scale=Math.min(2,available/Math.max(total,1e-9f));for(int j=0;j<4;j++)if(gate[j]>0){float[] row=j==0?a:b;int off=(x+dx[j]+1)*6;for(int k=0;k<6;k++)row[off+k]+=v[k]*gate[j]*scale;}}
 float[] tmp=a;a=b;b=tmp;Arrays.fill(b,0);}
 return out;}
 public static void main(String[] args)throws Exception{AdaptiveRegional6D engine=new AdaptiveRegional6D(new ContinuousV3Sparse(new java.io.FileInputStream(args[0])));int w=1600,h=1200;int[] rgb=new int[w*h];for(int y=0;y<h;y++)for(int x=0;x<w;x++){int r=x*255/(w-1),g=y*255/(h-1);rgb[y*w+x]=y<h/2?(r<<16|r<<8|r):(r<<16|g<<8|128);}for(int run=0;run<3;run++){long t=System.nanoTime();byte[] o=engine.render(rgb,w,h);int bad=0;for(int i=0;i<w*h/2;i++)if(o[i]!=0&&o[i]!=1)bad++;System.out.printf("run %d: %.1f ms, gray violations %d%n",run,(System.nanoTime()-t)/1e6,bad);}}
}
