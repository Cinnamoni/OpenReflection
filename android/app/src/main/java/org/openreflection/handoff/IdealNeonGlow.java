// SPDX-License-Identifier: GPL-3.0-only
// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Preserve saturated violet and magenta lighting in the calibrated
 * Ideal basis. Bounded spectral correction and cool shadow transport
 * retain real highlights while suppressing dark reflective specks. */
final class IdealNeonGlow {
    private IdealNeonGlow(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,blue=0,violet=0,coolDark=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(l<100&&b-r>8&&b-g>3)coolDark++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark>=25L*n&&100L*dark<=65L*n&&100L*bright>=3L*n
            &&100L*blue>=30L*n&&100L*violet>=30L*n&&100L*muted<40L*n
            &&100L*coolDark>=35L*n&&100L*red<15L*n&&100L*green<5L*n;
    }
    static float violetMask(int c){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((b-g-10)/35f)*ramp((b-r+10)/35f)*ramp((yy-25)/40f)*ramp((235-yy)/40f);
    }
    static float magentaMask(int c){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((r-g-15)/35f)*ramp((b-g-14)/35f)*ramp((r-b+25)/45f)*ramp((yy-35)/40f)*ramp((245-yy)/32f);
    }
    static int target(int t,int c,int[][] palette){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        float violet=violetMask(c),magenta=magentaMask(c);
        float f=.16f*violet,f2=.06f*magenta;
        float cool=ramp((b-r-5)/15f)*ramp((b-g-2)/10f),dim=ramp((75-yy)/30f);
        float shadowLift=(12+4*cool*dim)*ramp((yy-8)/22f)*ramp((100-yy)/35f);
        float lift=12*Math.max(violet,magenta);
        int u=Render.clip(Math.round((t>>8&255)-8*violet-7*magenta)),v=Render.clip(Math.round((t&255)+10*violet+7*magenta));
        float my=(palette[3][1]+palette[4][1])*.5f,mz=(palette[3][2]+palette[4][2])*.5f;
        return Ultra.rgb(Render.clip(Math.round((t>>16&255)+shadowLift+lift)),
            Render.clip(Math.round(u+(palette[4][1]-u)*f+(my-u)*f2)),
            Render.clip(Math.round(v+(palette[4][2]-v)*f+(mz-v)*f2)));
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
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette);
                float shadow=ramp((95-yy)/50f);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int r=c>>16&255,g=c>>8&255,b=c&255;
                float cool=ramp((b-r-5)/15f)*ramp((b-g-2)/10f);
                int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float blend=.6f*Math.max(violetMask(c),magentaMask(c))*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-blend);float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-.22f*shadow:1-.05f*shadow*(.25f+.75f*cool));}
                if(blend>0)for(int j=0;j<COMPACT.length;j+=3){int dx=dir*COMPACT[j],dy=COMPACT[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=COMPACT[j+2]/4f*blend;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-.22f*shadow:1-.05f*shadow*(.25f+.75f*cool));}
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }

}
