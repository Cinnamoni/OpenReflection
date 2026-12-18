// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** OKLab residuals from six solids and, when available, 45 measured mixtures.
 * Build the inverse field once. The hot path still uses one panel lookup. */
final class InkThree {
    private static final int N=17;
    private final double[][] correction=new double[3][N*N*N];
    private static final double[] LINEAR=new double[256];
    static {
        for(int i=0;i<256;i++){
            double x=i/255.;
            LINEAR[i]=x<=.04045?x/12.92:Math.pow((x+.055)/1.055,2.4);
        }
    }
    private static int channel(int c,int k){return c>>>(16-8*k)&255;}
    private static int relative(int c,int k,int[] paper){
        int black=channel(paper[0],k);
        return Render.clip((int)Math.round(255.*(channel(c,k)-black)/(channel(paper[1],k)-black)));
    }
    static double[] lab(int r,int g,int b){
        double x=LINEAR[r],y=LINEAR[g],z=LINEAR[b];
        double l=Math.cbrt(.4122214708*x+.5363325363*y+.0514459929*z);
        double m=Math.cbrt(.2119034982*x+.6806995451*y+.1073969566*z);
        double s=Math.cbrt(.0883024619*x+.2817188376*y+.6299787005*z);
        return new double[]{.2104542553*l+.793617785*m-.0040720468*s,
            1.9779984951*l-2.428592205*m+.4505937099*s,
            .0259040371*l+.7827717662*m-.808675766*s};
    }
    private static double square(double v){return v*v;}
    private static double cube(double v){return v*v*v;}
    private static int srgb(double v){
        return Render.clip((int)Math.round(255*(v<=.0031308?12.92*v:1.055*Math.pow(v,1./2.4)-.055)));
    }

    InkThree(int[] samples){
        if(samples==Studio.PAPER)return;
        double[][] ref=new double[samples.length][],obs=new double[samples.length][];
        int[] paper=Studio.PAPER;
        for(int i=0;i<samples.length;i++){
            int[] goal=new int[3];
            for(int k=0;k<3;k++){
                int x=channel(paper[LabSheet.left[i]],k),y=channel(paper[LabSheet.right[i]],k);
                int c=(x*(4-LabSheet.amount[i])+y*LabSheet.amount[i]+2)/4;
                goal[k]=relative(c<<(16-8*k),k,paper);
            }
            ref[i]=lab(goal[0],goal[1],goal[2]);
            obs[i]=lab(relative(samples[i],0,samples),relative(samples[i],1,samples),relative(samples[i],2,samples));
        }
        for(int j=0;j<N*N*N;j++){
            double[] target=lab(j/N/N*255/16,j/N%N*255/16,j%N*255/16);
            double sum=0;
            for(int i=0;i<samples.length;i++){
                double d=.003+square(target[0]-ref[i][0])+
                    1.6*(square(target[1]-ref[i][1])+square(target[2]-ref[i][2]));
                double w=1/(d*d);
                sum+=w;
                for(int k=0;k<3;k++)correction[k][j]+=w*(ref[i][k]-obs[i][k]);
            }
            for(double[] field:correction)field[j]=Math.min(.055,Math.max(-.055,field[j]/sum));
        }
    }
    private double interpolate(int k,int r,int g,int b){
        double x=r*16./255,y=g*16./255,z=b*16./255;
        int i=Math.min(15,(int)x),j=Math.min(15,(int)y),h=Math.min(15,(int)z);
        x-=i;y-=j;z-=h;
        double value=0;
        for(int p=0;p<8;p++){
            int a=p>>2,c=p>>1&1,d=p&1;
            value+=correction[k][((i+a)*N+j+c)*N+h+d]*(a==0?1-x:x)*(c==0?1-y:y)*(d==0?1-z:z);
        }
        return value;
    }
    int target(int r,int g,int b){
        if(r==g&&g==b)return Ultra.rgb(r,r,r);
        double[] v=lab(r,g,b);
        double chroma=Math.sqrt(square(v[1])+square(v[2]));
        double gate=SpectraLooks.ramp((chroma-.012)/.055);
        double violet=SpectraLooks.ramp((Math.min(r,b)-g)/65.);
        double skin=SpectraLooks.ramp((r-g)/42.)*SpectraLooks.ramp((g-b)/34.);
        double mid=4*v[0]*(1-v[0]);
        double l=v[0]+mid*(.018+.034*violet+.012*skin+.78*interpolate(0,r,g,b));
        double gain=(.16+.84*gate)*(1+gate*(.055+.18*violet-.085*skin));
        double a=v[1]*gain+.78*gate*interpolate(1,r,g,b);
        double t=v[2]*gain+.78*gate*interpolate(2,r,g,b);
        // Reduce chroma along a constant hue if the RGB projection clips.
        l=Math.max(0,Math.min(1,l));
        for(int step=0;;step++){
            double u=cube(l+.3963377774*a+.2158037573*t);
            double m=cube(l-.1055613458*a-.0638541728*t);
            double s=cube(l-.0894841775*a-1.291485548*t);
            double red=4.0767416621*u-3.3077115913*m+.2309699292*s;
            double green=-1.2684380046*u+2.6097574011*m-.3413193965*s;
            double blue=-.0041960863*u-.7034186147*m+1.707614701*s;
            if(step==12||Math.min(red,Math.min(green,blue))>=-.001&&Math.max(red,Math.max(green,blue))<=1.001)
                return Ultra.rgb(srgb(red),srgb(green),srgb(blue));
            a*=.94;t*=.94;
        }
    }
}
