// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Preserve lavender reflections and blue-violet separation in cool, shaded
 * scenes, while keeping neutral targets, bright glints and warm hues intact. */
final class IdealVioletReflection {
    private IdealVioletReflection(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,blue=0,violet=0,green=0,red=0,gold=0,skin=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            }
        }
        return n>0&&100L*dark>=5L*n&&100L*dark<=30L*n&&100L*bright>=10L*n&&100L*bright<=45L*n
            &&100L*violet>=15L*n&&100L*violet<=40L*n&&100L*blue>=50L*n
            &&100L*muted>=15L*n&&100L*muted<=55L*n&&100L*cyan<25L*n
            &&100L*red<5L*n&&100L*gold<5L*n&&100L*skin<5L*n&&100L*green<5L*n;
    }
    static float blueMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-12)/30f)*ramp((b-g-5)/20f)*ramp((g-r+5)/20f)*ramp((y-22)/33f)*ramp((247-y)/30f);
    }
    static float violetMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g+3)/16f)*ramp((b-g-5)/20f)*ramp((b-r+9)/20f)*ramp((y-45)/35f)*ramp((249-y)/30f);
    }
    static int target(int t,int c,int[][] pal){
        float blue=blueMask(c),violet=violetMask(c),f=.15f*blue,f2=.04f*violet;
        int l=t>>16&255,u=t>>8&255,z=t&255;
        float dl=12f*Math.max(blue,violet),mix=Math.max(f,f2);
        return Ultra.rgb(Render.clip(Math.round(l+dl)),Render.clip(Math.round(u+(pal[4][1]-u)*mix-10f*Math.max(blue,violet))),Render.clip(Math.round(z+(pal[4][2]-z)*mix+2f*violet)));
    }
    static byte[] raster(int[] pixels,Panel ideal){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        if(IdealHighKeyVivid.accepts(pixels,w,h))return IdealHighKeyVivid.raster(pixels,ideal);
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
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=0.65f*Math.max(blueMask(c),violetMask(c))*ramp((35-Math.max(g1,g2))/30f);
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
