// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/**
 * Display-only miniature of an already prepared six-pigment frame.
 * An exact 4x4 area filter mixes reflected light, rather than picking a few
 * saturated wire-code pixels. It avoids moire and a full-size decoded bitmap.
 */
final class SavedPanelPreview {
    static final int WIDTH=Photo.W/4, HEIGHT=Photo.H/4;
    private static final int MAX=65535;
    private static final class Transfer {
        static final int[] linear=new int[256], gamma=new int[MAX+1];
        static {
            for(int i=0;i<linear.length;i++){
                double v=i/255.0;
                linear[i]=(int)Math.round(MAX*(v<=0.04045?v/12.92:Math.pow((v+0.055)/1.055,2.4)));
            }
            for(int i=0;i<gamma.length;i++){
                double v=i/(double)MAX;
                gamma[i]=(int)Math.round(255*(v<=0.0031308?12.92*v:1.055*Math.pow(v,1/2.4)-0.055));
            }
        }
    }
    static int[] thumbnail(byte[] raw,int[] paper){
        if(raw.length!=Photo.W*Photo.H/2||paper.length<6)throw new IllegalArgumentException("Invalid saved image");
        int[] index=new int[16];
        Arrays.fill(index,-1);
        for(int i=0;i<6;i++)index[Photo.codes[i]]=i;
        // One lookup per packed pair, only 256 possible byte values.
        int[] rr=new int[256],gg=new int[256],bb=new int[256];
        Arrays.fill(rr,-1);
        for(int p=0;p<256;p++){
            int hi=index[p>>>4],lo=index[p&15];
            if(hi<0||lo<0)continue;
            int a=paper[hi],b=paper[lo];
            rr[p]=Transfer.linear[a>>>16&255]+Transfer.linear[b>>>16&255];
            gg[p]=Transfer.linear[a>>>8&255]+Transfer.linear[b>>>8&255];
            bb[p]=Transfer.linear[a&255]+Transfer.linear[b&255];
        }
        int[] out=new int[WIDTH*HEIGHT];
        int row=Photo.W/2;
        for(int y=0;y<HEIGHT;y++){
            FrameTools.checkpoint(y);
            for(int x=0;x<WIDTH;x++){
                int r=0,g=0,b=0,at=y*4*row+x*2;
                for(int dy=0;dy<4;dy++,at+=row){
                    int p=raw[at]&255,q=raw[at+1]&255;
                    if(rr[p]<0||rr[q]<0)throw new IllegalArgumentException("Invalid saved pigment");
                    r+=rr[p]+rr[q];g+=gg[p]+gg[q];b+=bb[p]+bb[q];
                }
                out[y*WIDTH+x]=0xff000000|Transfer.gamma[(r+8)/16]<<16|Transfer.gamma[(g+8)/16]<<8|Transfer.gamma[(b+8)/16];
            }
        }
        return out;
    }
    private SavedPanelPreview(){}
}
