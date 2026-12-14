package org.openreflection.handoff;

final class HueMixer {
    // Eight circular bands and a separate, feathered warm midtone mask.
    private static final int[] centres={0,30,60,120,180,235,275,320,360};
    static double hue(int r,int g,int b,int hi,int span){
        double h=60.*(hi==r?(g-b)/(double)span:hi==g?2+(b-r)/(double)span:4+(r-g)/(double)span);
        return h<0?h+360:h;
    }
    static double skin(double h,int light,int span){
        return Math.max(0,1-Math.abs(h-23)/21)*Math.min(1,Math.max(0,(light-42)/50.))
            *Math.min(1,Math.max(0,(240-light)/38.))*Math.min(1,Math.max(0,(176-span)/64.));
    }
    static int band(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,hi=Math.max(r,Math.max(g,b)),span=Cartoon.spread(r,g,b);
        if(span<8)return -1;
        double h=hue(r,g,b,hi,span);
        if(skin(h,hi-span/2,span)>.52)return 8;
        int i=0;while(h>centres[i+1])i++;
        return (h*2>centres[i]+centres[i+1]?i+1:i)%8;
    }
    static int channel(double h,double l,double chroma){
        double k=(h+360)%360/30;
        double wave=Math.max(-1,Math.min(1,Math.min(k-3,9-k)));
        return Render.clip((int)Math.round(l-chroma*.5*wave));
    }
    static int apply(int c,int[] mix){
        if(mix==null)return c;
        int r=c>>16&255,g=c>>8&255,b=c&255,hi=Math.max(r,Math.max(g,b)),span=Cartoon.spread(r,g,b);
        if(span<4)return c;
        double h=hue(r,g,b,hi,span),l=hi-span*.5;
        int i=0;while(h>centres[i+1])i++;
        int a=i*3,z=((i+1)%8)*3;
        double t=SpectraLooks.ramp((h-centres[i])/(centres[i+1]-centres[i]));
        double f=SpectraLooks.ramp((span-4)/18.),s=skin(h,(int)l,span);
        double dh=f*(mix[a]*(1-t)+mix[z]*t+s*mix[24]);
        double ds=f*(mix[a+1]*(1-t)+mix[z+1]*t+s*mix[25]);
        double dl=f*(mix[a+2]*(1-t)+mix[z+2]*t+s*mix[26]);
        if(dh==0&&ds==0&&dl==0)return c;
        double sat=Math.max(0,Math.min(1,span/(255-Math.abs(2*l-255))*(1+ds/100)));
        l=Math.max(0,Math.min(255,l+dl*1.275));
        double chroma=sat*(255-Math.abs(2*l-255));
        h+=dh;
        return Ultra.rgb(channel(h,l,chroma),channel(h-120,l,chroma),channel(h+120,l,chroma));
    }
}
