package org.openreflection.handoff;

import java.util.Arrays;

/** Reference-relative calibration. All target transforms are baked before rendering. */
final class OpenInk {
    private static int[] last;
    private static Panel[] bank;

    static synchronized Panel[] tables(int[] samples) {
        if (samples == null || (samples.length != 6 && samples.length != 51))
            samples = Studio.PAPER;
        for (int s=0;s<=16;s+=8)
            if (ch(samples[1],s)-ch(samples[0],s)<40) samples=Studio.PAPER;
        if (Arrays.equals(last,samples)) return bank.clone();
        Panel[] slots=new Panel[SpectraLooks.names.length];
        slots[0]=Prism.base();
        OpenInk correction=Arrays.equals(samples,Studio.PAPER)?null:new OpenInk(samples);
        for(int i=1;i<6;i++)slots[i]=slots[0].style(i,correction);
        slots[6]=Panel.adaptive(slots);
        for(int i=7;i<slots.length;i++)
            slots[i]=i==SpectraLooks.STANDARD_PLUS?Panel.standardPlus(correction):slots[0].style(i,correction);
        last=samples.clone();
        bank=slots;
        return slots.clone();
    }

    private static int ch(int c,int s){return c>>>s&255;}
    private static double norm(int c,int[] p,int s){
        int black=ch(p[0],s);
        return 255.0*(ch(c,s)-black)/(ch(p[1],s)-black);
    }
    private static final int N=17;
    private final float[][] field=new float[4][N*N*N];

    OpenInk(int[] samples){
        // Fit the inverse response in paper-relative RGB. Each pair has three
        // coverage fractions on the chart. Estimate missing pairs from solids.
        int n=samples.length;
        double[][] ref=new double[n][3],err=new double[n][3];
        int[] p=Studio.PAPER;
        for(int i=0;i<n;i++) for(int k=0;k<3;k++){
            int s=16-8*k,a=LabSheet.left[i],b=LabSheet.right[i];
            double t=LabSheet.amount[i]*.25;
            double target=norm(p[a],p,s)*(1-t)+norm(p[b],p,s)*t;
            ref[i][k]=target;
            err[i][k]=Math.max(-40,Math.min(40,target-norm(samples[i],samples,s)));
        }
        // Regularised inverse-distance interpolation avoids abrupt patch boundaries.
        for(int i=0;i<N*N*N;i++){
            double r=i/(N*N)*255./16,g=i/N%N*255./16,b=i%N*255./16;
            double wsum=0,dr=0,dg=0,db=0;
            for(int j=0;j<n;j++){
                double x=r-ref[j][0],y=g-ref[j][1],z=b-ref[j][2];
                double d=625+x*x+1.35*y*y+z*z,w=1/(d*d);
                wsum+=w;dr+=w*err[j][0];dg+=w*err[j][1];db+=w*err[j][2];
            }
            field[0][i]=(float)(dr/wsum);
            field[1][i]=(float)(dg/wsum);
            field[2][i]=(float)(db/wsum);
            field[3][i]=(float)((.213*dr+.715*dg+.072*db)/wsum);
        }
    }
    private static double lerp(float[] f,int i,double t){return f[i]+t*(f[i+1]-f[i]);}
    private static double plane(float[] f,int i,double y,double z){
        return (1-y)*lerp(f,i,z)+y*lerp(f,i+N,z);
    }
    int target(int r,int g,int b){
        double x=r*16./255,y=g*16./255,z=b*16./255;
        int u=Math.min(15,(int)x),v=Math.min(15,(int)y),w=Math.min(15,(int)z);
        int i=(u*N+v)*N+w;
        x-=u;y-=v;z-=w;
        double l=(54*r+183*g+19*b)/256.,mid=l*(255-l)/16256.25;
        double chroma=SpectraLooks.ramp(Cartoon.spread(r,g,b)/36.);
        double neutral=(1-x)*plane(field[3],i,y,z)+x*plane(field[3],i+N*N,y,z);
        int out=0xff000000;
        for(int k=0;k<3;k++){
            float[] f=field[k];
            double delta=(1-x)*plane(f,i,y,z)+x*plane(f,i+N*N,y,z);
            double correction=neutral*(1-chroma)+delta*chroma;
            int c=k==0?r:k==1?g:b;
            double value=c+mid*.72*correction;
            out|=Render.clip((int)Math.round(value))<<(16-8*k);
        }
        return out;
    }
}
