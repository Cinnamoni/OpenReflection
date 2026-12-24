// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Recover cool lavender material in predominantly bright warm scenes.
 * Preserve the existing gold and uniform targets, then compensate only
 * the cool local hue and luminance and use compact transport on smooth
 * material. Preserve the source's warm blush and real bright highlights. */
final class IdealSunlitLavender {
    private IdealSunlitLavender(){}
    private static final int[] COMPACT={1,0,1,-1,1,1,0,1,2};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,skin=0,gold=0,violet=0,blue=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark<=5L*n&&100L*bright>=35L*n&&100L*bright<=75L*n
            &&100L*muted>=45L*n&&100L*muted<=85L*n&&100L*skin>=10L*n&&100L*skin<=50L*n
            &&100L*gold>=15L*n&&100L*gold<=45L*n&&200L*violet>=3L*n
            &&100L*blue>=3L*n&&100L*blue<=25L*n&&100L*red<=35L*n&&100L*green<8L*n;
    }
    static float coolMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r+4)/22f)*ramp((b-g-4)/20f)*ramp((y-60)/35f)*ramp((249-y)/30f);
    }
    static float violetMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g+2)/16f)*ramp((b-g-4)/20f)*ramp((b-r+12)/21f)*ramp((y-55)/35f)*ramp((249-y)/30f);
    }
    static int tune(int t,int c,int[][]pal){
        float cool=coolMask(c),violet=violetMask(c),mask=Math.max(cool,violet);
        float mix=.08f*cool+.02f*violet;
        int l=t>>16&255,u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round(l+16*mask)),Render.clip(Math.round(u+(pal[4][1]-u)*mix-5f*mask)),Render.clip(Math.round(v+(pal[4][2]-v)*mix+5f*violet)));
    }
    static byte[] raster(int[] pixels,Panel ideal,int route,boolean uniform){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        boolean tealScene=route==4&&IdealGold.warmTealScene(pixels,w,h);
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
                int t=tune(uniform?IdealUniform.target(base,c,palette,route):base,c,palette);
                float teal=tealScene?IdealGold.warmTealMask(c):0;
                if(teal>0)t=IdealGold.warmTealTarget(t,c,palette,teal);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                if(teal>0)ink=IdealTone.protectWhite(IdealGold.protectWarmTeal(ink,c,rgb,palette,teal),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=Math.max(uniform?.35f*Math.max(IdealUniform.navyMask(c),IdealUniform.skyMask(c)):0,.70f*Math.max(coolMask(c),violetMask(c)));
                f=Math.max(f,0.3f*teal)*ramp((35-Math.max(g1,g2))/30f);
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
