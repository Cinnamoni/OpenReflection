// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Approximate the measured ink gamut in OKLab (lightness and hue bins). */
final class MeasuredGamut {
    private static final int L=16,H=36;
    private final double[][] boundary=new double[L+1][H];
    MeasuredGamut(double[][] points){
        for(double[] p:points){
            double chroma=Math.hypot(p[1],p[2]);
            if(chroma<.003)continue;
            int l=Math.max(1,Math.min(L-1,(int)Math.round(p[0]*L)));
            int h=(int)Math.floor(hue(p[1],p[2])+0.5)%H;
            boundary[l][h]=Math.max(boundary[l][h],chroma);
        }
        // Sparse bins have a conservative weighted estimate from nearby samples.
        double[][] filled=new double[L+1][H];
        for(int l=1;l<L;l++)for(int h=0;h<H;h++){
            double total=0,weight=0;
            for(int dl=-2;dl<=2;dl++)for(int dh=-3;dh<=3;dh++){
                int y=l+dl;if(y<=0||y>=L)continue;
                double c=boundary[y][(h+dh+H)%H];
                if(c<=0)continue;
                double w=1./(1+2*dl*dl+dh*dh);total+=w*c;weight+=w;
            }
            filled[l][h]=Math.max(boundary[l][h],weight==0?.035:total/weight);
        }
        for(int l=1;l<L;l++)boundary[l]=filled[l];
    }
    private static double hue(double a,double b){return (Math.atan2(b,a)/(2*Math.PI)*H+H)%H;}
    double limit(double light,double a,double b){
        double y=Math.max(0,Math.min(L,light*L)),x=hue(a,b);
        int l=Math.min(L-1,(int)y),h=(int)x;
        double t=y-l,s=x-h;
        return (1-t)*((1-s)*boundary[l][h]+s*boundary[l][(h+1)%H])
            +t*((1-s)*boundary[l+1][h]+s*boundary[l+1][(h+1)%H]);
    }
    double[] compress(double[] lab){
        double c=Math.hypot(lab[1],lab[2]);
        if(c<.003)return lab.clone();
        double max=limit(lab[0],lab[1],lab[2]),knee=.90*max;
        if(c<=knee)return lab.clone();
        double room=max-knee;
        // Continuous derivative at the knee; asymptotically approaches boundary.
        double target=room<=1e-8?0:knee+room*(1-Math.exp(-(c-knee)/room));
        return new double[]{lab[0],lab[1]*target/c,lab[2]*target/c};
    }
}
