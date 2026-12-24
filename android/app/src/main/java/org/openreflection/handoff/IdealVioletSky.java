// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Independent spectral finishing for luminous, strongly chromatic violet
 * skies. A bounded monotone luminance expansion, local glint contrast
 * protection and normalized compact diffusion preserve light particles
 * and reduce grain in flat clouds, without touching camera palettes. */
final class IdealVioletSky {
    private IdealVioletSky(){}
    private static float ramp(float x){
        float t=Math.max(0,Math.min(1,x));
        return t*t*(3-2*t);
    }
    static int route(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,violet=0,blue=0,muted=0,skin=0,gold=0,red=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
            }
        }
        if(!(n>0&&100L*dark<5L*n&&100L*bright>=15L*n&&100L*violet>=42L*n
            &&100L*blue>=55L*n&&100L*muted<25L*n&&100L*skin<2L*n
            &&100L*gold<2L*n&&100L*red<3L*n))return 0;
        int texture=0;
        for(int y=top+step;y<bottom-step;y+=step)for(int x=left+step;x<right-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
            if(l<=25||l>=240)continue;
            int gap=0;
            for(int j=0;j<4;j++){
                int v=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
                gap=Math.max(gap,Math.max(Math.abs(r-(v>>16&255)),Math.max(Math.abs(g-(v>>8&255)),Math.abs(b-(v&255)))));
            }
            if(gap>25)texture++;
        }
        // More restrained highlight-neighborhood hold in busy scenes.
        return 100L*texture>35L*n?3:4;
    }
    static int target(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float lift=Math.min(48*ramp((y-55)/40f),.82f*(255-y));
        float add=lift*.25f,f=lift*.75f/Math.max(1,255-y);
        return Ultra.rgb(Render.clip(Math.round(r+add+(255-r)*f)),
            Render.clip(Math.round(g+add+(255-g)*f)),Render.clip(Math.round(b+add+(255-b)*f)));
    }
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    static byte[] raster(int[] pixels,Panel ideal,int route){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        byte[] raw=new byte[pixels.length/2];
        // Retain source values during neighborhood tests, then fill the
        // same preview raster expected by the Lab and thumbnail callers.
        float[][] rows=new float[3][(w+4)*3];float[]rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+2)*3,c=pixels[i],adj=target(c),key=0;
                int yy=Quality.luma(c),mx=yy;
                if(x>0)mx=Math.max(mx,Quality.luma(pixels[i-1]));
                if(x<w-1)mx=Math.max(mx,Quality.luma(pixels[i+1]));
                if(y>0)mx=Math.max(mx,Quality.luma(pixels[i-w]));
                if(y<h-1)mx=Math.max(mx,Quality.luma(pixels[i+w]));
                if(x>1)mx=Math.max(mx,Quality.luma(pixels[i-2]));
                if(x<w-2)mx=Math.max(mx,Quality.luma(pixels[i+2]));
                if(y>1)mx=Math.max(mx,Quality.luma(pixels[i-2*w]));
                if(y<h-2)mx=Math.max(mx,Quality.luma(pixels[i+2*w]));
                float hold=(route*.18f)*ramp((mx-yy-18)/40f)*ramp((mx-180)/35f);
                int rr=Math.round((adj>>16&255)*(1-hold)+(c>>16&255)*hold),
                    gg=Math.round((adj>>8&255)*(1-hold)+(c>>8&255)*hold),
                    bb=Math.round((adj&255)*(1-hold)+(c&255)*hold);
                int t=ideal.mapped(Ultra.rgb(rr,gg,bb));
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+rows[0][q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=.70f*ramp((yy-75)/35f)*ramp((45-Math.max(g1,g2))/35f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-f);
                    for(int k=0;k<3;k++)rows[dy][q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
                if(f>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*f;
                    for(int k=0;k<3;k++)rows[dy][q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
            }
            float[] tmp=rows[0];rows[0]=rows[1];rows[1]=rows[2];rows[2]=tmp;Arrays.fill(tmp,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
