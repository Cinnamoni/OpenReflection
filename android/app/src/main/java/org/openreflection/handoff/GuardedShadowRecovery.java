// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Scene-aware shadow recovery for calibrated six-pigment Skipper hybrids.
 * Warm scenes retain the original blue-free correction. In a coherent cool
 * night scene, preserve source hue and feather five non-white ink fractions.
 */
final class GuardedShadowRecovery {
    private static final int[] INK={0,2,3,5,4,1}; // black, yellow, red, green, blue, white
    private static float unit(float x){return Math.max(0,Math.min(1,x));}
    private static float ramp(float x){float t=unit(x);return t*t*(3-2*t);}
    private static float U(float r,float g){return r-g;}
    private static float V(float r,float g,float b){return b-(r+g)*.5f;}

    // Scale the sampling interval and neighbourhood with the preview width;
    // the 1200-pixel native raster uses the verified 8/6-pixel sampling.
    static float confidence(int[] source,int w){
        int h=source.length/w,total=0,cool=0;
        int step=Math.max(1,Math.round(w*8/1200f));
        int reach=Math.max(1,Math.round(w*6/1200f)),margin=Math.max(step,reach);
        for(int y=margin;y<h-margin;y+=step){
            FrameTools.checkpoint(y);
            for(int x=margin;x<w-margin;x+=step){
                int i=y*w+x,c=source[i];
                if((c&0xffffff)==0xffffff)continue; // aspect-fit paper
                total++;
                int r=c>>16&255,g=c>>8&255,b=c&255;
                if(Quality.luma(c)>100||b-r<=14||b-g<=4)continue;
                int gap=Math.max(Math.max(RegionalDetail.gap(c,source[i-reach]),RegionalDetail.gap(c,source[i+reach])),
                    Math.max(RegionalDetail.gap(c,source[i-reach*w]),RegionalDetail.gap(c,source[i+reach*w])));
                if(gap<15)cool++;
            }
        }
        return total==0?0f:ramp(((float)cool/total-.065f)/.095f);
    }

