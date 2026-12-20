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
    // Last luminance pass before diffusion. Gaussian support extends to
    // diagonal neighbours (sqrt(2) px). Outer taps only detect overshoot.
    static void soften(int[] p,int amount){
        if(amount<=0)return;
        int w=FrameTools.width(p),h=p.length/w;
        byte[] y=new byte[p.length];
        for(int i=0;i<p.length;i++)y[i]=(byte)Quality.luma(p[i]);
        for(int row=1;row<h-1;row++){
            FrameTools.checkpoint(row);
            for(int x=1;x<w-1;x++){
                int i=row*w+x,l=y[i]&255,a=y[i-1]&255,b=y[i+1]&255,u=y[i-w]&255,d=y[i+w]&255;
                int dx=Math.abs(a-b),dy=Math.abs(u-d),edge=Math.max(dx,dy);
                if(edge<=12)continue;
                int step=dx>=dy?1:w;
                int along=dx>=dy?Math.max(Math.abs(l-u),Math.abs(l-d)):Math.max(Math.abs(l-a),Math.abs(l-b));
                double coherent=1-.8*SpectraLooks.ramp(along/(double)edge);
                double mix=amount*.01*coherent*SpectraLooks.ramp((edge-12)/68.);
                int corners=(y[i-w-1]&255)+(y[i-w+1]&255)+(y[i+w-1]&255)+(y[i+w+1]&255);
                double mean=(4*l+2*(a+b+u+d)+corners)/16.;
                double target=l+mix*(mean-l);
                if((step==1?x:row)>=2&&(step==1?x<w-2:row<h-2)){
                    int left=y[i-2*step]&255,right=y[i+2*step]&255;
                    int bound=Math.max(Math.min(left,right),Math.min(Math.max(left,right),l));
                    // Only damp narrow rims adjacent to a sustained step.
                    if(Math.abs(left-right)>edge*.6&&Math.abs(l-bound)<=32)
                        target+=(bound-l)*.70*Math.min(1,mix/.35);
                }
                int c=p[i],r=c>>16&255,g=c>>8&255,blue=c&255;
                int shift=Math.max(-Math.min(r,Math.min(g,blue)),Math.min(255-Math.max(r,Math.max(g,blue)),
                    (int)Math.round(Math.max(-l,Math.min(255-l,target-l)))));
                p[i]=c+shift*65793;
            }
        }
    }

    static byte[] render(int[] p,int strength,int edge,boolean mono,boolean smart){
        return render(p,strength,edge,mono,smart,Prism.base());
    }
    static byte[] render(int[] p,int strength,int edge,boolean mono,boolean smart,Panel inks){
        int w=FrameTools.width(p);
        smooth(p,w,0,0,w,p.length/w,true);
        return Regional.gradients(p,strength,edge<0?-1:edge/2,mono,smart,inks);
    }
}
