// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Recovers low-light separation compressed by a Skipper camera table. */
final class SkipperShadowLift {
    private static final int REACH=5,FINE=2;

    static void apply(int[] source,int[] mapped,int w,int strength,boolean[] noWhite){
        apply(source,mapped,w,strength,noWhite,false);
    }
    static void apply(int[] source,int[] mapped,int w,int strength,boolean[] noWhite,boolean roseGuard){
        int h=source.length/w;
        float power=Math.max(0,Math.min(100,strength))/100f;
        if(power==0)return;
        if(h<=2*REACH)return;
        RenderWorkers.desktopRanges(h-2*REACH,source.length,(first,last)->
            liftRows(source,mapped,w,power,noWhite,roseGuard,first+REACH,last+REACH));
    }
    private static void liftRows(int[] source,int[] mapped,int w,float power,boolean[] noWhite,
                                 boolean roseGuard,int first,int last){
        for(int y=first;y<last;y++){
            FrameTools.checkpoint(y);
            for(int x=REACH;x<w-REACH;x++){
                int i=y*w+x,c=source[i],light=Quality.luma(c);
                if(light<18||light>111||SpectraRange.neutral(c)
                    ||(c&255)>Math.max(c>>16&255,c>>8&255)+10
                    ||(c>>8&255)>Math.max(c>>16&255,c&255)+18)continue;
                int u=Quality.luma(source[i-REACH*w]),d=Quality.luma(source[i+REACH*w]);
                int a=Quality.luma(source[i-REACH]),b=Quality.luma(source[i+REACH]);
                int ul=Quality.luma(source[i-REACH*w-REACH]),ur=Quality.luma(source[i-REACH*w+REACH]);
                int dl=Quality.luma(source[i+REACH*w-REACH]),dr=Quality.luma(source[i+REACH*w+REACH]);
                int hi=Math.max(Math.max(Math.max(u,d),Math.max(a,b)),Math.max(Math.max(ul,ur),Math.max(dl,dr)));
                int low=Math.min(Math.min(Math.min(u,d),Math.min(a,b)),Math.min(Math.min(ul,ur),Math.min(dl,dr)));
                float texture=ramp((hi-low-3)/16f)*ramp((62-hi+low)/20f);
                float shadow=ramp((light-18)/19f)*ramp((112-light)/33f);
                float edge=ramp((36-Math.max(hi-light,light-low))/20f);
                float local=(u+d+a+b+ul+ur+dl+dr)/8f;
                float finer=(Quality.luma(source[i-FINE])+Quality.luma(source[i+FINE])
                    +Quality.luma(source[i-w*FINE])+Quality.luma(source[i+w*FINE]))/4f;
                int target=mapped[i],deficit=Math.max(0,light-Quality.luma(target));
                // Correct part of the lost tone without changing either color-opponent
                // channel. Two spatial scales add back wicker/foliage texture.
                float lift=Math.min(12,deficit*.48f)*(.65f+.35f*texture);
                float relief=light-(.28f*finer+.72f*local);
                float detail=Math.min(10,Math.max(-7,relief))*.83f*texture;
                float change=power*shadow*edge*(lift+detail);
                // Warm-shadow lift can push muted pink into orange. Fade
                // it out only where a rose-lit scene has real pink chroma.
                if(roseGuard){
                    int rr=c>>16&255,gg=c>>8&255,bb=c&255;
                    change*=1-ramp((rr-gg-12)/14f)*ramp((bb-gg-2)/8f);
                }
                // The recovered area gets its new tone from colored pigments,
                // not paper-white dots. Keep glints and hard edges eligible.
                if(change>.25f&&light<=106&&hi<116&&Math.abs(hi-light)<27&&Math.abs(light-low)<27)
                    noWhite[i]=true;
                int drgb=Math.round(change);
                int r=target>>16&255,g=target>>8&255,b2=target&255;
                drgb=Math.max(-Math.min(r,Math.min(g,b2)),Math.min(drgb,255-Math.max(r,Math.max(g,b2))));
                if(drgb!=0)mapped[i]=Ultra.rgb(r+drgb,g+drgb,b2+drgb);
            }
        }
    }
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    private SkipperShadowLift(){}
}
