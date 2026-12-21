// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Scalar legacy preview reference retained for regression tests. */
final class LocalEditsReference {
    // Only the displayed copy passes through this function.
    static void simulate(int[] display,int w,int lamp,int distance){
        simulate(display,w,lamp,distance,false);
    }
    static void simulate(int[] display,int w,int lamp,int distance,boolean ringlet){
        float r=1,g=1,b=1;
        if(lamp==1){g=.91f;b=.76f;}
        if(lamp==2){r=.87f;g=.95f;}
        if(lamp==3){r=.62f;g=.59f;b=.55f;}
        if(lamp!=0)for(int i=0;i<display.length;i++){
            int c=display[i];
            display[i]=Ultra.rgb(Math.round((c>>16&255)*r),Math.round((c>>8&255)*g),Math.round((c&255)*b));
        }
        // Same pixel grid, smaller physical pixels at the same viewing distance.
        float density=ringlet?13.3f/10f:1f;
        int radius=Math.round((distance==1?1:distance==2?2:distance==3?4:0)*w/1200f*density);
        if(radius==0)return;
        int[] tmp=new int[display.length];
        for(int pass=0;pass<2;pass++){
            int step=pass==0?1:w,limit=pass==0?w:display.length/w;
            int[] from=pass==0?display:tmp,to=pass==0?tmp:display;
            for(int i=0;i<display.length;i++){
                int pos=i/step%limit,sum=0,sr=0,sg=0,sb=0;
                for(int k=Math.max(-pos,-radius);k<=Math.min(radius,limit-pos-1);k++){
                    int c=from[i+k*step],weight=radius+1-Math.abs(k);
                    sr+=(c>>16&255)*weight;sg+=(c>>8&255)*weight;sb+=(c&255)*weight;sum+=weight;
                }
                to[i]=Ultra.rgb(sr/sum,sg/sum,sb/sum);
            }
        }
    }
}
