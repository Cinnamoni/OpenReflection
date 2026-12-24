// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Keep subtly colored neutral washes clean and luminous without removing
 * the underlying source texture. Blend opponent coordinates toward the
 * calibrated neutral axis, and compact the residual only on smooth areas. */
final class IdealNeutralWash {
    private IdealNeutralWash(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,blue=0,green=0,gold=0,red=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(span<12)neutral++;
                if(span<38)muted++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
            }
        }
        return n>0&&100L*dark<8L*n&&100L*bright>=15L*n&&100L*bright<=50L*n
            &&100L*neutral>=40L*n&&100L*neutral<=85L*n&&100L*muted>=85L*n
            &&100L*blue<12L*n&&100L*green<8L*n&&100L*gold<10L*n&&100L*red<5L*n;
    }
    static float mask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((40-Cartoon.spread(r,g,b))/32f)*ramp((y-28)/42f)*ramp((246-y)/30f);
    }
    static int target(int t,int c,int[][]pal){
        int l=t>>16&255,u=t>>8&255,z=t&255;float mask=mask(c),mix=.24f*mask;
        float f=Math.max(0,Math.min(1,(l-pal[0][0])/(float)Math.max(1,pal[1][0]-pal[0][0])));
        float nu=pal[0][1]+f*(pal[1][1]-pal[0][1]),nv=pal[0][2]+f*(pal[1][2]-pal[0][2]);
        return Ultra.rgb(Render.clip(Math.round(l+5f*mask)),Render.clip(Math.round(u+(nu-u)*mix)),Render.clip(Math.round(z+(nv-z)*mix)));
    }
    static byte[] raster(int[] pixels,Panel ideal){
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
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,4);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=.70f*mask(c)*ramp((35-Math.max(g1,g2))/30f);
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
