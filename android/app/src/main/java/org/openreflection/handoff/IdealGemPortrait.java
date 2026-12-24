// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Separate deep violet/blue and warm skin material in the Ideal
 * spectral basis. Local opponent adjustments retain dark contour detail,
 * glints and neutral material without shifting the camera LUT. */
final class IdealGemPortrait {
    private IdealGemPortrait(){}
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,violet=0,blue=0,blush=0,red=0,green=0,warmDark=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>14&&r-g<65&&g-b>-12&&g-b<25&&l>90&&l<236)blush++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(l<105&&r-b>9&&g-b>3)warmDark++;
            }
        }
        return n>0&&100L*dark>=10L*n&&100L*dark<=55L*n&&100L*bright>=3L*n&&100L*bright<=65L*n
            &&100L*violet>=8L*n&&100L*blue>=12L*n&&100L*blush>=8L*n&&100L*red>=10L*n
            &&100L*green<8L*n&&100L*warmDark<12L*n;
    }
    static int target(int t,int c,int yellowY,int yellowZ,int blueY,int blueZ){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        float violet=ramp((b-g-8)/30f)*ramp((b-r+7)/30f)*ramp((yy-20)/35f)*ramp((220-yy)/50f);
        float skin=ramp((r-g-8)/22f)*ramp((g-b-1)/17f)*ramp((65-(r-g))/25f)
            *ramp((yy-70)/40f)*ramp((238-yy)/30f);
        float f=.12f*violet,f2=.06f*skin;
        int u=Render.clip(Math.round((t>>8&255)-8*violet)),v=Render.clip(Math.round((t&255)+10*violet));
        float shadowLift=12*ramp((yy-8)/22f)*ramp((100-yy)/35f);
        return Ultra.rgb(Render.clip(Math.round((t>>16&255)+shadowLift+8*violet+3*skin)),
            Render.clip(Math.round(u+(blueY-u)*f+(yellowY-u)*f2)),
            Render.clip(Math.round(v+(blueZ-v)*f+(yellowZ-v)*f2)));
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
