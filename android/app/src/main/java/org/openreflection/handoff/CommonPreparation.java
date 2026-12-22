// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Shared prefix of the editor preparation pipeline. Profile sharpening,
 * texture, local edits and rendering remain independent of this cache.
 */
final class CommonPreparation {
    static String key(Look v,boolean guard){
        return Arrays.asList(v.filter,v.sat,v.contrast,v.bright,
            Arrays.toString(v.bands),Arrays.toString(v.mixer),v.ev,v.curve,v.range,
            v.wr,v.wg,v.wb,v.lightCurve,guard).toString();
    }
    static void apply(int[] p,Look v,int width,int left,int top,int right,int bottom,boolean guard){
        RenderWorkers.rows(Math.max(0,right-left),Math.max(0,bottom-top),row->{
            int y=top+row;
            for(int x=left;x<right;x++){
                int i=y*width+x;
                int filtered=Pixel.filter(Studio.correct(p[i],v.wr,v.wg,v.wb,v.lightCurve),v.filter);
                p[i]=Colour.tune(Render.adjust(filtered,guard?Silk.saturation(filtered,v.sat):v.sat,v.contrast,v.bright),v.bands);
                if(v.mixer!=null)p[i]=HueMixer.apply(p[i],v.mixer);
            }
        });
        FrameTools.checkpoint(0);
        Paper.tone(p,v,Studio.PAPER);
        if(guard)Silk.smooth(p,width,left,top,right,bottom,false);
    }
    private CommonPreparation(){}
}
