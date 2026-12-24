// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Compose the independent Ideal luminance shoulder with the cyan gradient
 * route for bright cool landscapes. The original cyan strength is retained
 * when that route already applies. Small, textured low-light regions in
 * otherwise high-key cool scenes receive a mild cyan/white-speck guard. */
final class IdealDaylightSky {
    private IdealDaylightSky(){}
    static int route(int[] src,int w,int left,int top,int right,int bottom,int scene){
        if((scene&255)!=0)return 0;
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,bright=0,cyan=0,dark=0,deep=0,red=0,texture=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l>185)bright++;
                if(l<65)dark++;
                if(l<35)deep++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(r-g>32&&r-b>35&&l>48)red++;

            }
        }
        if(n==0||100L*bright<25L*n||100L*cyan<35L*n||100L*deep>8L*n||100L*red>=12L*n)return 0;
        if(scene>0)return scene>>>8;
        if(100L*dark<5L*n||100L*dark>15L*n)return 0;
        // Inspect neighboring source pixels only after the cheaper palette
        // guard passes. Most images avoid this second sampling pass.
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                if(l<=25||l>=240)continue;
                int d=0;
                for(int j=0;j<4;j++){
                    int off=j==0?-step:j==1?step:j==2?-step*w:step*w;
                    int q=src[i+off];
                    d=Math.max(d,Math.max(Math.abs(r-(q>>16&255)),Math.max(Math.abs(g-(q>>8&255)),Math.abs(b-(q&255)))));
                }
                if(d>25)texture++;
            }
        }
        return 100L*texture>=30L*n?4:0;
    }
    static byte[] raster(int[] pixels,Panel ideal,int strength){
        int w=FrameTools.width(pixels);
        for(int y=0;y<pixels.length/w;y++){
            FrameTools.checkpoint(y);
            for(int x=0,i=y*w;x<w;x++,i++)pixels[i]=IdealLight.target(pixels[i]);
        }
        return IdealTone.raster(pixels,ideal,strength<<8);
    }
}
