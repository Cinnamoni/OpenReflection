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
                int i=y*w+x,q=(x+1)*3,c=pixels[i],key=0;
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette[4][1],palette[4][2]);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),Quality.luma(c),rgb,palette,4);
                pixels[i]=Photo.palette[ink];raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        return raw;
    }
}
