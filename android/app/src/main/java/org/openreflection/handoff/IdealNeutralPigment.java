// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Reduce conspicuous colored ink dots in subtly colored light and midtone
 * material. Neutral-axis opponent compensation and a source-tapered
 * pigment cost keep the local mixtures closer to neutral, preserving
 * source hue at the mask boundary and preserving textured edges. */
final class IdealNeutralPigment {
    private IdealNeutralPigment(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,gold=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(span<12)neutral++;
                if(span<38)muted++;
                if(r-g>7&&g-b>17&&l>100)gold++;
            }
        }
        if(n==0||100L*neutral<15L*n||100L*neutral>85L*n||100L*muted<75L*n
            ||100L*bright<10L*n||100L*bright>85L*n||100L*dark>40L*n||100L*gold>=20L*n)return false;
        int texture=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int i=y*w+x,c=src[i],l=Quality.luma(c);
                if(l<=25||l>=240)continue;
                int gap=0,r=c>>16&255,g=c>>8&255,b=c&255;
                for(int j=0;j<4;j++){
                    int z=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
                    gap=Math.max(gap,Math.max(Math.abs(r-(z>>16&255)),Math.max(Math.abs(g-(z>>8&255)),Math.abs(b-(z&255)))));
                }
                if(gap>25)texture++;
            }
        }
        return 100L*texture<=25L*n;
    }
    /** Muted low-key and finely textured illustrations may also contain broad midtone material.
     * Keep the shadow and highlight anchors; only the neutral midtone mask
     * participates in the pigment compensation. */
    static boolean acceptsExtended(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,gold=0,red=0,green=0,skin=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(span<12)neutral++;
                if(span<38)muted++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            }
        }
        if(n==0||100L*gold>=15L*n||100L*red>=15L*n||100L*green>=8L*n)return false;
        boolean low=100L*dark>=15L*n&&100L*dark<=70L*n&&200L*bright>=n&&100L*bright<=18L*n&&100L*neutral>=30L*n&&100L*neutral<=85L*n&&100L*muted>=80L*n;
        boolean textured=100L*dark<=35L*n&&100L*bright>=10L*n&&100L*bright<=80L*n&&100L*neutral>=15L*n&&100L*neutral<=70L*n&&100L*muted>=75L*n&&(100L*bright>=45L*n||100L*skin<20L*n);
        if(!low&&!textured)return false;
        int texture=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int i=y*w+x,c=src[i],l=Quality.luma(c);
                if(l<=25||l>=240)continue;
                int gap=0,r=c>>16&255,g=c>>8&255,b=c&255;
                for(int j=0;j<4;j++){
                    int z=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
                    gap=Math.max(gap,Math.max(Math.abs(r-(z>>16&255)),Math.max(Math.abs(g-(z>>8&255)),Math.abs(b-(z&255)))));
                }
                if(gap>25)texture++;
            }
        }
        return low&&100L*texture<=32L*n||textured&&100L*texture>25L*n&&100L*texture<=35L*n;
    }
    static float mask(int c){
       int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),span=Cartoon.spread(r,g,b);
       return ramp((23-span)/15f)*ramp((y-85)/45f)*ramp((245-y)/30f);
    }
    static float distance(float[] a,int[] b){float d=0;for(int k=0;k<3;k++){float x=a[k]-b[k];d+=x*x;}return d;}
    static int target(int t,int c,int[][]pal,float m){
        int l=t>>16&255,u=t>>8&255,z=t&255;float mix=(.32f+.10f*2)*m;
        float f=Math.max(0,Math.min(1,(l-pal[0][0])/(float)Math.max(1,pal[1][0]-pal[0][0])));
        float nu=pal[0][1]+f*(pal[1][1]-pal[0][1]),nv=pal[0][2]+f*(pal[1][2]-pal[0][2]);
        return Ultra.rgb(Render.clip(Math.round(l+5f*m)),Render.clip(Math.round(u+(nu-u)*mix)),Render.clip(Math.round(z+(nv-z)*mix)));
    }
    static int choose(int pick,int c,float[] coords,int[][]pal,float m){
        if((pick!=2&&pick!=3&&pick!=5)||m<=0)return pick;
        float yellow=65000*m,chromatic=10000*m;
        float best=Float.MAX_VALUE;int ink=pick;
        for(int k=0;k<6;k++){float d=distance(coords,pal[k])+(k==2?yellow:k==3||k==5?chromatic:0);if(d<best){best=d;ink=k;}}
        return ink;
    }
    /** High-key neutral scenes with limited dark material and small warm
     * accents. The existing low-key and colored neutral routes stay unchanged. */
    static boolean acceptsBrightNeutral(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,gold=0,red=0,green=0,skin=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                n++;if(l<65)dark++;if(l>185)bright++;
                if(span<12)neutral++;if(span<38)muted++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            }
        }
        return n>0&&100L*dark>=4L*n&&100L*dark<=20L*n&&100L*bright>=45L*n
            &&100L*neutral>=50L*n&&100L*muted>=80L*n&&100L*skin>=3L*n&&100L*skin<=25L*n
            &&100L*red<15L*n&&100L*gold<6L*n&&100L*green<5L*n;
    }
    static float brightCoolMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),span=Cartoon.spread(r,g,b);
        return ramp((b-r-3)/15f)*ramp((b-g-1)/10f)*ramp((y-75)/30f)*ramp((225-y)/35f)*ramp((55-span)/25f);
    }
    /** Least-squares proportions of black, blue and white in the simulated
     * reflective palette, converted into Ideal spectral coordinates. Only
     * subtly cool light and midtones participate; real dark folds are excluded. */
    static int brightCoolTarget(int t,int c,int[][]pal,float m){
        float r=(c>>16&255)-48,g=(c>>8&255)-48,b=(c&255)-48;
        float blue=Math.max(0,-.01403061f*r-.00255102f*g+.01658163f*b);
        float white=Math.max(0,.00550788f*r+.00255102f*g-.00237709f*b);
        float norm=Math.max(1,blue+white);blue/=norm;white/=norm;float black=1-blue-white,f=0.65f*m;
        int mapped=0;
        for(int k=0;k<3;k++){
            float p=pal[0][k]*black+pal[1][k]*white+pal[4][k]*blue;
            int z=t>>(16-8*k)&255;mapped=(mapped<<8)|Render.clip(Math.round(z+(p-z)*f));
        }
        return mapped|0xff000000;
    }
    /** Small strongly warm accents should remain golden-orange rather than
     * turn brown or rose under the neutral-axis refinement. */
    static int brightOrangeTarget(int t,int c,int[][]pal){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float m=ramp((g-b-22)/25f)*ramp((r-g-20)/25f)*ramp((y-90)/35f)*ramp((250-y)/30f),f=.18f*m;
        int l=t>>16&255,u=t>>8&255,z=t&255;
        return Ultra.rgb(Render.clip(Math.round(l+3*m)),Render.clip(Math.round(u+(pal[2][1]-u)*f)),Render.clip(Math.round(z+(pal[2][2]-z)*f)));
    }
    static byte[] raster(int[] pixels,Panel ideal){return raster(pixels,ideal,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean brightNeutral){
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
                float m=mask(c);
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette,m);
                float cool=brightNeutral?brightCoolMask(c):0;
                if(cool>0)t=brightCoolTarget(t,c,palette,cool);
                if(brightNeutral)t=brightOrangeTarget(t,c,palette);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=choose(ideal.choose(key),c,rgb,palette,m);
                // Preserve real snow glints, but do not create white ink
                // excursions in genuinely dark hair or fabric.
                if(brightNeutral)ink=IdealTone.protectWhite(ink,yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=Math.max(.65f*m,0.45f*cool)*ramp((35-Math.max(g1,g2))/30f);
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
