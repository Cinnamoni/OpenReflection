// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
/** Independent Ideal regulation for cool water and muted green shadow
 * environments. The local leaf protection explicitly preserves genuine
 * vegetation while the cool/neutral mask reduces warm and paper-white
 * quantization excursions. No LUT or camera mixtures are changed. */
final class IdealWaterShadowInk {
    private IdealWaterShadowInk(){}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,coolDark=0,green=0,red=0,gold=0;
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
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(r-g>7&&g-b>17&&l>100)gold++;
            }
        }
        if(n==0||100L*dark<30L*n||100L*dark>75L*n||100L*bright>25L*n||100L*coolDark<25L*n
            ||(100L*muted<60L*n&&100L*cyan<60L*n)||(100L*green<8L*n&&100L*cyan<60L*n)
            ||100L*green>35L*n||100L*red>=8L*n||100L*gold>=5L*n)return false;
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
        return 100L*texture>=10L*n&&100L*texture<=55L*n;
    }
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static float mask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),span=Cartoon.spread(r,g,b);
        float neutral=ramp((20-span)/18f),cool=ramp((g-r+8)/17f)*ramp((b-r+10)/18f);
        float leaf=ramp((g-r-3)/14f)*ramp((g-b-1)/12f);
        return Math.max(neutral,cool)*ramp((138-y)/55f)*(1-.95f*leaf);
    }
    static float distance(float[] v,int[] p){float d=0;for(int k=0;k<3;k++){float e=v[k]-p[k];d+=e*e;}return d;}
    static int target(int t,int c,int[][]pal){return target(t,c,pal,7f);}
    private static int target(int t,int c,int[][]pal,float lift){
        int l=t>>16&255,u=t>>8&255,z=t&255;float mask=mask(c),mix=.07f*mask;
        int r=c>>16&255,g=c>>8&255,b=c&255;float blue=ramp((b-r+2)/24f),teal=.22f*ramp((g-r-4)/20f)*ramp((g-b+8)/20f);
        float midU=pal[0][1]+blue*(pal[4][1]-pal[0][1]),midZ=pal[0][2]+blue*(pal[4][2]-pal[0][2]);midU+=teal*(pal[5][1]-midU);midZ+=teal*(pal[5][2]-midZ);
        return Ultra.rgb(Render.clip(Math.round(l+lift*mask)),Render.clip(Math.round(u+(midU-u)*mix)),Render.clip(Math.round(z+(midZ-z)*mix)));
    }
    static int choose(int pick,int c,float[]coords,int[][]pal){
        int y=Quality.luma(c);float m=mask(c);
        
        if((pick!=1&&pick!=2&&pick!=3&&pick!=5)||m<=0)return pick;
        float yellow=105000*m,other=7500*m;
        float white=70000*m*ramp((125-y)/40f);
        float best=Float.MAX_VALUE;int ink=pick;
        for(int k=0;k<6;k++){
            if(k==1&&pick!=1)continue;
            float d=distance(coords,pal[k])+(k==2?yellow:k==3||k==5?other:k==1?white:0);
            if(d<best){best=d;ink=k;}
        }
        return ink;
    }
    static byte[] raster(int[] pixels,Panel ideal){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        if(acceptsStellarCyan(pixels,w,h))return stellarRaster(pixels,ideal);
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0;
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=choose(ideal.choose(key),c,rgb,palette);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=(.40f)*mask(c)*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1:1-(.12f+.05f*2)*mask(c));
                }
                if(f>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1:1-(.12f+.05f*2)*mask(c));
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }



    /** Deep cool/cyan gradients with sparse light points or luminous
     * water. Broad daylight, vivid foliage and strong violet keep their
     * existing specialist transport. Source distributions only. */
    static boolean acceptsStellarCyan(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,cool=0,red=0,green=0,gold=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(l<100&&b-r>8&&b-g>3)cool++;
            if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;if(r-g>7&&g-b>17&&l>100)gold++;
        }}
        return n>0&&100L*dark>=54L*n&&100L*dark<=85L*n&&100L*deep>=15L*n&&100L*deep<=60L*n
            &&100L*bright<8L*n&&100L*muted<50L*n&&100L*cyan>=40L*n&&100L*blue>=30L*n&&100L*cool>=60L*n
            &&100L*red<6L*n&&100L*green<12L*n&&100L*gold<6L*n;
    }
    /** Distinguish sparse stars from broad connected bright cyan regions.
     * Wider continuous highlights tolerate less opponent error damping. */
    static float broadHighlightMix(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),reach=4*step,n=0,broad=0;
        for(int y=reach;y<h-reach;y+=step){FrameTools.checkpoint(y);for(int x=reach;x<w-reach;x+=step){
            int i=y*w+x;n++;
            if(Quality.luma(src[i])>185&&Quality.luma(src[i-reach])>160&&Quality.luma(src[i+reach])>160
                 &&Quality.luma(src[i-reach*w])>160&&Quality.luma(src[i+reach*w])>160)broad++;
        }}
        return n==0?0:ramp((100f*broad/n-2f)/2f);
    }
    static float stellarMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-6)/24f)*ramp((b-g+14)/24f)*ramp((y-8)/20f)*ramp((235-y)/25f);
    }
    // Fit the blue/green hue ratio in the paper palette. A partial
    // interpolation preserves source luminance and the fine details.
    static int stellarTarget(int t,int c,int[][] palette,float sky){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float hue=Math.max(0,(g-r)/(float)Math.max(1,b-r));
        float gr=Math.max(0,Math.min(.65f,(64*hue-24)/(24+56*hue)));
        float amount=Math.max(0,Math.min(1,(y-26+12f)/(60+13*gr)));
        float wh=Math.max(0,Math.min(.78f,(y-90)/140f)),bl=amount*(1-wh)*(1-gr),gg=amount*(1-wh)*gr,bk=1-wh-bl-gg;
        float blend=.5f*sky;int z=0;
        for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,pig=bk*palette[0][k]+bl*palette[4][k]+gg*palette[5][k]+wh*palette[1][k];z=(z<<8)|Render.clip(Math.round(u+(pig-u)*blend));}
        return z|0xff000000;
    }

    static byte[] stellarRaster(int[] pixels,Panel ideal){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        float broad=broadHighlightMix(pixels,w,h),lift=5f+2f*broad,damp=.15f-.03f*broad;
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0;
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette,lift);
                float sky=stellarMask(c);
                if(sky>0)t=stellarTarget(t,c,palette,sky);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(choose(ideal.choose(key),c,rgb,palette),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=.6f*Math.max(mask(c),sky)*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1:1-damp*mask(c));
                }
                if(f>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1:1-damp*mask(c));
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }





}