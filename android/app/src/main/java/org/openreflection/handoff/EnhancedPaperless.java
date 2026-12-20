// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

final class EnhancedPaperless {
    static final String NAME="Enhanced Paperless";
    private static final int[] ORDER={1,0,3,2,4,5}; // DKE sample -> Photo ink
    private static final int N=13, SIZE=N*N*N;
    private static final Panel BASE=Dke133.TABLE;
    static final Panel TABLE=build();

    private static double linear(double x){
        x=Math.max(0,Math.min(255,x))/255;
        return x<=.04045?x/12.92:Math.pow((x+.055)/1.055,2.4);
    }
    private static double[] lab(double r,double g,double b){
        r=linear(r);g=linear(g);b=linear(b);
        double l=Math.cbrt(.41222147*r+.53633254*g+.05144599*b);
        double m=Math.cbrt(.21190350*r+.68069955*g+.10739696*b);
        double s=Math.cbrt(.08830246*r+.28171884*g+.62997870*b);
        return new double[]{.21045426*l+.79361779*m-.00407205*s,
            1.97799850*l-2.42859221*m+.45059371*s,
            .02590404*l+.78277177*m-.80867577*s};
    }

    // Estimate reflectance from actual serpentine diffusion coverage. Add
    // measured pair residuals with quadratic weights so pure inks stay fixed.
    private static double[] predict(int c){
        int[] pixels=new int[256];
        Arrays.fill(pixels,c);
        BASE.uniformPatch(pixels);
        double[] w=new double[6],rgb=new double[3];
        for(int pixel:pixels)for(int i=0;i<6;i++)
            if(pixel==Photo.palette[ORDER[i]]){w[i]+=1./256;break;}
        for(int k=0;k<3;k++){
            for(int i=0;i<6;i++)rgb[k]+=w[i]*Dke133.sample(i,k);
            int n=6;
            for(int i=0;i<6;i++)for(int j=i+1;j<6;j++,n+=3){
                double sum=w[i]+w[j];
                if(w[i]*w[j]==0)continue;
                double t=w[i]/sum;
                int q=(int)(4*t);
                double a=Dke133.sample(i,k),b=Dke133.sample(j,k);
                double lo=q==0?b:Dke133.sample(n+q-1,k);
                double hi=q==3?a:Dke133.sample(n+q,k);
                rgb[k]+=sum*sum*(lo+(hi-lo)*(4*t-q)-b-(a-b)*t);
            }
        }
        return lab(rgb[0],rgb[1],rgb[2]);
    }

    private static int node(int i){return (i%N)*255/(N-1);}
    private static int packed(int i){return node(i/N/N)<<16|node(i/N)<<8|node(i);}
    private static double sq(double x){return x*x;}

    private static double[] inverse(int index,double[][] seen){
        int r=node(index/N/N),g=node(index/N),b=node(index);
        double[] t=lab(r,g,b);
        double chroma=Math.hypot(t[1],t[2]);
        // Soft knee along the constant-hue ray. Narrower near black and white.
        double knee=.035+.085*4*t[0]*(1-t[0]);
        double scale=chroma<=knee?1:(knee+.09*Math.tanh((chroma-knee)/.09))/chroma;
        double a=t[1]*scale,h=t[2]*scale;
        // Small magenta bias for the reported cast, tapering on true greens.
        a+=.012*SpectraLooks.ramp(chroma/.05)*(1-.8*SpectraLooks.ramp(-a/.09));
        double[] cost=new double[SIZE];
        double best=Double.MAX_VALUE;
        for(int j=0;j<SIZE;j++){
            double[] p=seen[j];
            double hue=(a*p[2]-h*p[1])/Math.max(.035,chroma*scale);
            cost[j]=sq(p[0]-t[0])+1.6*sq(p[1]-a)+1.3*sq(p[2]-h)+sq(hue)
                +.000000045*(sq(node(j/N/N)-r)+sq(node(j/N)-g)+sq(node(j)-b));
            best=Math.min(best,cost[j]);
        }
        // Average nearby solutions to avoid discontinuous pigment switches.
        double[] result=new double[3];
        double total=0;
        for(int j=0;j<SIZE;j++){
            double w=1-(cost[j]-best)/.003;
            if(w<=0)continue;
            w=w*w;total+=w;
            result[0]+=w*node(j/N/N);result[1]+=w*node(j/N);result[2]+=w*node(j);
        }
        for(int k=0;k<3;k++)result[k]/=total;
        return result;
    }

    private static Panel build(){
        double[][] seen=new double[SIZE][],grid=new double[SIZE][];
        for(int i=0;i<SIZE;i++)seen[i]=predict(packed(i));
        for(int i=0;i<SIZE;i++)grid[i]=inverse(i,seen);
        byte[] data=new byte[18+4*262144];
        for(int i=0;i<18;i++)data[i]=(byte)BASE.component(i/3,i%3);
        int[] lower=new int[64];
        double[] frac=new double[64];
        for(int i=0;i<64;i++){
            double x=i*(N-1)/63.;
            lower[i]=Math.min(N-2,(int)x);frac[i]=x-lower[i];
        }
        for(int i=0;i<262144;i++){
            int x=i>>12,y=i>>6&63,z=i&63;
            int r=x*255/63,g=y*255/63,b=z*255/63;
            int base=BASE.mapped(r<<16|g<<8|b);
            int gray=BASE.mapped(((54*r+183*g+19*b+128)>>8)*65793)&255;
            double colour=SpectraLooks.ramp((Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b))-6)/25.);
            int start=(lower[x]*N+lower[y])*N+lower[z];
            for(int k=0;k<3;k++){
                double v=0;
                for(int j=0;j<8;j++){
                    int offset=(j>>2)*N*N+((j>>1)&1)*N+(j&1);
                    v+=grid[start+offset][k]*((j&4)==0?1-frac[x]:frac[x])
                        *((j&2)==0?1-frac[y]:frac[y])*((j&1)==0?1-frac[z]:frac[z]);
                }
                double target=.76*v+.24*(base>>(16-8*k)&255);
                data[18+3*i+k]=(byte)Math.round(gray+colour*(target-gray));
            }
            data[18+3*262144+i]=(byte)BASE.choose(i);
        }
        return Panel.measuredGrid(data);
    }
}
