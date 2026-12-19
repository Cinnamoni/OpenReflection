// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class Silk {
    static final int MODE=104;
    static int saturation(int c,int requested){
        if(requested<=100)return requested;
        int r=c>>16&255,g=c>>8&255,b=c&255;
        double vivid=SpectraLooks.ramp((Cartoon.spread(r,g,b)-55)/150.);
        double skin=SpectraLooks.skinMask(r,g,b);
        return 100+(int)Math.round((requested-100)*(1-.85*vivid)*(1-.65*skin));
    }

    // Cross the two-pixel neighbourhood only where colour and luminance agree.
    // Suppress colour speckle more strongly than luminance detail.
    static void smooth(int[] p,int w,int left,int top,int right,int bottom,boolean silk){
        int[] src=p.clone();
        for(int y=top;y<bottom;y++){
            FrameTools.checkpoint(y-top);
            for(int x=left;x<right;x++){
                int i=y*w+x,c=src[i];
                int r=c>>16&255,g=c>>8&255,b=c&255;
                int sum=0,dr=0,dg=0,db=0,limit=silk?44:26;
                for(int dy=-2;dy<=2;dy++){
                    if(y+dy<top||y+dy>=bottom)continue;
                    int radius=dy==0?2:Math.abs(dy)==1?1:0;
                    for(int dx=-radius;dx<=radius;dx++){
                        if(x+dx<left||x+dx>=right)continue;
                        int q=src[i+dy*w+dx],gap=RegionalDetail.gap(c,q);
                        if(gap>=limit)continue;
                        int weight=(limit-gap)*(6-dx*dx-dy*dy);
                        sum+=weight;
                        dr+=weight*((q>>16&255)-r);
                        dg+=weight*((q>>8&255)-g);
                        db+=weight*((q&255)-b);
                    }
                }
                float lum=(54*dr+183*dg+19*db)/256f;
                float chroma=silk?.95f:.55f,light=silk?.78f:.22f;
                float offset=lum*(light-chroma);
                p[i]=Ultra.rgb(r+Math.round((chroma*dr+offset)/sum),
                    g+Math.round((chroma*dg+offset)/sum),b+Math.round((chroma*db+offset)/sum));
            }
        }
    }

    // Roll off extreme sharpening requests while keeping the low range linear.
    static int detail(int value){
        int extra=Math.max(0,value-20);
        return Math.min(value,20+extra*40/(40+extra));
    }
    static byte[] render(int[] p,int strength,int edge,boolean mono,boolean smart){
        int w=FrameTools.width(p);
        smooth(p,w,0,0,w,p.length/w,true);
        return Regional.gradients(p,strength,edge/2,mono,smart);
    }
}
