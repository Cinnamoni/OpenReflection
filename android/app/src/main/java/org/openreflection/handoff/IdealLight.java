// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Monotone, source-referred luminance compensation for the Ideal spectral
 * table. A bounded highlight shoulder addresses its darker mixed colors
 * without changing the independent LUT, shadow floor or ink diffusion.
 * Interpolate toward white to retain source hue through the shoulder. */
final class IdealLight {
    private IdealLight(){}
    private static final float[] MIX=new float[256];
    static {
        for(int y=0;y<255;y++){
            float delta=Math.min((8+12*ramp((y-140)/55f))*ramp((y-75)/55f),.68f*(255-y));
            MIX[y]=delta/(255-y);
        }
    }
    private static float ramp(float x){
        float t=Math.max(0,Math.min(1,x));
        return t*t*(3-2*t);
    }
    // Avoid altering low-key lighting, high-key gold and already vivid
    // warm/green artwork. These source distributions are susceptible to
    // lost color separation or visible pigment texture when brightened.
    // This decision uses the visible source, never artwork identity.
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f));
        int count=0,deep=0,dark=0,bright=0,gold=0,red=0,green=0,muted=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                count++;
                if(l<35)deep++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(Cartoon.spread(r,g,b)<38)muted++;
            }
        }
        if(count==0)return false;
        return !(100L*deep>45L*count&&100L*dark>55L*count)
            &&!(100L*bright>80L*count&&100L*gold>60L*count)
            &&!(100L*red>60L*count&&100L*muted<20L*count)
            &&!(100L*green>25L*count&&100L*muted<35L*count);
    }
    static int target(int c){
        float f=MIX[Quality.luma(c)];
        if(f==0)return c;
        int r=c>>16&255,g=c>>8&255,b=c&255;
        return Ultra.rgb(Render.clip(Math.round(r+(255-r)*f)),
            Render.clip(Math.round(g+(255-g)*f)),Render.clip(Math.round(b+(255-b)*f)));
    }
    static byte[] raster(int[] pixels,Panel ideal){
        int w=FrameTools.width(pixels);
        for(int y=0;y<pixels.length/w;y++){
            FrameTools.checkpoint(y);
            for(int x=0,i=y*w;x<w;x++,i++)pixels[i]=target(pixels[i]);
        }
        return ideal.raster(pixels,100,0);
    }
}
