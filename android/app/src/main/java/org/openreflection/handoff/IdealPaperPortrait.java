// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Source-referred finishing for high-key low-chroma drawings. Preserve
 * true paper highlights, improve pastel fabric/skin separation and suppress
 * isolated green pigment in pale neutral/cool regions. Stronger guard only
 * for almost entirely muted palettes, preserving broader color detail. */
final class IdealPaperPortrait {
    private IdealPaperPortrait(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static int route(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,skin=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(span<12)neutral++;
                if(span<38)muted++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        if(n==0||100L*dark>=2L*n||100L*bright<85L*n||100L*neutral<40L*n
            ||100L*muted<80L*n||100L*skin<4L*n||100L*red>=5L*n||100L*green>=3L*n)return 0;
        return 100L*muted>=92L*n?2:1;
    }
    static float coolMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-1)/12f)*ramp((b-g-1)/10f)*ramp((y-125)/40f)*ramp((248-y)/20f)*ramp((45-Cartoon.spread(r,g,b))/18f);
    }
    static float pinkMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-4)/14f)*ramp((r-b+3)/12f)*ramp((b-g+7)/15f)*ramp((y-125)/40f)*ramp((250-y)/18f);
    }
    static int target(int t,int c,int[][] pal,int route){
        float cool=coolMask(c),pink=pinkMask(c),f=(route==2?.10f:.075f)*cool;
        int l=t>>16&255,u=t>>8&255,v=t&255;
        float dp=8f*pink;
        return Ultra.rgb(Render.clip(l),Render.clip(Math.round(u+(pal[4][1]-u)*f-2*pink)),Render.clip(Math.round(v+(pal[4][2]-v)*f+dp)));
    }
    static byte[] raster(int[] pixels,Panel ideal,int route){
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
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette,route);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                if(ink==5){
                    int r=c>>16&255,g=c>>8&255,b=c&255;
                    float mask=ramp((Math.max(r,b)-g+4)/10f)*ramp((yy-130)/35f)*ramp((250-yy)/30f);
                    float threshold=(route==2?20000:7000)*mask;
                    float old=0,best=Float.MAX_VALUE;int alt=ink;
                    for(int k=0;k<3;k++){float d=rgb[k]-palette[ink][k];old+=d*d;}
                    for(int z=0;z<5;z++){float d=0;for(int k=0;k<3;k++){float e=rgb[k]-palette[z][k];d+=e*e;}if(d<best){best=d;alt=z;}}
                    if(best-old<threshold)ink=alt;
                }
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=(route==2?.50f:.40f)*Math.max(coolMask(c),pinkMask(c))*ramp((35-Math.max(g1,g2))/30f);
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
