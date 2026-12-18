// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Tone compression for emissive artwork, before the single colour lookup. */
final class Reflective {
    static void adapt(int[] p,int amount){
        if(amount<=0)return;
        float strength=Math.min(100,amount)/100f;
        int w=FrameTools.width(p);
        for(int i=0;i<p.length;i++){
            if(i%w==0)FrameTools.checkpoint(i/w);
            int c=p[i],r=c>>16&255,g=c>>8&255,b=c&255;
            int low=Math.min(r,Math.min(g,b)),hi=Math.max(r,Math.max(g,b)),spread=hi-low;
            if(hi==0||low==255)continue;
            float y=Quality.luma(c)/255f,s=spread/255f;
            float glow=4*y*(1-y)*(21-16*y+10*s)*strength;
            float chroma=strength*(s*.16f+.08f)*(1-y);
            // One common gain keeps red/blue and blue/green ratios stable.
            float floor=low+glow;
            float scale=spread==0?1:Math.min(1+chroma,(255-floor)/spread);
            p[i]=Ultra.rgb(Math.round(floor+(r-low)*scale),Math.round(floor+(g-low)*scale),
                Math.round(floor+(b-low)*scale));
        }
    }

    static int strength(int base,int y,int range,boolean skin,boolean ink,boolean anime){
        int fraction=range>=30?100:y>=242?30:range>=5?100:skin?65:y<40?80:anime?75:90;
        if(ink)fraction=100;
        return (base*fraction+50)/100;
    }
}
