// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Calibrated serpentine diffusion with flat-only ink-choice jitter. */
final class SkipperHybrid {
    static final int BALANCED=106,STRONGER=107;
    static final String BALANCED_NAME="Skipper Balanced",STRONGER_NAME="Skipper Stronger Fills";
    private static final int[] DX={1,-1,0,1},DY={0,1,1,1};
    private static final float[] FS={7f/16,3f/16,5f/16,1f/16},APPROX={.5f,.25f,.25f,0};

    static boolean valid(int mode){return mode==BALANCED||mode==STRONGER;}
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}

    static byte[] raster(int[] source,Panel panel,int mode,int strength,int cutoff){
        int w=FrameTools.width(source),h=source.length/w;
        int[] mapped=new int[source.length],pixels=new int[source.length];
        byte[] allowance=new byte[source.length],raw=new byte[source.length/2];
        for(int i=0;i<source.length;i++){
            if((i&4095)==0)FrameTools.checkpoint(0);
            mapped[i]=panel.linearCameraTarget(source[i]);
            allowance[i]=(byte)RegionalMixture.greenScreenAllowance(source[i]);
        }
        float[] row=new float[3*(w+2)],next=new float[row.length],rgb=new float[3],error=new float[3];
        float power=strength/100f;
        int amplitude=mode==STRONGER?25:14;
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=3*(x+1),t=mapped[i],s=source[i],key=0;
                int l=Quality.luma(t),green=(t>>8&255)-Math.max(t>>16&255,t&255);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-k*8)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                float jitter=0;
                if(x>4&&y>4&&x<w-5&&y<h-5){
                    int a=source[i-4],b=source[i+4],u=source[i-4*w],d=source[i+4*w];
                    int span=Math.max(RegionalDetail.gap(a,b),RegionalDetail.gap(u,d));
                    int centre=Math.max(Math.max(RegionalDetail.gap(a,s),RegionalDetail.gap(b,s)),
                        Math.max(RegionalDetail.gap(u,s),RegionalDetail.gap(d,s)));
                    jitter=(Regional.GrayNoise.at(x+17,y+31)-.5f)*amplitude
                        *ramp((11-span)/8f)*ramp((14-centre)/9f)*ramp((l-44)/26f)
                        *ramp((236-l)/25f)*ramp((10-green)/7f);
                    if(jitter!=0){
                        key=0;
                        for(int k=0;k<3;k++)key=(key<<6)|(Render.clip((int)(rgb[k]+jitter))>>2);
                    }
                }
                int ink=panel.choose(key);
                if(SpectraRange.neutral(s)){
                    float light=(54*rgb[0]+183*rgb[1]+19*rgb[2])/256f;
                    if((s&0xffffff)==0)light=0;
                    if((s&0xffffff)==0xffffff)light=255;
                    Arrays.fill(rgb,light);
                    ink=light+jitter>=127.5f?1:0;
                }
                pixels[i]=Photo.palette[ink];
                raw[i/2]|=(byte)(Photo.codes[ink]<<((1-i%2)*4));
                float blend=0;
                if(x>=5&&x+5<w&&y>=5&&y+5<h){
                    int gap=Math.max(Math.max(RegionalDetail.gap(s,source[i-1]),RegionalDetail.gap(s,source[i+1])),
                        Math.max(RegionalDetail.gap(s,source[i-w]),RegionalDetail.gap(s,source[i+w])));
                    blend=.60f*ramp((42-gap)/20f)*ramp((9-green)/6f);
                }
                // Diffuse the unperturbed residual; jitter only chooses the ink.
                for(int k=0;k<3;k++)error[k]=rgb[k]-panel.component(ink,k);
                float base=1-blend;
                for(int n=0;n<4;n++){
                    int dx=dir*DX[n],dy=DY[n];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float weight=(base*FS[n]+blend*APPROX[n])*power;
                    float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+3*dx+k]+=weight*error[k];
                }
            }
            float[] swap=row;row=next;next=swap;Arrays.fill(next,0);
        }
        if(strength>=70){
            cutoff=Regional.cutoff(cutoff);
            new RegionalMixture(mapped,mapped,w,cutoff,panel,false,0,true)
                .screen(pixels,raw,strength,cutoff,allowance);
        }
        System.arraycopy(pixels,0,source,0,pixels.length);
        return raw;
    }

    private SkipperHybrid(){}
}
