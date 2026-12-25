// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Reduce conspicuous cool pigment dots in warm light midtones.
 * Local warm opponent targets retain hue differences, including blush;
 * genuine dark, cool, gold and neutral material is not retuned. */
final class IdealWarmToneInk {
    private IdealWarmToneInk(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,skin=0,blush=0,dark=0,bright=0,muted=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>14&&r-g<65&&g-b>-12&&g-b<25&&l>90&&l<236)blush++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*skin>=20L*n&&100L*blush>=20L*n&&100L*bright>=4L*n&&100L*bright<=55L*n
            &&100L*dark<=40L*n&&100L*muted>=35L*n&&100L*red<45L*n&&100L*green<8L*n;
    }
    static float mask(int c){
       int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
       return ramp((r-g-4)/13f)*ramp((45-(r-g))/15f)*ramp((g-b+9)/14f)*ramp((42-(g-b))/18f)
         *ramp((y-95)/45f)*ramp((248-y)/32f);
    }
    static float distance(float[] a,int[] b){float d=0;for(int k=0;k<3;k++){float x=a[k]-b[k];d+=x*x;}return d;}
    static int target(int t,int c,int[][]pal,float m){
        int l=t>>16&255,u=t>>8&255,z=t&255,r=c>>16&255,g=c>>8&255,b=c&255;float mix=.07f*m;
        float yfrac=ramp((g-b+3)/33f),tu=pal[3][1]+(pal[2][1]-pal[3][1])*yfrac,tv=pal[3][2]+(pal[2][2]-pal[3][2])*yfrac;
        return Ultra.rgb(Render.clip(Math.round(l+3f*m)),Render.clip(Math.round(u+(tu-u)*mix)),Render.clip(Math.round(z+(tv-z)*mix)));
    }
    static int choose(int pick,int c,float[] coords,int[][]pal,float m){
        if((pick!=4&&pick!=5)||m<=0)return pick;
        float penalty=30000*m;
        float best=Float.MAX_VALUE;int ink=pick;
        for(int k=0;k<6;k++){float d=distance(coords,pal[k])+(k==4?penalty:k==5?penalty*.7f:k==0?3000*m:0);if(d<best){best=d;ink=k;}}
        return ink;
    }
    static byte[] raster(int[] pixels,Panel ideal,int route){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        if(route==0&&IdealLight.acceptsStoneShade(pixels,w,h))return IdealLight.stoneRaster(pixels,ideal,w,h,true);
        return rasterBase(pixels,ideal,route);
    }
    static byte[] rasterBase(int[]pixels,Panel ideal,int route){
        return IdealYellowFeedback.select(pixels,p->rasterPass(p,ideal,route,false),p->rasterPass(p,ideal,route,true));
    }
    private static byte[] rasterPass(int[]pixels,Panel ideal,int route,boolean yellowFeedback){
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
                int base=ideal.mapped(IdealLight.target(c));if(route>0)base=IdealGold.target(base,c,route,palette[2][1],palette[2][2]);if(route==4)base=IdealGold.mixedTarget(base,c,palette[4][1],palette[4][2]);float m=mask(c);int t=target(base,c,palette,m);float ym=yellowFeedback?IdealYellowFeedback.confidence(t,c,IdealYellowFeedback.mask(c)):0;if(ym>0)t=IdealYellowFeedback.target(t,c,palette,ym);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int pick=ideal.choose(key);if(route==4)pick=IdealTone.protectWhite(pick,yy,rgb,palette,4);int ink=choose(pick,c,rgb,palette,m);if(ym>0)ink=IdealYellowFeedback.choose(ink,c,rgb,palette,ym);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=.65f*m*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*IdealYellowFeedback.transport(k,ym);
                }
                if(f>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*IdealYellowFeedback.transport(k,ym);
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }


}
