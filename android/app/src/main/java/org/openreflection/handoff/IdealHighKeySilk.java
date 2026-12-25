// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Source-referred spectral targets for high-key mixed pink and cool blue
 * material. Keep neutral snow, strong reds and previously specialized
 * paths intact, while retaining the calibrated Ideal chroma basis. */
final class IdealHighKeySilk {
    private IdealHighKeySilk(){}
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,rose=0,violet=0,blue=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark<=5L*n&&100L*bright>=50L*n&&100L*muted>=40L*n
            &&100L*rose>=8L*n&&100L*violet>=5L*n&&100L*blue>=8L*n
            &&100L*red<15L*n&&100L*green<5L*n;
    }
    static int target(int t,int c,int blueY,int blueZ){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float blue=ramp((g-r-8)/24f)*ramp((b-r-12)/28f)*ramp((b-g+1)/20f)
            *ramp((y-55)/45f)*ramp((247-y)/32f);
        float pink=ramp((r-g-12)/35f)*ramp((b-g-3)/24f)*ramp((r-b+4)/18f)
            *ramp((y-75)/40f)*ramp((248-y)/25f);
        float lilac=ramp((b-r-3)/18f)*ramp((b-g-6)/19f)*ramp((y-125)/35f)
            *ramp((249-y)/30f)*ramp((65-Cartoon.spread(r,g,b))/30f);
        float f=Math.max(.16f*blue,.10f*lilac);
        int l=t>>16&255,u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round(l+Math.max(13*blue,9*lilac)+13*pink)),
            Render.clip(Math.round(u+(blueY-u)*f-8*pink)),
            Render.clip(Math.round(v+(blueZ-v)*f+11*pink)));
    }
    // Keep highly cyan-dominant highlights on the established route.
    static boolean fabricScene(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,cyan=0,blue=0,bright=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l>185)bright++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(b-r>20&&b-g>12&&l>35)blue++;
        }}
        return n>0&&100L*cyan<49L*n&&100L*blue>=12L*n
            &&!(100L*bright>80L*n&&100L*cyan>30L*n);
    }
    static float coolMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-5)/22f)*ramp((b-g-2)/12f)*ramp((y-35)/25f)*ramp((254-y)/24f);
    }
    static float warmMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-8)/24f)*ramp((b-g+10)/16f)*ramp((y-45)/30f)*ramp((247-y)/25f)*ramp((r-b+5)/22f);
    }
    // Local paper-pigment rays avoid over-reliance on contrasting dots.
    private static int mixed(int t,int c,int[][]pal,float cool,float warm){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float ratio=Math.max(-.6f,Math.min(2.5f,(r-g)/Math.max(1,b-g)));
        float red=Math.max(0,Math.min(.65f,(24+40*ratio)/(136+40*ratio)));
        float ly=86+2*red,white=Math.max(0,Math.min(1,(y-ly)/136f)),black=Math.max(0,Math.min(1,(ly-y)/38f));
        float wy=Math.max(0,Math.min(1,(y-88)/136f)),bk=Math.max(0,Math.min(1,(88-y)/40f));
        float cr=.9f,wr=.3f;
        int z=0;
        for(int k=0;k<3;k++){
            float u=t>>(16-8*k)&255,p=white*pal[1][k]+black*pal[0][k]+(1-white-black)*(red*pal[3][k]+(1-red)*pal[4][k]);
            float v=wy*pal[1][k]+bk*pal[0][k]+(1-wy-bk)*pal[3][k];
            z=(z<<8)|Render.clip(Math.round(u+(p-u)*cool*cr+(v-u)*warm*wr));
        }
        return z|0xff000000;
    }
    // Flat, high-key lavender/cyan material is particularly sensitive
    // to periodic dot alignments at reflective viewing distances.
    static boolean paleSmoothScene(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,flat=0,bright=0,muted=0,violet=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
            if(l>100&&l<245){int gap=0;for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));if(gap<10)flat++;}
        }}
        return n>0&&100L*flat>=25L*n&&100L*bright>=45L*n&&100L*muted>=50L*n&&100L*violet>=15L*n;
    }
    static float paleMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r+3)/16f)*ramp((b-g+2)/14f)*ramp((y-105)/40f)*ramp((250-y)/20f)*ramp((55-Cartoon.spread(r,g,b))/26f);
    }
    // Break recurring two-, three- and four-pixel minority-pigment alignments
    // on smooth pale material. Keep luminance error diffusion unchanged.
    static int streakGuard(int ink,byte[]raw,int x,int y,int dir,int w,float flat,float[]rgb,int[][]pal){
        if(flat<=0||(ink!=3&&ink!=4))return ink;
        int i=y*w+x,repeat=0;
        for(int lag=2;lag<=4;lag++){
            if(x-dir*lag*2>=0&&x-dir*lag*2<w&&Vision.ink(raw,i-dir*lag)==ink&&Vision.ink(raw,i-dir*lag*2)==ink)repeat++;
            if(y>=lag*2&&Vision.ink(raw,i-w*lag)==ink&&Vision.ink(raw,i-w*lag*2)==ink)repeat++;
        }
        if(repeat==0)return ink;
        float best=IdealWarmToneInk.distance(rgb,pal[ink])+1200f*flat*Math.min(2,repeat);int out=ink;
        for(int k=1;k<=4;k++)if(k!=2&&k!=ink){float d=IdealWarmToneInk.distance(rgb,pal[k]);if(d<best){best=d;out=k;}}
        return out;
    }
    static byte[] raster(int[] pixels,Panel ideal){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        if(IdealHighKeyVivid.accepts(pixels,w,h))return IdealHighKeyVivid.raster(pixels,ideal);
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};boolean fabric=fabricScene(pixels,w,h),pale=paleSmoothScene(pixels,w,h);float strength=.85f;
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],key=0;
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette[4][1],palette[4][2]);
                float cool=fabric?coolMask(c):0,warm=fabric?warmMask(c):0;
                if(cool>0||warm>0)t=mixed(t,c,palette,cool,warm);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int gap=0;if(fabric||pale){if(x>0&&x<w-1)gap=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(pixels[i-w],pixels[i+w]));}
                int ink=IdealTone.protectWhite(ideal.choose(key),Quality.luma(c),rgb,palette,4);
                if(pale)ink=streakGuard(ink,raw,x,y,dir,w,paleMask(c)*ramp((20-gap)/18f),rgb,palette);
                if(!fabric&&!pale)pixels[i]=Photo.palette[ink];
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                float mix=strength*Math.max(cool,warm)*ramp((35-gap)/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-mix);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
                if(mix>0)for(int j=0;j<compact.length;j+=3){
                    int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=compact[j+2]/4f*mix;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        if(fabric||pale)for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
