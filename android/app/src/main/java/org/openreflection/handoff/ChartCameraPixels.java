// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Convert only the analysis stream. The actual calibration comes from the saved JPEG. */
final class ChartCameraPixels {
    static final class Plane {
        final byte[] bytes;
        final int rowStride,pixelStride;
        Plane(byte[] bytes,int rowStride,int pixelStride){
            this.bytes=bytes;this.rowStride=rowStride;this.pixelStride=pixelStride;
        }
        int at(int x,int y){return bytes[y*rowStride+x*pixelStride]&255;}
    }
    static final class Frame {
        final int[] pixels;
        final int width,height;
        Frame(int[] pixels,int width,int height){this.pixels=pixels;this.width=width;this.height=height;}
    }
    private static int clip(int x){return Math.max(0,Math.min(255,x));}
    static Frame convert(Plane y,Plane u,Plane v,int left,int top,int width,int height){
        double scale=Math.min(1,1280.0/Math.max(width,height));
        int w=Math.max(1,(int)(width*scale)),h=Math.max(1,(int)(height*scale));
        int[] pixels=new int[w*h];
        for(int row=0;row<h;row++){
            int sy=top+(int)((long)row*height/h);
            for(int col=0;col<w;col++){
                int sx=left+(int)((long)col*width/w);
                // Video-range YUV is sufficient for marker location and patch validation.
                int l=Math.max(0,y.at(sx,sy)-16),cb=u.at(sx/2,sy/2)-128,cr=v.at(sx/2,sy/2)-128;
                int r=clip((298*l+409*cr+128)>>8);
                int g=clip((298*l-100*cb-208*cr+128)>>8);
                int b=clip((298*l+516*cb+128)>>8);
                pixels[row*w+col]=0xff000000|(r<<16)|(g<<8)|b;
            }
        }
        return new Frame(pixels,w,h);
    }
}
