// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Keep dark cool and near-neutral material free of conspicuous warm ink
 * excursions. A source-referred, smoothly tapered pigment penalty and
 * bounded spectral compensation retain readable navy shading; warm gold,
 * skin, real highlights and established specialist routes are preserved. */
final class IdealCoolShadowInk {
    private IdealCoolShadowInk(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,neutral=0,muted=0,blue=0,coolDark=0,gold=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                n++;
                if(l<65)dark++;
                if(l<35)deep++;
                if(l>185)bright++;
                if(span<12)neutral++;
                if(span<38)muted++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(l<100&&b-r>8&&b-g>3)coolDark++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        // Large flat, almost-white or shallow-shadow scenes have a
        // different pigment balance; leave their existing proof intact.
        return n>0&&100L*dark>=12L*n&&100L*dark<=35L*n&&100L*deep>=2L*n&&100L*deep<15L*n
            &&100L*bright>=20L*n&&100L*bright<=55L*n&&100L*neutral>=10L*n&&100L*neutral<=40L*n
            &&100L*muted>=80L*n&&100L*blue>=10L*n&&100L*blue<=45L*n&&100L*coolDark>=12L*n
            &&100L*gold<8L*n&&100L*red<10L*n&&100L*green<5L*n;
    }
    /** Cool low-key scenes have more visible yellow excursions from
     * spectral mixing; use less luminance lift and a stronger white
     * shoulder while leaving red/violet night lighting on its own path. */
    static boolean acceptsLow(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,coolDark=0,rose=0,violet=0,gold=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(l<100&&b-r>8&&b-g>3)coolDark++;
                if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark>=7L*n&&100L*dark<=45L*n&&100L*bright>=2L*n&&100L*bright<=25L*n
            &&100L*muted>=58L*n&&100L*cyan>=10L*n&&100L*coolDark>=20L*n
            &&100L*rose<6L*n&&100L*violet<10L*n&&100L*gold<5L*n&&100L*red<6L*n&&100L*green<8L*n;
    }
    static float mask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),span=Cartoon.spread(r,g,b);
        float neutral=ramp((20-span)/18f),cool=ramp((g-r+8)/17f)*ramp((b-r+10)/18f);
        return Math.max(neutral,cool)*ramp((132-y)/52f);
    }
    static float distance(float[] v,int[] p){float d=0;for(int k=0;k<3;k++){float e=v[k]-p[k];d+=e*e;}return d;}
    static int target(int t,int c,int[][]pal,float mask){return target(t,c,pal,mask,false);}
    static int target(int t,int c,int[][]pal,float mask,boolean low){
        int l=t>>16&255,u=t>>8&255,z=t&255;float mix=(.078f+.012f)*mask;
        int r=c>>16&255,b=c&255;float blue=ramp((b-r+2)/24f);
        float midU=pal[0][1]+blue*(pal[4][1]-pal[0][1]),midZ=pal[0][2]+blue*(pal[4][2]-pal[0][2]);
        return Ultra.rgb(Render.clip(Math.round(l+(low?4f:6f)*mask)),Render.clip(Math.round(u+(midU-u)*mix)),Render.clip(Math.round(z+(midZ-z)*mix)));
    }
    static int choose(int pick,int c,float[]coords,int[][]pal,float m){return choose(pick,c,coords,pal,m,false);}
    static int choose(int pick,int c,float[]coords,int[][]pal,float m,boolean low){
        int y=Quality.luma(c);
        pick=IdealTone.protectWhite(pick,y,coords,pal,16);
        if((pick!=1&&pick!=2&&pick!=3&&pick!=5)||m<=0)return pick;
        float yellow=130000*m,other=9500*m;
        // The brighter end of a navy shadow can still pick paper white.
        // Taper its cost before real highlights, not just in deep blacks.
        float white=(low?30000:16000)*m*(low?ramp((130-y)/42f):ramp((120-y)/32f));
        float best=Float.MAX_VALUE;int ink=pick;
        for(int k=0;k<6;k++){
            if(k==1&&pick!=1)continue;
            float d=distance(coords,pal[k])+(k==2?yellow:k==3||k==5?other:k==1?white:0);
            if(d<best){best=d;ink=k;}
        }
        return ink;
    }
    static byte[] raster(int[] pixels,Panel ideal){return raster(pixels,ideal,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean low){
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
                float m=mask(c),opponent=1-.10f*m;
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette,m,low);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=choose(ideal.choose(key),c,rgb,palette,m,low);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=.40f*m*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1:opponent);
                }
                if(f>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1:opponent);
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }



}
