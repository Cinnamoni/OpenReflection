// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Improve saturated blue daylight gradients and sunlit cloud separation.
 * Retain the independent Ideal cyan lift; correct the opponent coordinates
 * in cool chromatic sky, brighten the cloud shoulder, and diffuse smoothly
 * without softening fine edges. Preserve existing specialized routes. */
final class IdealCloudSky {
    private IdealCloudSky(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,neutral=0,cyan=0,blue=0,green=0,red=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),spread=Cartoon.spread(r,g,b);
                n++;
                if(l<65)dark++;
                if(l<35)deep++;
                if(l>185)bright++;
                if(spread<38)muted++;
                if(spread<12)neutral++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>32&&r-b>35&&l>48)red++;
            }
        }
        return n>0&&100L*blue>=55L*n&&100L*bright>=15L*n&&100L*bright<=45L*n
            &&100L*dark<=25L*n&&100L*deep<=6L*n&&100L*cyan>=15L*n&&100L*cyan<=50L*n
            &&100L*muted<=30L*n&&100L*neutral<=15L*n&&100L*green<20L*n&&100L*red<5L*n;
    }
    static float skyMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-12)/30f)*ramp((g-r-4)/20f)*ramp((b-g-3)/24f)*ramp((y-22)/30f)*ramp((248-y)/27f);
    }
    static int target(int t,int c){
        float f=skyMask(c);
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float cloud=ramp((y-145)/45f)*ramp((248-y)/25f)*ramp((b-r-2)/18f)*ramp((65-(b-r))/25f);
        float dl=24*cloud,du=-15*f,dv=-15*f;
        return Ultra.rgb(Render.clip(Math.round((t>>16&255)+dl)),Render.clip(Math.round((t>>8&255)+du)),Render.clip(Math.round((t&255)+dv)));
    }
    static byte[] raster(int[] pixels,Panel ideal,int scene){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0;
                int t=target(ideal.mapped(IdealTone.cyanTargetInput(c,scene)),c);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=.45f*skyMask(c)*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
                if(f>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }

}
