// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Optional sub-pixel-scale RGB softening before Spectra 6 quantisation.
 * A blend of an unmodified raster and a separable binomial Gaussian
 * (sigma = one native pixel at full strength). The smaller preview
 * resolutions use a variance-scaled blend, not a full preview-pixel blur.
 */
final class IdealSoftening {
    private IdealSoftening(){}
    static void apply(int[] p,int amount){
        if(amount<=0)return;
        int w=FrameTools.width(p),h=p.length/w;
        if(w<1||h<1||w*h!=p.length)return;
        int mix=(int)Math.round(Math.min(100,amount)*256.0*w*w/(100.0*1200*1200));
        mix=Math.min(256,mix);
        if(mix==0)return;
        final int weight=mix;
        int[] horizontal=new int[p.length];
        RenderWorkers.ranges(h,p.length,(start,end)->{
            for(int y=start;y<end;y++){
                FrameTools.checkpoint(y);
                int row=y*w;
                for(int x=0;x<w;x++){
                    int i=row+x;
                    horizontal[i]=binomial(p[row+Math.max(0,x-2)],p[row+Math.max(0,x-1)],p[i],
                        p[row+Math.min(w-1,x+1)],p[row+Math.min(w-1,x+2)]);
                }
            }
        });
        RenderWorkers.ranges(h,p.length,(start,end)->{
            for(int y=start;y<end;y++){
                FrameTools.checkpoint(y);
                int row=y*w,a=Math.max(0,y-2)*w,b=Math.max(0,y-1)*w,d=Math.min(h-1,y+1)*w,e=Math.min(h-1,y+2)*w;
                for(int x=0;x<w;x++){
                    int i=row+x,c=p[i];
                    int blurred=binomial(horizontal[a+x],horizontal[b+x],horizontal[i],horizontal[d+x],horizontal[e+x]);
                    // Preserve high-contrast contours, including isoluminant colour edges.
                    // Read immutable horizontal samples so worker order cannot affect output.
                    int edge=Math.max(delta(c,horizontal[i]),delta(c,blurred));
                    int weightHere=Math.min(weight,Math.max(3,weight*24/(24+Math.max(0,edge-5))));
                    p[i]=(c&0xff000000)|blend(c,blurred,weightHere,16)<<16|blend(c,blurred,weightHere,8)<<8|blend(c,blurred,weightHere,0);
                }
            }
        });
    }
    private static int delta(int a,int b){
        return Math.max(Math.abs((a&255)-(b&255)),Math.max(
            Math.abs(((a>>>8)&255)-((b>>>8)&255)),Math.abs(((a>>>16)&255)-((b>>>16)&255))));
    }
    private static int binomial(int a,int b,int c,int d,int e){
        return channel(a,b,c,d,e,16)<<16|channel(a,b,c,d,e,8)<<8|channel(a,b,c,d,e,0);
    }
    private static int channel(int a,int b,int c,int d,int e,int shift){
        return (((a>>>shift)&255)+4*((b>>>shift)&255)+6*((c>>>shift)&255)+4*((d>>>shift)&255)+((e>>>shift)&255)+8)>>4;
    }
    private static int blend(int a,int b,int weight,int shift){
        return (((a>>>shift)&255)*(256-weight)+((b>>>shift)&255)*weight+128)>>8;
    }
}
