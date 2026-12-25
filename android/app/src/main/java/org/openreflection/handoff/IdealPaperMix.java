// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class IdealPaperMix{
 static final int[] I={0,1,3,4,5};
 static final int N=32;
 static final float[][] P=new float[5][3];
 static {for(int i=0;i<5;i++)for(int k=0;k<3;k++)P[i][k]=(Studio.PAPER[I[i]]>>(16-8*k)&255)/255f;}
 static int target(int t,int c,int[][]pal,float m,float amount){
  if(m==0||amount==0)return t;
  int r=c>>16&255,g=c>>8&255,b=c&255;float r0=r*(N-1)/255f,g0=g*(N-1)/255f,b0=b*(N-1)/255f;
  int rr=Math.min(N-2,(int)r0),gg=Math.min(N-2,(int)g0),bb=Math.min(N-2,(int)b0);
  float dr=r0-rr,dg=g0-gg,db=b0-bb,l=0,u=0,v=0;
  for(int a=0;a<8;a++){int x=(a>>2)&1,y=(a>>1)&1,z=a&1;float f=(x==1?dr:1-dr)*(y==1?dg:1-dg)*(z==1?db:1-db);float[]w=IdealYellowGrid.data().weights[((rr+x)*N+gg+y)*N+bb+z];for(int j=0;j<5;j++){float h=f*w[j];l+=h*pal[I[j]][0];u+=h*pal[I[j]][1];v+=h*pal[I[j]][2];}}
  float f=m*amount;int L=t>>16&255,U=t>>8&255,V=t&255;
  return Ultra.rgb(Render.clip(Math.round(L+(l-L)*f)),Render.clip(Math.round(U+(u-U)*f)),Render.clip(Math.round(V+(v-V)*f)));
 }
}