    // The former opt-in portrait recipe is now automatic. Require a small
    // but meaningful population of plausible skin colours in addition to
    // the already established cool-scene gate. This avoids applying the
    // recovery to isolated warm glints in landscapes and neon signage.
    static boolean portraitScene(int[] source,int w){
        int h=source.length/w,step=Math.max(1,Math.round(w*4/1200f)),total=0,skin=0;
        for(int y=0;y<h;y+=step){
            FrameTools.checkpoint(y);
            for(int x=0;x<w;x+=step){
                int c=source[y*w+x];if((c&0xffffff)==0xffffff)continue;
                total++;
                int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),rg=r-g,gb=g-b;
                if(rg>12&&rg<65&&gb>5&&gb<45&&l>=90&&l<=210&&r-b<100)skin++;
            }
        }
        return total>0&&skin*200L>=total; // at least 0.5% of visible image
    }

    // Slice the five non-white pigment hull at calibrated lightness. Preserve
    // both opponent axes and choose a low-variance feasible mixture.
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
        void at(int target,int source,float sourceHue,float bluePenalty,float[] result){
            int R=target>>16&255,G=target>>8&255,B=target&255;
            int sr=source>>16&255,sg=source>>8&255,sb=source&255;
            float Y=(54*R+183*G+19*B)/256f,
                U=U(R,G)*(1-sourceHue)+U(sr,sg)*sourceHue,
                V=V(R,G,B)*(1-sourceHue)+V(sr,sg,sb)*sourceHue;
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
                result[nearest]=1;return;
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
            if(bi>=0){add(result,bi,1-aa-bb);add(result,bj,aa);add(result,bk,bb);return;}
            best=Float.POSITIVE_INFINITY;int p=0,q=0;float right=0;
            for(int i=0;i<n;i++)for(int j=i;j<n;j++){
                float x=a[j]-a[i],y=b[j]-b[i],den=x*x+y*y;
                float k=den==0?0:unit(((U-a[i])*x+(V-b[i])*y)/den);
                float dx=a[i]+k*x-U,dy=b[i]+k*y-V;
                float d=dx*dx+dy*dy+.0003f*((1-k)*cost[i]+k*cost[j]);
                if(d<best){best=d;p=i;q=j;right=k;}
            }
            add(result,p,1-right);add(result,q,right);
        }
        float variance(int i,float Y,float U,float V,float penalty){
            float dy=y[i]-Y,du=u[i]-U,dv=v[i]-V;
            return dy*dy+du*du*.40f+dv*dv*.40f+(i==4?penalty:0);
        }
        void add(float[] out,int i,float w){out[first[i]]+=w*(1-f[i]);out[last[i]]+=w*f[i];}
    }

    static void correctSkin(int[] source,int[] mapped,int w,float scene,int strength){
        if(scene<=0)return;
        int h=source.length/w;
        float amount=.60f*unit(strength/100f);
        int reach=Math.max(1,Math.round(w*3/1200f));
        for(int y=reach;y<h-reach;y++){
            FrameTools.checkpoint(y);
            for(int x=reach;x<w-reach;x++){
                int i=y*w+x,s=source[i],t=mapped[i];
                int r=s>>16&255,g=s>>8&255,b=s&255,l=Quality.luma(s),
                    R=t>>16&255,G=t>>8&255,B=t&255;
                int spread=r-b,rg=r-g,gb=g-b;
                if(rg<=8||gb<=0||l<75||l>225||spread>120)continue;
                int gap=Math.max(Math.max(RegionalDetail.gap(s,source[i-reach]),RegionalDetail.gap(s,source[i+reach])),
                    Math.max(RegionalDetail.gap(s,source[i-w*reach]),RegionalDetail.gap(s,source[i+w*reach])));
                float skin=ramp((rg-8)/12f)*ramp((80-rg)/20f)*ramp((gb-1)/8f)*ramp((56-gb)/15f)
                    *ramp((l-75)/30f)*ramp((225-l)/25f)*ramp((110-spread)/25f)
                    *ramp((42-gap)/20f);
                float deficit=ramp((l-Quality.luma(t)-6)/22f);
                float excess=ramp(((R-G)-rg-4)/20f);
                float wgt=amount*scene*skin*deficit*excess;
                if(wgt>0)mapped[i]=Ultra.rgb(Math.round(R+(r-R)*wgt),Math.round(G+(g-G)*wgt),Math.round(B+(b-B)*wgt));
            }
        }
    }

    // The two endpoints are the unchanged legacy pass and the validated cool
    // scene pass. In between, crossfade their native ink choices spatially
    // instead of abruptly abandoning wicker/shadow recovery at a threshold.
    static void apply(int[] source,int[] target,int[] pixels,byte[] raw,int w,Panel panel,float scene){
        apply(source,target,pixels,raw,w,panel,scene,false);
    }
    static void apply(int[] source,int[] target,int[] pixels,byte[] raw,int w,Panel panel,float scene,boolean sageGuard){
        if(scene<=0){
            SkipperShadowMix.apply(source,target,pixels,raw,w,panel,sageGuard);
            return;
        }
        byte[] legacy=null;
        if(scene<1){
            legacy=raw.clone();
            SkipperShadowMix.apply(source,target,pixels,legacy,w,panel,sageGuard);
        }
        coolPass(source,target,pixels,raw,w,panel);
        if(legacy!=null){
            int h=source.length/w;
            for(int y=0;y<h;y++){
                FrameTools.checkpoint(y);
                for(int x=0;x<w;x++){
                    int i=y*w+x,shift=(1-i%2)*4;
                    if(Regional.GrayNoise.at(x+27,y+43)>=scene)
                        raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(legacy[i/2]&(15<<shift)));
                    pixels[i]=Photo.palette[Vision.ink(raw,i)];
                }
            }
        }
    }

    private static void coolPass(int[] source,int[] target,int[] pixels,byte[] raw,int w,Panel panel){
        int h=source.length/w;
        Mix5 mix=new Mix5(panel);
        final int stride=6;
        float[] row=new float[(w+2)*stride],next=new float[row.length],prob=new float[stride],fullMix=new float[5];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],sr=c>>16&255,sg=c>>8&255,sb=c&255;
                int light=Quality.luma(c),spread=Cartoon.spread(sr,sg,sb);
                // Feather eligibility itself; no contour at a hard lightness
                // threshold, and no competing mixture over real cool hues.
                float fade=ramp((light-14)/10f)*ramp((119-light)/24f)
                    *ramp((70-spread)/20f)*ramp((22-(sg-Math.max(sr,sb)))/10f);
                float coolGuard=ramp((sb-sr-6)/8f)*ramp((sb-sg)/4f);
                fade*=1-coolGuard;
                int original=Vision.ink(raw,i);
                // Isolated white in deep shadow is not a glint. Preserve
                // highlights and their immediate neighbours.
                if(original==1&&light<62&&x>0&&x<w-1&&y>0&&y<h-1){
                    int hi=0;
                    for(int oy=-1;oy<=1;oy++)for(int ox=-1;ox<=1;ox++)
                        hi=Math.max(hi,Quality.luma(source[i+oy*w+ox]));
                    if(hi<100)fade=1;
                }
                if(fade<=.00001f)continue;
                mix.at(target[i],c,.85f,850f,fullMix);
                Arrays.fill(prob,0);
                int slot=5;
                for(int j=0;j<5;j++){
                    prob[j]=fullMix[j]*fade;
                    if(INK[j]==original)slot=j;
                }
                prob[slot]+=1-fade;
                int q=stride*(x+1),win=0;float best=-100;
                for(int j=0;j<stride;j++){
                    float score=prob[j]+row[q+j]+.08f*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);
                    if(prob[j]>.0001f&&score>best){best=score;win=j;}
                }
                // Diffuse probability residuals, not RGB after independently
                // dropping dots. Blend first so boundaries remain smooth.
                for(int j=0;j<stride;j++){
                    float e=Math.max(-1,Math.min(1,prob[j]+row[q+j]-(j==win?1:0)));
                    row[q+dir*stride+j]+=e*(7f/16);
                    next[q-dir*stride+j]+=e*(3f/16);next[q+j]+=e*(5f/16);next[q+dir*stride+j]+=e*(1f/16);
                }
                int ink=INK[win],shift=(1-i%2)*4;
                raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[ink]<<shift));
                pixels[i]=Photo.palette[ink];
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
    }

    private GuardedShadowRecovery(){}
}
