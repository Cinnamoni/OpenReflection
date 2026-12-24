// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Refine high-key saturated warm/cool artwork using the Ideal gold
 * route as its basis. Compact transport on locally flat red and cyan
 * material and a stronger dark-white guard preserve light cloth and glints. */
final class IdealFestive {
    private IdealFestive(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static int route(int[]src,int w,int left,int top,int right,int bottom,int goldRoute){
        if(goldRoute!=2&&goldRoute!=4)return 0;
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,red=0,green=0,gold=0,skin=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            }
        }
        if(n==0||100L*dark>10L*n||100L*bright<35L*n||100L*muted<20L*n
            ||100L*cyan<n||100L*red<20L*n||100L*green>=8L*n||100L*gold<20L*n||100L*skin<5L*n)return 0;
        // The existing mixed-water gold route already corrects cyan.
        // Taper the added bias when cool material is substantial.
        return goldRoute==2?21:1+Math.round(10*(1-ramp((100f*cyan/n-12)/6)));
    }
    private static float redMask(int c){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((r-g-30)/45f)*ramp((r-b-35)/45f)*ramp((yy-45)/35f)
            *ramp((12+g-b)/25f)*ramp((240-yy)/35f);
    }
    private static float cyanMask(int c){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((g-r-5)/20f)*ramp((b-r-8)/22f)*ramp((b-g+15)/25f)
            *ramp((yy-45)/45f)*ramp((245-yy)/30f);
    }
    static int target(int t,int c,int blueY,int blueZ,int festive){
        float cyan=cyanMask(c),f=(festive-1)*.01f*cyan;
        int u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round((t>>16&255)+6*cyan)),
            Render.clip(Math.round(u+(blueY-u)*f)),Render.clip(Math.round(v+(blueZ-v)*f)));
    }
    static byte[] raster(int[] pixels,Panel ideal,int route,int festive){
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
                int base=IdealGold.target(ideal.mapped(IdealLight.target(c)),c,route,palette[2][1],palette[2][2]);
                if(route==4)base=IdealGold.mixedTarget(base,c,palette[4][1],palette[4][2]);
                int t=target(base,c,palette[4][1],palette[4][2],festive);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float blend=.4f*Math.max(redMask(c),cyanMask(c))*ramp((35-Math.max(g1,g2))/30f);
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
