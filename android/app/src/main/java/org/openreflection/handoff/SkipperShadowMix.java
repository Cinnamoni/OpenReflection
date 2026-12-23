// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Redistributes the ink mix in muted shadows where the raster is visibly bluer than its target. */
final class SkipperShadowMix {
 static final int[] INK={0,2,3,5}; // Photo palette positions: black, yellow, red, green.
 static float unit(float k){return Math.max(0,Math.min(1,k));}
 static float U(float r,float g){return r-g;}
 static float V(float r,float g,float b){return b-(r+g)*.5f;}

 static final class Mix {
  final float[] y=new float[4],u=new float[4],v=new float[4];
  final float[] a=new float[6],b=new float[6],f=new float[6];
  final int[] first=new int[6],last=new int[6];
  Mix(Panel p){
   for(int j=0;j<4;j++){
    int n=INK[j],r=p.component(n,0),g=p.component(n,1),b=p.component(n,2);
    y[j]=(54*r+183*g+19*b)/256f;u[j]=U(r,g);v[j]=V(r,g,b);
   }
  }
  // Slice the hull of the four permitted inks at the desired luma.
  // Project on its edges in opponent coordinates; don't give up lightness
  // just because the remaining inks cannot match exactly the same hue.
  void at(int target,float[] result){
   int R=target>>16&255,G=target>>8&255,B=target&255;
   float Y=(54*R+183*G+19*B)/256f,U=U(R,G),V=V(R,G,B)*.12f;
   int n=0;
   for(int i=0;i<4;i++)for(int j=i+1;j<4;j++){
    if(Y<Math.min(y[i],y[j])||Y>Math.max(y[i],y[j])||y[i]==y[j])continue;
    float w=unit((Y-y[i])/(y[j]-y[i]));
    a[n]=u[i]+w*(u[j]-u[i]);b[n]=(v[i]+w*(v[j]-v[i]))*.12f;
    first[n]=i;last[n]=j;f[n]=w;n++;
   }
   Arrays.fill(result,0);
   float best=Float.POSITIVE_INFINITY;int p=0,q=0;float right=0;
   if(n==0){result[0]=1;return;}
   for(int i=0;i<n;i++)for(int j=i+1;j<n;j++)for(int k=j+1;k<n;k++){
    float x=a[j]-a[i],y=b[j]-b[i],z=a[k]-a[i],w=b[k]-b[i];
    float det=x*w-y*z;
    if(Math.abs(det)<.0001f)continue;
    float alpha=((U-a[i])*w-(V-b[i])*z)/det,beta=(x*(V-b[i])-y*(U-a[i]))/det;
    if(alpha>=0&&beta>=0&&alpha+beta<=1){
     add(result,i,1-alpha-beta);add(result,j,alpha);add(result,k,beta);return;
    }
   }
   for(int i=0;i<n;i++)for(int j=i;j<n;j++){
    float x=a[j]-a[i],y=b[j]-b[i],den=x*x+y*y;
    float k=den==0?0:unit(((U-a[i])*x+(V-b[i])*y)/den);
    float dx=a[i]+k*x-U,dy=b[i]+k*y-V,dist=dx*dx+dy*dy;
    if(dist<best){best=dist;p=i;q=j;right=k;}
   }
   add(result,p,1-right);add(result,q,right);
  }
  void add(float[] out,int i,float weight){
   out[first[i]]+=weight*(1-f[i]);out[last[i]]+=weight*f[i];
  }
 }

    private static boolean eligible(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return y>=18&&y<=105&&b<=Math.max(r,g)+10&&g<=Math.max(r,b)+18
            &&Cartoon.spread(r,g,b)<=60;
    }

    private static void addRow(float[] cols,int[] blues,int[] target,byte[] raw,
                               float[] pigment,int w,int y,int sign){
        int k=y*w;
        for(int x=0;x<w;x++){
            int i=k+x,n=Vision.ink(raw,i),t=target[i];
            cols[x]+=sign*(pigment[n]-V(t>>16&255,t>>8&255,t&255));
            if(n==4)blues[x]+=sign;
        }
    }

