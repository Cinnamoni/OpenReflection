// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Restore pale lavender, rose and navy separation in muted mixed
 * illumination. Keep the independent calibrated spectral basis and
 * transport errors locally in flat cool material, retaining real glints. */
final class IdealMoonlight {
    private IdealMoonlight(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,neutral=0,violet=0,rose=0,blue=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(span<38)muted++;
                if(span<12)neutral++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark>=15L*n&&100L*dark<=40L*n&&100L*bright>=20L*n&&100L*bright<=65L*n
            &&100L*muted>=65L*n&&100L*neutral>=15L*n&&100L*violet>=6L*n&&100L*rose>=6L*n
            &&100L*blue>=3L*n&&100L*red>=8L*n&&100L*red<=25L*n&&100L*green<5L*n;
    }
    static float navyMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-5)/22f)*ramp((b-g-3)/17f)*ramp((y-18)/30f)*ramp((145-y)/45f);
    }
    static float lavenderMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r+1)/20f)*ramp((b-g-2)/20f)*ramp((y-90)/45f)*ramp((245-y)/35f)*ramp((80-Cartoon.spread(r,g,b))/45f);
    }
    static int target(int t,int c,int blueY,int blueZ,int redY,int redZ){
        float lavender=lavenderMask(c),navy=navyMask(c);
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float rose=ramp((r-g-7)/25f)*ramp((b-g+4)/18f)*ramp((38-(r-b))/25f)*ramp((y-90)/40f)*ramp((248-y)/35f);
        float f=.07f*lavender+.20f*navy,f2=.035f*rose;
        float dl=8*lavender+8*navy+10*rose;
        int l=t>>16&255,u=Render.clip(Math.round((t>>8&255)-5*navy)),v=Render.clip(Math.round((t&255)+6*navy));
        return Ultra.rgb(Render.clip(Math.round(l+dl)),Render.clip(Math.round(u+(blueY-u)*f+(redY-u)*f2)),Render.clip(Math.round(v+(blueZ-v)*f+(redZ-v)*f2)));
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
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette[4][1],palette[4][2],palette[3][1],palette[3][2]);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=.55f*Math.max(lavenderMask(c),navyMask(c))*ramp((35-Math.max(g1,g2))/30f);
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
