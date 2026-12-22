// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Complementary source-referred neutral shadow recovery for calibrated Skipper hybrids.
 * Coherent near-neutral shadow cores activate a feathered five-ink mixture.
 * Existing warm and cool scene recovery remain the fallback.
 */
final class NeutralShadowRecovery {
    private static final int[] INK={0,2,3,5,4,1}; // black, yellow, red, green, blue, white
    private static float unit(float x){return Math.max(0,Math.min(1,x));}
    private static float ramp(float x){float t=unit(x);return t*t*(3-2*t);}
    private static float U(float r,float g){return r-g;}
    private static float V(float r,float g,float b){return b-(r+g)*.5f;}

    private static final class Mix5 {
        final float[] y=new float[5],u=new float[5],v=new float[5];
        final float[] a=new float[10],b=new float[10],f=new float[10],cost=new float[10];
        final int[] first=new int[10],last=new int[10];
        Mix5(Panel p){
            for(int j=0;j<5;j++){
                int n=INK[j],r=p.component(n,0),g=p.component(n,1),b=p.component(n,2);
                y[j]=(54*r+183*g+19*b)/256f;u[j]=U(r,g);v[j]=V(r,g,b);
            }
        }
        boolean at(int target,int source,float sourceHue,float bluePenalty,float[] result){
            return at(target,source,sourceHue,bluePenalty,result,0);
        }
        boolean at(int target,int source,float sourceHue,float bluePenalty,float[] result,float paper){
            int R=target>>16&255,G=target>>8&255,B=target&255;
            int sr=source>>16&255,sg=source>>8&255,sb=source&255;
            float Y=(54*R+183*G+19*B)/256f,
                U=U(R,G)*(1-sourceHue)+U(sr,sg)*sourceHue,
                V=V(R,G,B)*(1-sourceHue)+V(sr,sg,sb)*sourceHue;
            if(paper>0){Y=(Y-255*paper)/(1-paper);U/=1-paper;V/=1-paper;}
            // Penalize excessive isolated blue only when original hue is warm.
            float blueCost=bluePenalty*(1-ramp((sb-sr-2)/20f));
            int n=0;
            for(int i=0;i<5;i++)for(int j=i+1;j<5;j++){
                if(Y<Math.min(y[i],y[j])||Y>Math.max(y[i],y[j])||y[i]==y[j])continue;
                float w=unit((Y-y[i])/(y[j]-y[i]));
                a[n]=u[i]+w*(u[j]-u[i]);b[n]=v[i]+w*(v[j]-v[i]);f[n]=w;
                first[n]=i;last[n]=j;
                cost[n]=(1-w)*variance(i,Y,U,V,blueCost)+w*variance(j,Y,U,V,blueCost);
                n++;
            }
            Arrays.fill(result,0);
            if(n==0){
                int nearest=0;
                for(int i=1;i<5;i++)if(Math.abs(Y-y[i])<Math.abs(Y-y[nearest]))nearest=i;
                result[nearest]=1;return false;
            }
            float best=Float.POSITIVE_INFINITY;int bi=-1,bj=0,bk=0;float aa=0,bb=0;
            for(int i=0;i<n;i++)for(int j=i+1;j<n;j++)for(int k=j+1;k<n;k++){
                float x=a[j]-a[i],y=b[j]-b[i],z=a[k]-a[i],w=b[k]-b[i];float det=x*w-y*z;
                if(Math.abs(det)<.0001f)continue;
                float alpha=((U-a[i])*w-(V-b[i])*z)/det,beta=(x*(V-b[i])-y*(U-a[i]))/det;
                if(alpha>=0&&beta>=0&&alpha+beta<=1){
                    float c=cost[i]*(1-alpha-beta)+alpha*cost[j]+beta*cost[k];
                    if(c<best){best=c;bi=i;bj=j;bk=k;aa=alpha;bb=beta;}
                }
            }
            if(bi>=0){add(result,bi,1-aa-bb);add(result,bj,aa);add(result,bk,bb);return true;}
            best=Float.POSITIVE_INFINITY;int p=0,q=0;float right=0;
            for(int i=0;i<n;i++)for(int j=i;j<n;j++){
                float x=a[j]-a[i],y=b[j]-b[i],den=x*x+y*y;
                float k=den==0?0:unit(((U-a[i])*x+(V-b[i])*y)/den);
                float dx=a[i]+k*x-U,dy=b[i]+k*y-V;
                float d=dx*dx+dy*dy+.0003f*((1-k)*cost[i]+k*cost[j]);
                if(d<best){best=d;p=i;q=j;right=k;}
            }
            add(result,p,1-right);add(result,q,right);return false;
        }
        float variance(int i,float Y,float U,float V,float penalty){
            float dy=y[i]-Y,du=u[i]-U,dv=v[i]-V;
            return dy*dy+du*du*.40f+dv*dv*.40f+(i==4?penalty:0);
        }
        void add(float[] out,int i,float w){out[first[i]]+=w*(1-f[i]);out[last[i]]+=w*f[i];}
    }


