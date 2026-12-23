// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Scene guard for daylight artwork with broad, subdued cool shadows and
 * pale sage midtones. The warm blue-free shadow mix can turn such cloth
 * olive; use the existing cool-reflectance recovery instead. */
final class MutedDaylight {
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}

    static boolean matches(int[] source,int w){
        int h=source.length/w,step=Math.max(1,Math.round(w*4/1200f));
        int total=0,cool=0,sage=0,bright=0,warm=0;
        for(int y=0;y<h;y+=step){
            FrameTools.checkpoint(y);
            for(int x=0;x<w;x+=step){
                int c=source[y*w+x];if((c&0xffffff)==0xffffff)continue;
                total++;
                int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                int span=Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b));
                if(l>=18&&l<=100&&g-r>=4&&b-r>=2&&Math.abs(g-b)<=16&&span<=48)cool++;
                if(l>=95&&l<=230&&g-r>=3&&g-b>=2&&span<=70)sage++;
                if(l>=150)bright++;
                if(l>=18&&l<=105&&r-g>=6&&r-b>=10)warm++;
            }
        }
        // Require substantial cool fabric-like regions and bright surround.
        // Warm wicker, cool nights, neon scenes and high-key pastel fall back.
        return total>0&&cool*100L>=17L*total&&sage*100L>=5L*total&&
            bright*100L>=28L*total&&warm*100L<=14L*total;
    }

    static float sageMask(int s){
        int r=s>>16&255,g=s>>8&255,b=s&255,l=Quality.luma(s);
        int span=Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b));
        return ramp((g-r-1)/9f)*ramp((g-b-1)/8f)*ramp((72-span)/30f)
            *ramp((l-76)/40f)*ramp((235-l)/24f);
    }

    // Recover only luminance lost in the calibrated mapping of soft green
    // midtones. A small chroma reduction reduces visible pigment speckles.
    // Fade at dark shadows and white highlights; preserve other hues exactly.
    static int correct(int source,int target,int strength){
        float fade=sageMask(source)*Math.max(0,Math.min(100,strength))/100f;
        if(fade<=0)return target;
        int light=Quality.luma(source),y=Quality.luma(target);
        float dy=Math.min(26,Math.max(0,light-y)*.85f)*fade,k=1-.25f*fade;
        return Ultra.rgb(Render.clip(Math.round(y+((target>>16&255)-y)*k+dy)),
            Render.clip(Math.round(y+((target>>8&255)-y)*k+dy)),
            Render.clip(Math.round(y+((target&255)-y)*k+dy)));
    }
    private MutedDaylight(){}
}