    // Detect surplus blue on the first raster instead of hard-coding image
    // coordinates. Grow into nearby shadows and feather only the outside edge.
    static void apply(int[] source,int[] target,int[] pixels,byte[] raw,int w,Panel panel){
        apply(source,target,pixels,raw,w,panel,false);
    }
    static void apply(int[] source,int[] target,int[] pixels,byte[] raw,int w,Panel panel,boolean sageGuard){
        int h=source.length/w;
        int r=Math.max(2,Math.round(w*6/1200f));
        if(w<=2*r||h<=2*r)return;
        float[] pigment=new float[6];
        for(int n=0;n<6;n++)pigment[n]=V(panel.component(n,0),panel.component(n,1),panel.component(n,2));
        byte[] dist=new byte[source.length];Arrays.fill(dist,(byte)127);
        float[] col=new float[w];int[] blues=new int[w];
        int full=(2*r+1)*(2*r+1),seeds=0;
        for(int y=0;y<2*r;y++)addRow(col,blues,target,raw,pigment,w,y,1);
        for(int y=r;y<h-r;y++){
            FrameTools.checkpoint(y);
            addRow(col,blues,target,raw,pigment,w,y+r,1);
            float sum=0;int blue=0;
            for(int x=0;x<w;x++){
                sum+=col[x];blue+=blues[x];
                if(x>2*r){sum-=col[x-2*r-1];blue-=blues[x-2*r-1];}
                if(x>=2*r&&sum>=7*full&&blue*100>=14*full){
                    int i=y*w+x-r;
                    if(eligible(source[i])){dist[i]=0;seeds++;}
                }
            }
            addRow(col,blues,target,raw,pigment,w,y-r,-1);
        }
        if(seeds==0)return;
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            for(int x=0;x<w;x++){
                int i=y*w+x,n=dist[i];
                if(x>0)n=Math.min(n,dist[i-1]+1);
                if(y>0)n=Math.min(n,dist[i-w]+1);
                dist[i]=(byte)n;
            }
        }
        for(int y=h-1;y>=0;y--){
            FrameTools.checkpoint(y);
            for(int x=w-1;x>=0;x--){
                int i=y*w+x,n=dist[i];
                if(x+1<w)n=Math.min(n,dist[i+1]+1);
                if(y+1<h)n=Math.min(n,dist[i+w]+1);
                dist[i]=(byte)n;
            }
        }
        int inner=Math.max(4,Math.round(w*52/1200f)),outer=inner+Math.max(3,Math.round(w*23/1200f));
        Mix mix=new Mix(panel);
        float[] row=new float[(w+2)*4],next=new float[row.length],prob=new float[4];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,n=dist[i];
                if(n>=outer||!eligible(source[i]))continue;
                // Do not turn genuine muted green strands into an olive
                // patch by removing all blue from their pigment mix.
                if(sageGuard&&Regional.GrayNoise.at(x+43,y+29)<sageShield(source[i]))continue;
                if(n>inner){
                    float mixIn=(outer-n)/(float)(outer-inner);
                    mixIn=mixIn*mixIn*(3-2*mixIn);
                    if(Regional.GrayNoise.at(x+33,y+17)>=mixIn)continue;
                }
                mix.at(target[i],prob);
                int q=4*(x+1),win=0;float best=-100;
                for(int j=0;j<4;j++){
                    float score=prob[j]+row[q+j]+.08f*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);
                    if(prob[j]>.0001f&&score>best){best=score;win=j;}
                }
                for(int j=0;j<4;j++){
                    float e=Math.max(-1,Math.min(1,prob[j]+row[q+j]-(j==win?1:0)));
                    row[q+dir*4+j]+=e*(7f/16);
                    next[q-dir*4+j]+=e*(3f/16);next[q+j]+=e*(5f/16);next[q+dir*4+j]+=e*(1f/16);
                }
                int ink=INK[win],shift=(1-i%2)*4;
                raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[ink]<<shift));
                pixels[i]=Photo.palette[ink];
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
    }
    static float sageShield(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
        return ramp((g-r)/4f)*ramp((g-b)/5f)*ramp((55-span)/20f)*ramp((l-44)/24f);
    }
    private static float ramp(float v){float t=unit(v);return t*t*(3-2*t);}
    private SkipperShadowMix(){}
}
