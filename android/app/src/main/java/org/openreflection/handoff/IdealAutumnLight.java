// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Preserve golden foliage, warm skin and dark navy material in
 * sunlit autumnal palettes. Retain the native gold table and mixed-material
 * targets. Gold-heavy route 6 already has stronger yellow compensation,
 * so its additional correction is deliberately gentler. */
final class IdealAutumnLight {
    private IdealAutumnLight(){}
    private static final int[] COMPACT={1,0,1,-1,1,1,0,1,2};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,gold=0,skin=0,red=0,blue=0,cyan=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark>=6L*n&&100L*dark<=20L*n&&100L*bright>=30L*n&&100L*bright<=65L*n
            &&100L*gold>=25L*n&&100L*red>=20L*n&&100L*red<50L*n&&100L*skin>=5L*n
            &&100L*blue<6L*n&&100L*cyan<10L*n&&100L*green<10L*n;
    }
    static float redMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-25)/30f)*ramp((r-b-18)/28f)*ramp((y-38)/28f)*ramp((178-y)/36f)*ramp((32-(g-b))/22f);
    }
    static float goldMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-b-15)/30f)*ramp((r-g-2)/13f)*ramp((y-135)/40f)*ramp((251-y)/28f);
    }
    static float darkMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((y-16)/22f)*ramp((100-y)/28f)*ramp((b-r+3)/14f)*ramp((b-g+3)/14f);
    }
    static float skinMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-5)/18f)*ramp((35-(r-g))/15f)*ramp((g-b+2)/12f)*ramp((38-(g-b))/18f)*ramp((y-130)/38f)*ramp((249-y)/24f);
    }
    static int target(int t,int c,int[][] pal,int route){
        float red=redMask(c),gold=goldMask(c),skin=skinMask(c),dark=darkMask(c);
        int l=t>>16&255,u=t>>8&255,z=t&255;
        float dl=(route==6?-5:-8)*Math.max(gold,skin);
        float du=(route==6?5:16)*gold, dz=(route==6?0:-2)*Math.max(gold,skin);
        return Ultra.rgb(Render.clip(Math.round(l+dl)),Render.clip(Math.round(u+du+(pal[4][1]-u)*.08f*dark)),Render.clip(Math.round(z+dz+(pal[4][2]-z)*.08f*dark)));
    }
    static byte[] raster(int[] pixels,Panel ideal,int route){return raster(pixels,ideal,route,false);}
    static byte[] raster(int[] pixels,Panel ideal,int route,boolean warmViolet){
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
                int base=IdealGold.target(ideal.mapped(IdealLight.target(c)),c,route,palette[2][1],palette[2][2]);
                
                if(route==4)base=IdealGold.mixedTarget(base,c,palette[4][1],palette[4][2]);int t=target(base,c,palette,route);
                // Local cool material/skin refinements for the warm-violet scene family.
                float metal=warmViolet?IdealGold.warmVioletMask(c):0;
                if(metal>0)t=IdealGold.warmVioletTarget(t,c,palette,metal);
                float formalSkin=warmViolet?IdealWarmToneInk.mask(c):0;
                if(formalSkin>0)t=IdealWarmToneInk.target(t,c,palette,formalSkin);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                if(metal>0)ink=IdealGold.protectWarmViolet(ink,c,rgb,palette,metal);
                if(formalSkin>0)ink=IdealGold.warmVioletSkinChoose(ink,rgb,palette,formalSkin);
                // Re-apply the guard after the local pigment cost.
                if(warmViolet)ink=IdealTone.protectWhite(ink,yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=.35f*Math.max(Math.max(redMask(c),goldMask(c)),darkMask(c));
                f=Math.max(f,0.85f*metal);f=Math.max(f,.65f*formalSkin);
                f*=ramp((35-Math.max(g1,g2))/30f);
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
