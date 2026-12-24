// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Source-referred warm and cool material separation under mixed light.
 * Keep the current independent Ideal shadow transport and regulate the
 * calibrated yellow/blue opponent targets according to local source hue. */
final class IdealWarmWater {
    private IdealWarmWater(){}
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,gold=0,cyan=0,red=0,green=0,skin=0,warmDark=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(l<105&&r-b>9&&g-b>3)warmDark++;
            }
        }
        return n>0&&100L*dark>=25L*n&&100L*dark<=45L*n&&100L*bright>=8L*n&&100L*bright<=35L*n
            &&100L*muted>=50L*n&&100L*gold>=6L*n&&100L*cyan>=6L*n&&100L*red>=10L*n
            &&100L*green<5L*n&&100L*skin>=5L*n&&100L*warmDark>=5L*n;
    }
    static int target(int t,int c,int yellowY,int yellowZ,int blueY,int blueZ){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        float gold=ramp((g-b-8)/30f)*ramp((r-g-2)/15f)*ramp((90-(r-g))/45f)
            *ramp((yy-95)/45f)*ramp((254-yy)/25f);
        float water=ramp((g-r-4)/20f)*ramp((b-r-6)/22f)*ramp((b-g+14)/20f)
            *ramp((yy-45)/35f)*ramp((230-yy)/35f);
        float f=.14f*gold,f2=.16f*water;
        int u=t>>8&255,v=t&255;
        float shadowLift=12*ramp((yy-8)/22f)*ramp((100-yy)/35f);
        return Ultra.rgb(Render.clip(Math.round((t>>16&255)+shadowLift+12*(gold+water))),
            Render.clip(Math.round(u+(yellowY-u)*f+(blueY-u)*f2)),
            Render.clip(Math.round(v+(yellowZ-v)*f+(blueZ-v)*f2)));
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
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette[2][1],palette[2][2],palette[4][1],palette[4][2]);
                float shadow=ramp((95-yy)/50f);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,4);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-.22f*shadow:1);
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
