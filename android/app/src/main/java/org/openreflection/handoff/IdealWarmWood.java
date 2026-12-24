// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Restore warm, low-chroma earth/paper hues and cool material in bright
 * muted scenes; retain the independent gold calibration when active.
 * Compact transport only on flat target regions preserves painted grain. */
final class IdealWarmWood {
    private IdealWarmWood(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,neutral=0,cyan=0,blue=0,red=0,green=0,gold=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(span<38)muted++;
                if(span<12)neutral++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>7&&g-b>17&&l>100)gold++;
            }
        }
        return n>0&&100L*dark<=15L*n&&100L*bright>=25L*n&&100L*bright<=75L*n
            &&100L*muted>=65L*n&&100L*neutral>=15L*n&&100L*gold>=6L*n&&gold>=red
            &&100L*red<10L*n&&100L*green<8L*n&&100L*cyan<12L*n&&100L*blue<8L*n;
    }
    private static float tanMask(int c){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((g-b-3)/18f)*ramp((r-g+5)/12f)*ramp((45-(r-g))/25f)
            *ramp((yy-100)/40f)*ramp((252-yy)/30f);
    }
    private static float tealMask(int c){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((g-r-3)/16f)*ramp((b-r-3)/16f)*ramp((b-g+15)/20f)
            *ramp((yy-30)/35f)*ramp((160-yy)/40f);
    }
    static int target(int t,int c,int yellowY,int yellowZ,int blueY,int blueZ){
        float f=.18f*tanMask(c),f2=.20f*tealMask(c);
        int u=t>>8&255,v=t&255;
        return Ultra.rgb(t>>16&255,
            Render.clip(Math.round(u+(yellowY-u)*f+(blueY-u)*f2)),
            Render.clip(Math.round(v+(yellowZ-v)*f+(blueZ-v)*f2)));
    }
    static byte[] raster(int[] pixels,Panel ideal,int route){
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
                int base=ideal.mapped(IdealLight.target(c));
                if(route>0)base=IdealGold.target(base,c,route,palette[2][1],palette[2][2]);
                int t=target(base,c,palette[2][1],palette[2][2],palette[4][1],palette[4][2]);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float blend=.4f*Math.max(tanMask(c),tealMask(c))*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-blend);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
                if(blend>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*blend;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