    private static boolean strict(int c){
      int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
      int spread=Cartoon.spread(r,g,b);
      return l>=18&&l<=109&&spread>=2&&spread<=10;
    }
    static float apply(int[] source,int[] target,int[] pixels,byte[] raw,int w,Panel panel,float cool){
      // This complementary guard only handles near-neutral daylight shadows;
      // the existing validated cool-scene pipeline remains byte identical.
      if(cool>=1)return 0;
      int h=source.length/w,r=Math.max(1,Math.round(w*6/1200f));
      if(w<=2*r||h<=2*r)return 0;
      int[] columns=new int[w];byte[] distance=new byte[source.length];
      Arrays.fill(distance,(byte)127);
      int area=(2*r+1)*(2*r+1),seed=0,content=0;
      for(int i=0;i<source.length;i++){
        if((i&4095)==0)FrameTools.checkpoint(0);
        if((source[i]&0xffffff)!=0xffffff)content++;
      }
      for(int yy=0;yy<2*r;yy++)for(int x=0;x<w;x++)if(strict(source[yy*w+x]))columns[x]++;
      for(int y=r;y<h-r;y++){
        FrameTools.checkpoint(y);
        for(int x=0;x<w;x++)if(strict(source[(y+r)*w+x]))columns[x]++;
        int count=0;
        for(int x=0;x<w;x++){
          count+=columns[x];if(x>2*r)count-=columns[x-2*r-1];
          if(x>=2*r&&count>=area*.70f){
            int i=y*w+x-r;if(strict(source[i])){distance[i]=0;seed++;}
          }
        }
        for(int x=0;x<w;x++)if(strict(source[(y-r)*w+x]))columns[x]--;
      }
      float confidence=content==0?0:ramp((seed/(float)content-.045f)/.035f);
      confidence*=1-cool;
      if(confidence==0||seed==0)return confidence;
      for(int y=0;y<h;y++){
        FrameTools.checkpoint(y);
        for(int x=0;x<w;x++){int i=y*w+x,n=distance[i];
          if(x>0)n=Math.min(n,distance[i-1]+1);if(y>0)n=Math.min(n,distance[i-w]+1);
          distance[i]=(byte)n;}
      }
      for(int y=h-1;y>=0;y--){
        FrameTools.checkpoint(y);
        for(int x=w-1;x>=0;x--){int i=y*w+x,n=distance[i];
          if(x+1<w)n=Math.min(n,distance[i+1]+1);if(y+1<h)n=Math.min(n,distance[i+w]+1);
          distance[i]=(byte)n;}
      }
      // Scale the feather distance with native / preview width. Distance is
      // stored in a byte, so the supported outer radius must remain below 127.
      int inner=Math.min(92,Math.max(3,Math.round(w*28/1200f)));
      int outer=inner+Math.min(126-inner,Math.max(4,Math.round(w*35/1200f)));
      Mix5 mix=new Mix5(panel);
      final float sourceHue=.92f,penalty=850f;
      final int stride=6;
      float[] row=new float[(w+2)*stride],next=new float[row.length],prob=new float[stride],full=new float[5];
      for(int y=0;y<h;y++){
        FrameTools.checkpoint(y);
        int dir=(y&1)==0?1:-1;
        for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
          int i=y*w+x,n=distance[i];if(n>=outer)continue;
          int s=source[i],r0=s>>16&255,g=s>>8&255,b=s&255,light=Quality.luma(s),spread=Cartoon.spread(r0,g,b);
          float fade=confidence*ramp((outer-n)/(float)(outer-inner))*ramp((light-12)/12f)*
            ramp((137-light)/22f)*ramp((55-spread)/20f);
          // A warm/chromatic source along the edge should retain its intended colour.
          if(fade<=.00001f)continue;
          int original=Vision.ink(raw,i);
          if(original==1&&light<62&&x>0&&x<w-1&&y>0&&y<h-1){
            int hi=0;for(int oy=-1;oy<=1;oy++)for(int ox=-1;ox<=1;ox++)hi=Math.max(hi,Quality.luma(source[i+oy*w+ox]));
            if(hi<100)fade=1;
          }
          int t=target[i],R=t>>16&255,G=t>>8&255,B=t&255;
          float delta=Math.max(0,Math.min(29,(light-Quality.luma(t))*1f));
          // Try the five non-white pigment hull first. Allow only the minimum
          // necessary paper fraction in brighter charcoal highlights (not shadows).
          float paper=0;
          int desired=Ultra.rgb(Render.clip(Math.round(R+delta)),Render.clip(Math.round(G+delta)),Render.clip(Math.round(B+delta)));
          boolean feasible=mix.at(desired,s,sourceHue,penalty,full);
          if(!feasible&&light>79){
            float cap=.10f*ramp((light-79)/22f);
            for(float k=.01f;k<=cap+.0099f;k+=.01f){
              paper=Math.min(k,cap);
              if(mix.at(desired,s,sourceHue,penalty,full,paper)||paper>=cap)break;
            }
          }
          Arrays.fill(prob,0);int originalSlot=5;
          for(int j=0;j<5;j++){prob[j]=full[j]*fade*(1-paper);if(INK[j]==original)originalSlot=j;}
          prob[5]=fade*paper;prob[originalSlot]+=1-fade;
          int q=stride*(x+1),win=0;float best=-100;
          for(int j=0;j<stride;j++){
            float score=prob[j]+row[q+j]+.08f*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);
            if(j==4&&prob[j]<.8f){
              if(x-dir>=0&&x-dir<w&&Vision.ink(raw,i-dir)==4)score-=.16f;
              if(y>0&&Vision.ink(raw,i-w)==4)score-=.16f;
            }
            if(prob[j]>.0001f&&score>best){best=score;win=j;}
          }
          for(int j=0;j<stride;j++){
            float e=Math.max(-1,Math.min(1,prob[j]+row[q+j]-(j==win?1:0)));
            row[q+dir*stride+j]+=e*(7f/16);next[q-dir*stride+j]+=e*(3f/16);
            next[q+j]+=e*(5f/16);next[q+dir*stride+j]+=e*(1f/16);
          }
          int ink=INK[win],shift=(1-i%2)*4;
          raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[ink]<<shift));pixels[i]=Photo.palette[ink];
        }
        float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
      }
      return confidence;
    }
    private NeutralShadowRecovery(){}
}
