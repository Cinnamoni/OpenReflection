// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Broad muted-sage regions need different ink handling in warm
 * lamplight, a cool charcoal portrait, and bright pastel illustrations. */
final class SageScene {
    static final int NONE=0,WARM_LIGHT=1,PALE_SAGE=2,CHARCOAL=3;
    static int classify(int[] source,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),total=0,warm=0,deep=0,dark=0,bright=0,sage=0,pale=0,blue=0;
        for(int y=top;y<bottom;y+=step){
            FrameTools.checkpoint(y);
            for(int x=left;x<right;x+=step){
                int s=source[y*w+x],r=s>>16&255,g=s>>8&255,b=s&255,l=Quality.luma(s),span=Cartoon.spread(r,g,b);
                total++;
                if(l<40)dark++;
                if(l>=5&&l<40&&span<25)deep++;
                if(l>=10&&l<110&&r-g>4&&g>=b)warm++;
                if(l>=200)bright++;
                if(l<55&&b-r>=5&&b-g>=2&&span<35)blue++;
                if(l>=75&&l<235&&g-r>=2&&g-b>=2&&span<65)sage++;
                if(l>=165&&l<235&&g-r>=2&&g-b>=2&&span<45)pale++;
            }
        }
        if(total==0)return NONE;
        if(dark*100L>=40L*total&&deep*100L>=30L*total&&warm*100L>=25L*total&&sage*100L>=4L*total&&bright*100L>=2L*total)return WARM_LIGHT;
        if(dark*100L>=42L*total&&deep*100L>=35L*total&&blue*100L>=30L*total&&sage*100L>=3L*total&&bright*100L>=4L*total)return CHARCOAL;
        if(pale*100L>=15L*total&&sage*100L>=20L*total&&bright*100L>=16L*total)return PALE_SAGE;
        return NONE;
    }
    private SageScene(){}
}
