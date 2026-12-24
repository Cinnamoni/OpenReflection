package org.openreflection.handoff;

import java.util.Arrays;

/** Reference-relative calibration. All target transforms are baked before rendering. */
final class OpenInk {
    private static int[] last;
    private static Panel[] bank;
    private static String lastBase,lastImport;

    static synchronized Panel[] tables(int[] samples){return tables(samples,DerivedTableBank.AUTOMATIC,null);}
    static synchronized Panel[] tables(int[] samples,String preference,Panel imported) {
        if(!DerivedTableBank.validSamples(samples))samples=null;
        String base=DerivedTableBank.resolved(preference,samples!=null,imported!=null);
        String importedIdentity=DerivedTableBank.IMPORTED.equals(base)?imported.contentIdentity():null;
        if(bank!=null&&Arrays.equals(last,samples)&&java.util.Objects.equals(lastBase,base)
            &&java.util.Objects.equals(lastImport,importedIdentity))return bank.clone();
        Panel[] slots=new DerivedTableBank(samples,imported,preference).localTables();
        last=samples==null?null:samples.clone();
        lastBase=base;lastImport=importedIdentity;
        bank=slots;
        return slots.clone();
    }

    private static int ch(int c,int s){return c>>>s&255;}
    private static double norm(int c,int[] p,int s){
        int black=ch(p[0],s);
        return 255.0*(ch(c,s)-black)/(ch(p[1],s)-black);
    }
    private static final int N=17;
    private final float[][] field=new float[6][N*N*N];
    private final CameraLuminance luminance;

    OpenInk(int[] samples){
        // Fit the inverse response in paper-relative RGB. Each pair has three
        // coverage fractions on the chart. Estimate missing pairs from solids.
        int n=samples.length;
        luminance=n>=CalibrationSheet.STANDARD?new CameraLuminance(samples):null;
        double[] lightError=new double[n],referenceNeutral=new double[n];
        double[][] ref=new double[n][3],err=new double[n][3];
        int[] p=Studio.PAPER;
        for(int i=0;i<n;i++) for(int k=0;k<3;k++){
            int s=16-8*k;
            double target=0;
            for(int ink=0;ink<6;ink++)target+=norm(p[ink],p,s)*CalibrationSheet.RECIPES[i][ink]/8.;
            ref[i][k]=target;
            // Full charts represent linear-light mixtures. Keep the legacy
            // six-solid model untouched; use physically comparable relative
            // reflectances rather than encoded RGB averages for full charts.
            double difference=luminance==null?target-norm(samples[i],samples,s):
                255*(CameraLuminance.referenceChannel(i,k)-CameraLuminance.relative(samples[i],samples,k));
            err[i][k]=Math.max(-40,Math.min(40,difference));
            if(k==0&&luminance!=null){
                lightError[i]=luminance.colourResidual(i,samples);
                double expected=CameraLuminance.referenceLuminance(i);
                referenceNeutral[i]=255*(luminance.inverse(expected)-expected);
            }
        }
        // Regularised inverse-distance interpolation avoids abrupt patch boundaries.
        for(int i=0;i<N*N*N;i++){
            double r=i/(N*N)*255./16,g=i/N%N*255./16,b=i%N*255./16;
            double wsum=0,dr=0,dg=0,db=0,dy=0,dn=0;
            for(int j=0;j<n;j++){
                double x=r-ref[j][0],y=g-ref[j][1],z=b-ref[j][2];
                double d=625+x*x+1.35*y*y+z*z,w=1/(d*d);
                wsum+=w;dr+=w*err[j][0];dg+=w*err[j][1];db+=w*err[j][2];dy+=w*lightError[j];dn+=w*referenceNeutral[j];
            }
            field[0][i]=(float)(dr/wsum);
            field[1][i]=(float)(dg/wsum);
            field[2][i]=(float)(db/wsum);
            field[3][i]=(float)(luminance==null?(.213*dr+.715*dg+.072*db)/wsum:
                (54*dr+183*dg+19*db)/(256*wsum));
            field[4][i]=(float)(dy/wsum);
            field[5][i]=(float)(dn/wsum);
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
        if(luminance!=null){
            double red=(1-x)*plane(field[0],i,y,z)+x*plane(field[0],i+N*N,y,z);
            double green=(1-x)*plane(field[1],i,y,z)+x*plane(field[1],i+N*N,y,z);
            double blue=(1-x)*plane(field[2],i,y,z)+x*plane(field[2],i+N*N,y,z);
            double extra=(1-x)*plane(field[4],i,y,z)+x*plane(field[4],i+N*N,y,z);
            // Neutral correction has a monotone inverse and exact endpoints.
            // Near grey, chromatic residuals fade to zero instead of casting
            // warm/cool tints into a greyscale ramp.
            double localNeutral=(1-x)*plane(field[5],i,y,z)+x*plane(field[5],i+N*N,y,z);
            double common=luminance.neutralShift(l);
            double blend=.55*chroma;
            // For saturated targets, measured patches also anchor their own
            // linear-light tone response: encoded target luma alone is an
            // imperfect proxy for the brightness of a coloured ink mixture.
            double light=CameraLuminance.clamp(l+(1-blend)*common+blend*localNeutral+
                chroma*(.55+.45*.85*mid)*extra,0,255);
            double strength=mid*.72*chroma;
            double cr=r-l+strength*(red-neutral),cg=g-l+strength*(green-neutral),
                cb=b-l+strength*(blue-neutral);
            // Move along the common lightness axis, gently compressing chroma
            // at channel limits instead of clipping each channel independently.
            double positive=Math.max(cr,Math.max(cg,cb)),negative=Math.min(cr,Math.min(cg,cb));
            double scale=1;
            if(positive>0)scale=Math.min(scale,(255-light)/positive);
            if(negative<0)scale=Math.min(scale,-light/negative);
            return Ultra.rgb((int)Math.round(light+scale*cr),(int)Math.round(light+scale*cg),
                (int)Math.round(light+scale*cb));
        }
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
