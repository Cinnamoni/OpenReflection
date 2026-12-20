// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.io.*;
import java.util.zip.GZIPInputStream;
public final class ContinuousV3Sparse {
 private final int[] nodes=new int[25];
 private final byte[] base=new byte[25*25*25*6];
 private final short[] index=new short[64*64*64];
 private final float[] residual;
 private final float[] neutral=new float[128];
 public ContinuousV3Sparse(InputStream input) throws IOException {
  try(DataInputStream in=new DataInputStream(new BufferedInputStream(new GZIPInputStream(input)))) {
   if(in.readInt()!=0x43563341) throw new IOException("Invalid CV3A magic");
   for(int i=0;i<25;i++){nodes[i]=in.readUnsignedByte();if(i>0&&nodes[i]<=nodes[i-1])throw new IOException("Invalid nodes");}
   if(nodes[0]!=0||nodes[24]!=63)throw new IOException("Invalid endpoints");
   in.readFully(base); for(int i=0;i<128;i++)neutral[i]=in.readFloat();
   int count=in.readInt();if(count<0||count>262144)throw new IOException("Invalid count");if(count+64>65535)throw new IOException("Too many corrections");residual=new float[(count+65)*6];float[] tmp=new float[6];int last=-1;
   for(int i=0;i<count;i++){int id=in.readInt();if(id<=last||id>=262144)throw new IOException("Invalid index");last=id;int sum=0;int[] v=new int[6];for(int k=0;k<6;k++){v[k]=in.readUnsignedByte();sum+=v[k];}if(sum==0)throw new IOException("Empty correction");baseAt(id>>12,(id>>6)&63,id&63,tmp);index[id]=(short)(i+1);for(int k=0;k<6;k++)residual[(i+1)*6+k]=(float)v[k]/sum-tmp[k];}
   for(int i=0;i<64;i++){baseAt(i,i,i,tmp);index[i*4161]=(short)(count+1+i);for(int k=0;k<6;k++)residual[(count+1+i)*6+k]=(k<2?neutral[i*2+k]:0)-tmp[k];}if(in.read()!=-1)throw new IOException("Trailing data");
  }
 }
 private float axis(float x){int i=0;while(i<23&&x>nodes[i+1])i++;return i+(x-nodes[i])/(nodes[i+1]-nodes[i]);}
 private void baseAt(float r,float g,float b,float[] out){interp(axis(r),axis(g),axis(b),25,out,false);normalize(out);}
 private void interp(float r,float g,float b,int n,float[] out,boolean add){int x=Math.min(n-2,(int)r),y=Math.min(n-2,(int)g),z=Math.min(n-2,(int)b);float a=r-x,c=g-y,d=b-z;if(!add)java.util.Arrays.fill(out,0);for(int i=0;i<2;i++)for(int j=0;j<2;j++)for(int k=0;k<2;k++){float w=(i==0?1-a:a)*(j==0?1-c:c)*(k==0?1-d:d);int off=(((x+i)*n+y+j)*n+z+k)*6;for(int l=0;l<6;l++)out[l]+=w*(add?residual[(index[off/6]&65535)*6+l]:(base[off+l]&255)/255f);}}
 private static void normalize(float[] out){float sum=0;for(int k=0;k<6;k++){out[k]=Math.max(0,out[k]);sum+=out[k];}if(sum<=0)throw new IllegalStateException("Empty mixture");for(int k=0;k<6;k++)out[k]/=sum;}
 public void coverage(float r,float g,float b,float[] out){if(out.length!=6||!Float.isFinite(r)||!Float.isFinite(g)||!Float.isFinite(b)||Math.min(r,Math.min(g,b))<0||Math.max(r,Math.max(g,b))>63)throw new IllegalArgumentException();baseAt(r,g,b,out);interp(r,g,b,64,out,true);if(r==g&&g==b)for(int k=2;k<6;k++)out[k]=0;normalize(out);}
 public static void main(String[] args)throws Exception{ContinuousV3Sparse d=new ContinuousV3Sparse(new FileInputStream(args[0]));float[] v=new float[6];long t=System.nanoTime();try(DataOutputStream o=new DataOutputStream(new BufferedOutputStream(new FileOutputStream(args[1])))){for(int r=0;r<64;r++)for(int g=0;g<64;g++)for(int b=0;b<64;b++){d.coverage(r,g,b,v);for(float x:v)o.writeFloat(x);}}System.out.println("262144 grid decodes and output: "+(System.nanoTime()-t)/1e6+" ms");}
}
