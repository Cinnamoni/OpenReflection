// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Independent golden-hue compensation for bright, predominantly warm
 * artwork. The calibrated yellow pigment supplies the opponent target;
 * bounded interpolation cannot overshoot it. Pure white, dark materials
 * and green-dominant palettes are not changed. */
final class IdealGold {
    private IdealGold(){}
    private static float ramp(float x){
        float t=Math.max(0,Math.min(1,x));
        return t*t*(3-2*t);
    }
    static int route(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,gold=0,bright=0,green=0,dark=0,skin=0,blue=0,cyan=0,water=0,muted=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(l<65)dark++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(g-r>8&&b-r>10&&b>=g-4&&l>55&&l<185)water++;
            }
        }
        if(n==0||100L*gold<15L*n||100L*bright<25L*n||100L*green>=10L*n||100L*dark>=20L*n)return 0;
        if(100L*gold>=45L*n&&100L*skin<35L*n&&100L*(blue+cyan)<12L*n)return 6;
        // Leave saturated palettes (for example vivid desert/tropical art)
        // on the existing gold path: the cool-material and sage correction
        // is intended for mixed artwork with a substantial muted component.
        return 100L*water>=4L*n&&100L*muted>=20L*n?4:2;
    }
    static int target(int mapped,int c,int route,int yellowY,int yellowZ){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float gold=ramp((g-b-12)/35f)*ramp((r-g-2)/14f)*ramp((80-(r-g))/35f)*ramp((y-105)/45f)*ramp((254-y)/25f);
        if(gold==0)return mapped;
        float mix=route==6?3*.08f:2*.08f,f=gold*mix,lift=route==6?8:0;
        int l=mapped>>16&255,u=mapped>>8&255,v=mapped&255;
        return Ultra.rgb(Render.clip(Math.round(l+lift*gold)),Render.clip(Math.round(u+(yellowY-u)*f)),Render.clip(Math.round(v+(yellowZ-v)*f)));
    }
    // The cool material in a mixed warm/cool composition is frequently
    // darker and greener than its source. Move its opponent coordinates
    // partway toward the calibrated blue ink, and lift only muted
    // sage midtones without changing their hue. Retain the gold target.
    static int mixedTarget(int t,int c,int blueY,int blueZ){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float water=ramp((g-r-5)/18f)*ramp((b-r-6)/18f)*ramp((b-g+8)/12f)
            *ramp((y-35)/30f)*ramp((220-y)/35f);
        float sage=ramp((12-Math.abs(r-g))/12f)*ramp((g-b-7)/15f)
            *ramp((y-70)/35f)*ramp((220-y)/40f);
        float f=.18f*water;
        int l=t>>16&255,u=t>>8&255,v=t&255;
        if(water>0)t=Ultra.rgb(Render.clip(Math.round(l+12*water)),Render.clip(Math.round(u+(blueY-u)*f)),Render.clip(Math.round(v+(blueZ-v)*f)));
        if(sage>0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+8*sage)),t>>8&255,t&255);
        return t;
    }
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int yellowY=palette[2][1],yellowZ=palette[2][2],blueY=palette[4][1],blueZ=palette[4][2];
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],t=target(ideal.mapped(light?IdealLight.target(c):c),c,route,yellowY,yellowZ),key=0;
                if(route==4)t=mixedTarget(t,c,blueY,blueZ);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=ideal.choose(key);
                if(route==4)ink=IdealTone.protectWhite(ink,Quality.luma(c),rgb,palette,4);
                pixels[i]=Photo.palette[ink];
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f;float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        return raw;
    }
}
