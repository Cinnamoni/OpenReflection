// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Spectral correction for softly coloured grey-blue mist and stone.
 * Retain the neutral highlight shoulder and move source cool tones
 * moderately toward the blue pigment. Compact transport only in flat
 * cool regions keeps painterly texture and true highlight detail. */
final class IdealMist {
    private IdealMist(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static int route(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,neutral=0,cyan=0,red=0,green=0,violet=0;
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
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
            }
        }
        if(n==0||100L*dark>15L*n||100L*bright<15L*n||100L*bright>65L*n
            ||100L*muted<80L*n||100L*neutral<15L*n||100L*cyan<6L*n||100L*cyan>35L*n
            ||100L*red>12L*n||100L*green>=5L*n||100L*violet>=5L*n)return 0;
        // Lift cool midtones only in very bright or substantially shadowed
        // scenes. Mid-key grey landscapes retain the original luminance.
        return 1+Math.round(6*Math.max(ramp((100f*dark/n-4.5f)/1.5f),ramp((100f*bright/n-52)/7)));
    }
    private static float coolMask(int c){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((g-r-3)/16f)*ramp((b-r-4)/18f)*ramp((b-g+12)/18f)
            *ramp((yy-30)/30f)*ramp((220-yy)/40f);
    }
    static int target(int t,int c,int blueY,int blueZ,int lift){
        float cool=coolMask(c),f=.18f*cool;
        int u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round((t>>16&255)+lift*cool)),
            Render.clip(Math.round(u+(blueY-u)*f)),Render.clip(Math.round(v+(blueZ-v)*f)));
    }
    /** High-key cool backlight with substantial blue-grey midtone material. */
    static boolean acceptsBacklitBlue(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,neutral=0,cyan=0,blue=0,red=0,gold=0,green=0,mid=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
                if(l<65)dark++;if(l>185)bright++;if(span<38)muted++;if(span<12)neutral++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(l>80&&l<170&&b-r>12&&b-g>5&&span<95)mid++;
            }
        }
        return n>0&&100L*dark<=5L*n&&100L*bright>=30L*n&&100L*bright<=75L*n
            &&100L*muted>=60L*n&&100L*neutral>=20L*n&&100L*cyan>=10L*n&&100L*cyan<=45L*n
            &&100L*blue>=12L*n&&100L*blue<=55L*n&&100L*red<=6L*n&&100L*gold<=6L*n&&100L*green<=8L*n
            &&100L*mid>=10L*n;
    }
    static float backlitBlueMask(int c,int edge){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float body=ramp((b-r-6)/20f)*ramp((b-g-1)/13f)*ramp((y-66)/35f)*ramp((210-y)/45f)
            *ramp((100-Cartoon.spread(r,g,b))/40f)*ramp((50-edge)/35f);
        float stripe=0.7f*ramp((b-r+2)/12f)*ramp((b-g+2)/8f)*ramp((y-105)/35f)*ramp((222-y)/40f)
            *ramp((46-Cartoon.spread(r,g,b))/20f)*ramp((edge-2)/8f)*ramp((60-edge)/32f);
        return Math.max(body,stripe);
    }
    // Project the source onto the simulated black/blue/green/white hull.
    static int backlitBlueTarget(int t,int c,int[][]pal,float m){
        float r=(c>>16&255)-48,g=(c>>8&255)-48,b=(c&255)-48;
        float blue=Math.max(0,-.01388889f*r-.00277778f*g+.01666667f*b);
        float green=Math.max(0,-.01388889f*r+.02222222f*g-.00833333f*b);
        float white=Math.max(0,.00820707f*r-.00176768f*g-.00075758f*b);
        float g0=green;green*=0.5f;blue+=(g0-green)*.82f;white+=(g0-green)*.18f;
        float norm=Math.max(1,blue+green+white);blue/=norm;green/=norm;white/=norm;float black=1-blue-green-white;
        float f=0.35f*m;int z=0;
        for(int k=0;k<3;k++){
            float v=t>>(16-8*k)&255,p=black*pal[0][k]+blue*pal[4][k]+green*pal[5][k]+white*pal[1][k];
            z=(z<<8)|Render.clip(Math.round(v+(p-v)*f+(k==0?2f*m:0)));
        }return z|0xff000000;
    }
    // More strongly protect a flat fabric interior than a genuine seam or fold.
    static int protectBacklitBlue(int ink,int c,float[]rgb,int[][]pal,float m,int flat){
        if(m<=0||ink==1||ink==4)return ink;
        int y=Quality.luma(c);
        float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){
            float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==0?(15000f+65000f*ramp((5f-flat)/4f))*m*ramp((y-75)/43f):(k==2||k==3)?45000f*m:k==5?45000f*.35f*m:0);
            if(d<best){best=d;p=k;}
        }return p;
    }
    static byte[] raster(int[] pixels,Panel ideal,int route){return raster(pixels,ideal,route,false);}
    static byte[] raster(int[] pixels,Panel ideal,int route,boolean backlitBlue){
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
                int t=ideal.mapped(IdealLight.target(c));
                if(route>0)t=target(t,c,palette[4][1],palette[4][2],route-1);
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float back=backlitBlue?backlitBlueMask(c,Math.max(g1,g2)):0;
                int flat=0;
                if(back>0){
                    if(x>0)flat=Math.max(flat,Cartoon.distance(c,pixels[i-1]));
                    if(x<w-1)flat=Math.max(flat,Cartoon.distance(c,pixels[i+1]));
                    if(y>0)flat=Math.max(flat,Cartoon.distance(c,pixels[i-w]));
                    if(y<h-1)flat=Math.max(flat,Cartoon.distance(c,pixels[i+w]));
                }
                if(back>0)t=backlitBlueTarget(t,c,palette,back);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=ideal.choose(key);if(route>0)ink=IdealTone.protectWhite(ink,yy,rgb,palette,4);
                if(backlitBlue){ink=protectBacklitBlue(ink,c,rgb,palette,back,flat);ink=IdealTone.protectWhite(ink,yy,rgb,palette,16);}
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                float blend=route>0?.5f*coolMask(c)*ramp((30-Math.max(g1,g2))/25f):0;
                blend=Math.max(blend,0.35f*back);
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
