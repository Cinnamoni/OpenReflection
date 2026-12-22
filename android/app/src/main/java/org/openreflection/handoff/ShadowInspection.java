// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Request-local diagnostic data from Adaptive's actual branch decision. */
final class ShadowInspection {
    private static final ThreadLocal<byte[]> masks=new ThreadLocal<>();
    static void begin(int pixels){masks.set(new byte[pixels]);}
    static byte[] current(){return masks.get();}
    static byte[] end(){byte[] mask=masks.get();masks.remove();return mask;}
    static byte classify(int rgb,int cutoff,boolean fallback){
        int l=Quality.luma(rgb);
        int type=fallback?1:Math.abs(l-cutoff)<=6?2:3;
        if(l==0||l==255)type|=4;
        return (byte)type;
    }
    static void overlay(int[] display,byte[] mask,int width,int mat,boolean endpoints){
        int h=display.length/width;
        for(int i=0;i<display.length;i++){
            int x=i%width,y=i/width;
            if(x<mat||y<mat||x>=width-mat||y>=h-mat)continue;
            int type=mask[i]&3;
            if(type==0)continue;
            int tint=endpoints&&(mask[i]&4)!=0?0xffef4444:
                type==1?0xff3286ff:type==2?0xffffce36:0xff35c979;
            int c=display[i];
            display[i]=0xff000000|(((c>>16&255)+(tint>>16&255)*2)/3)<<16|
                (((c>>8&255)+(tint>>8&255)*2)/3)<<8|((c&255)+(tint&255)*2)/3;
        }
    }
}
