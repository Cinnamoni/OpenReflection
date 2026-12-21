// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Camera-relative forward model. Fit interactions in linear light; solids are exact.
 *  Coefficients never depend on the original/vendor LUT. */
final class PigmentModel {
    private final int[] samples;
    private final double[][] solids=new double[6][3],coeff;
    private final int terms;
    private static final java.util.ArrayDeque<PigmentModel> CACHE=new java.util.ArrayDeque<>();
    static PigmentModel of(int[] samples){return of(samples,null);}
    static synchronized PigmentModel of(int[] samples,CalibrationCache cache){
        if(!DerivedTableBank.validSamples(samples))return null;
        String key=cache==null?null:CalibrationCache.key("pigment",samples,Prism.base().contentIdentity());
        for(var it=CACHE.iterator();it.hasNext();){PigmentModel model=it.next();if(Arrays.equals(model.samples,samples)){
            it.remove();CACHE.addFirst(model);
            if(cache!=null&&cache.read(key)==null)cache.write(key,model.cacheBytes());
            return model;
        }}
        byte[] stored=cache==null?null:cache.read(key);
        PigmentModel model=new PigmentModel(samples,stored);
        if(cache!=null&&!model.restored)cache.write(key,model.cacheBytes());
        CACHE.addFirst(model);
        if(CACHE.size()>3)CACHE.removeLast();return model;
    }
    private boolean restored;
    PigmentModel(int[] samples){this(samples,null);}
    private PigmentModel(int[] samples,byte[] stored){
        if(!DerivedTableBank.validSamples(samples))throw new IllegalArgumentException("Invalid camera measurements");
        this.samples=samples.clone();
        terms=samples.length==6?0:samples.length==51?30:50;
        for(int i=0;i<6;i++)for(int k=0;k<3;k++)solids[i][k]=CalibrationSheet.LINEAR[Ultra.ch(samples[i],16-8*k)];
        coeff=new double[terms][3];
        if(stored!=null&&stored.length==terms*3*8){
            java.nio.ByteBuffer buffer=java.nio.ByteBuffer.wrap(stored);
            boolean valid=true;
            for(int j=0;j<terms;j++)for(int k=0;k<3;k++){
                double value=buffer.getDouble();coeff[j][k]=value;
                valid&=Double.isFinite(value)&&Math.abs(value)<10000;
            }
            if(valid){restored=true;return;}
        }
        if(terms==0)return;
        // Pair products, asymmetric pair interactions, and (Professional) triple products.
        // Ridge regularization prevents unconstrained large terms from sparse mixtures.
        double[][] normal=new double[terms][terms+3];
        double[] w=new double[6],f=new double[terms];
        for(int i=6;i<samples.length;i++){
            for(int j=0;j<6;j++)w[j]=CalibrationSheet.RECIPES[i][j]/8.;
            features(w,f);
            for(int j=0;j<terms;j++){
                for(int k=0;k<terms;k++)normal[j][k]+=f[j]*f[k];
                for(int k=0;k<3;k++){
                    double residual=CalibrationSheet.LINEAR[Ultra.ch(samples[i],16-8*k)]-linear(w,k);
                    normal[j][terms+k]+=f[j]*residual;
                }
            }
        }
        for(int j=0;j<terms;j++)normal[j][j]+=j<15?.002:j<30?.004:.0015;
        for(int j=0;j<terms;j++){
            int best=j;
            for(int k=j+1;k<terms;k++)if(Math.abs(normal[k][j])>Math.abs(normal[best][j]))best=k;
            double[] row=normal[j];normal[j]=normal[best];normal[best]=row;
            double scale=normal[j][j];
            for(int k=j;k<terms+3;k++)normal[j][k]/=scale;
            for(int i=0;i<terms;i++)if(i!=j){
                double m=normal[i][j];
                for(int k=j;k<terms+3;k++)normal[i][k]-=m*normal[j][k];
            }
        }
        for(int j=0;j<terms;j++)for(int k=0;k<3;k++)coeff[j][k]=normal[j][terms+k];
    }
    byte[] cacheBytes(){
        java.nio.ByteBuffer out=java.nio.ByteBuffer.allocate(terms*3*8);
        for(double[] row:coeff)for(double value:row)out.putDouble(value);
        return out.array();
    }
    boolean mixed(){return terms!=0;}
    private void features(double[] w,double[] f){
        if(terms==0)return;
        int p=0;
        for(int a=0;a<6;a++)for(int b=a+1;b<6;b++){
            f[p]=w[a]*w[b];f[p+15]=f[p]*(w[a]-w[b]);p++;
        }
        if(terms>30){p=30;for(int a=0;a<6;a++)for(int b=a+1;b<6;b++)for(int c=b+1;c<6;c++)f[p++]=w[a]*w[b]*w[c];}
    }
    private double linear(double[] w,int k){
        double v=0;for(int i=0;i<6;i++)v+=w[i]*solids[i][k];return v;
    }
    double[] weights(int[] counts){
        double total=0;for(int n:counts)total+=n;
        double[] w=new double[6];weightsInto(counts,total,w);return w;
    }
    private static void weightsInto(int[] counts,double total,double[] w){
        if(total<=0){Arrays.fill(w,0);w[1]=1;}else for(int i=0;i<6;i++)w[i]=counts[i]/total;
    }
    double[] predict(double[] w){
        double[] f=new double[terms],out=new double[3];predictInto(w,f,out);return out;
    }
    private void predictInto(double[] w,double[] f,double[] out){
        features(w,f);
        int active=0;for(double v:w)if(v>1e-9)active++;
        for(int k=0;k<3;k++){
            double base=linear(w,k),d=0;
            for(int j=0;j<terms;j++)d+=coeff[j][k]*f[j];
            // Avoid runaway extrapolation, especially on four- and five-ink recipes.
            double limit=active>3?.16:.24;
            out[k]=Math.max(0,Math.min(1,base+Math.max(-limit,Math.min(limit,d))));
        }
    }
    /** Worker-local scratch for repeated neighbourhood predictions. */
    final class Mixer {
        private final double[] w=new double[6],f=new double[terms],out=new double[3];
        void correction(int[] counts,int total,double scale,float[] result,int at){
            weightsInto(counts,total,w);predictInto(w,f,out);
            for(int k=0;k<3;k++){
                double base=0;
                // Preserve the previous floating-point operation order exactly.
                for(int j=0;j<6;j++)base+=counts[j]*solids[j][k]/total;
                result[at+k]=(float)((out[k]-base)*scale);
            }
        }
    }
    int colour(int[] counts){
        double[] v=predict(weights(counts));
        return Ultra.rgb(CalibrationSheet.encoded(v[0]),CalibrationSheet.encoded(v[1]),CalibrationSheet.encoded(v[2]));
    }
    int relative(int[] counts){return relative(predict(weights(counts)));}
    private int relative(double[] v){
        int c=0xff000000;
        for(int k=0;k<3;k++){
            double q=(v[k]-solids[0][k])/(solids[1][k]-solids[0][k]);
            c|=CalibrationSheet.encoded(q)<<(16-8*k);
        }
        return c;
    }
    int relativeColour(int c){
        return relative(new double[]{CalibrationSheet.LINEAR[Ultra.ch(c,16)],CalibrationSheet.LINEAR[Ultra.ch(c,8)],CalibrationSheet.LINEAR[Ultra.ch(c,0)]});
    }
    // Cache a compact inverse, sampled at 17^3 vertices. Each candidate is the
    // actual ink coverage of Standard's uniform-field reference diffuser.
    private volatile int[] inverse,coverageInverse;
    // Standard's virtual RGB describes diffuser coverage. Keep most of the
    // linear white fraction, with a modest contrast roll-off for dark tones.
    private static int paperTone(int v){
        return CalibrationSheet.encoded(Math.pow(v/255.,1.22));
    }
    private static final int N=17;
    private synchronized int[] inverse(boolean coverage){
        int[] inverse=coverage?coverageInverse:this.inverse;
        if(inverse!=null)return inverse;
        int n=N*N*N;
        int[] virtual=new int[n],counts=new int[6],out=new int[n];
        double[][] lab=new double[n][];
        for(int i=0;i<n;i++){
            virtual[i]=Ultra.rgb((i/N/N*255+8)/16,(i/N%N*255+8)/16,(i%N*255+8)/16);
            InkModel.separate(virtual[i],counts);
            lab[i]=Colour.lab(relative(counts));
        }
        PigmentModel reference=coverage?new PigmentModel(Studio.PAPER):null;
        MeasuredGamut gamut=new MeasuredGamut(lab);
        for(int i=0;i<n;i++){
            // Not cancellable: the complete immutable inverse is reused
            // across preview, rendering and exports, never publish a partial grid.
            int c=virtual[i];
            if(Cartoon.spread(Ultra.ch(c,16),Ultra.ch(c,8),Ultra.ch(c,0))==0){
                out[i]=neutral(coverage?paperTone(c&255):c&255);continue;
            }
            double[] goal=Colour.lab(c);
            if(coverage){
                // Anchor lightness to the reference panel under the same ink
                // coverage. Preserve the requested hue before gamut compression.
                InkModel.separate(c,counts);
                double light=Colour.lab(reference.relative(counts))[0];
                int y=paperTone(Quality.luma(c));
                double grey=Colour.lab(Ultra.rgb(y,y,y))[0];
                double colour=SpectraLooks.ramp(Cartoon.spread(Ultra.ch(c,16),Ultra.ch(c,8),Ultra.ch(c,0))/64.);
                double balanced=.8*light+.2*Math.cbrt(Quality.luma(c)/255.);
                goal[0]=grey+(balanced-grey)*colour;
            }
            double[] target=gamut.compress(goal);
            double best=Double.POSITIVE_INFINITY;int pick=0;
            for(int j=0;j<n;j++){
                double[] q=lab[j];
                double l=q[0]-target[0],a=q[1]-target[1],b=q[2]-target[2];
                // Tie-break in the virtual domain to avoid erratic jumps between
                // metameric mixtures; maintain source hue in measured OKLab.
                int v=virtual[j];
                double dr=(Ultra.ch(v,16)-Ultra.ch(c,16))/255.,dg=(Ultra.ch(v,8)-Ultra.ch(c,8))/255.,db=(Ultra.ch(v,0)-Ultra.ch(c,0))/255.;
                double error=(coverage?2.:1.)*l*l+1.25*(a*a+b*b)+.001*(dr*dr+dg*dg+db*db);
                if(error<best){best=error;pick=j;}
            }
            out[i]=virtual[pick];
        }
        if(coverage)coverageInverse=out;else this.inverse=out;
        return out;
    }
    private int neutral(int desired){
        if(desired==0||desired==255)return Ultra.rgb(desired,desired,desired);
        int best=0,error=256;
        int[] counts=new int[6];
        for(int v=0;v<=255;v++){
            counts[0]=255-v;counts[1]=v;
            int delta=Math.abs(Quality.luma(relative(counts))-desired);
            if(delta<error){error=delta;best=v;}
        }
        return Ultra.rgb(best,best,best);
    }
    int target(int c){return lookup(c,false);}
    int coverageTarget(int c){return lookup(c,true);}
    private int lookup(int c,boolean coverage){
        int r=Ultra.ch(c,16),g=Ultra.ch(c,8),b=Ultra.ch(c,0);
        for(int i=0;i<6;i++)if(c==Photo.palette[i])return c;
        int[] grid=coverage?coverageInverse:inverse;if(grid==null)grid=inverse(coverage);
        int x=Math.min(15,r*16/255),y=Math.min(15,g*16/255),z=Math.min(15,b*16/255);
        int rx=r*16-x*255,gy=g*16-y*255,bz=b*16-z*255;
        int red=0,green=0,blue=0; // use long below to retain exact rounding
        long R=0,G=0,B=0,den=255L*255*255;
        for(int a=0;a<=1;a++)for(int d=0;d<=1;d++)for(int e=0;e<=1;e++){
            long w=(long)(a==0?255-rx:rx)*(d==0?255-gy:gy)*(e==0?255-bz:bz);
            int v=grid[((x+a)*N+y+d)*N+z+e];
            R+=w*Ultra.ch(v,16);G+=w*Ultra.ch(v,8);B+=w*Ultra.ch(v,0);
        }
        red=(int)((R+den/2)/den);green=(int)((G+den/2)/den);blue=(int)((B+den/2)/den);
        // Neutral ink guard: use the 1D inverse on the diagonal, then feather
        // near-neutral targets into the full 3D inverse.
        int span=Cartoon.spread(r,g,b),l=Quality.luma(c);
        int guard=coverage?12:0;
        if(span<guard+24){
            int u=Math.min(15,l*16/255),f=l*16-u*255;
            int a=grid[(u*N+u)*N+u]&255,d=grid[((u+1)*N+u+1)*N+u+1]&255;
            int grey=(a*(255-f)+d*f+127)/255;
            double w=SpectraLooks.ramp((span-guard)/24.);
            red=(int)Math.round(grey+(red-grey)*w);green=(int)Math.round(grey+(green-grey)*w);blue=(int)Math.round(grey+(blue-grey)*w);
        }
        return Ultra.rgb(red,green,blue);
    }
}
