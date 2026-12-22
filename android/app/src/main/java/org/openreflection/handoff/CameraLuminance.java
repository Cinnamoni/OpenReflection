// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Paper-relative light response from measured black/white ink mixtures.
 *  This estimates relative reflectance, not absolute cd/m² from an uncalibrated camera. */
final class CameraLuminance {
    private static final double[] WEIGHTS={.2126,.7152,.0722};
    private static final int N=5;
    private final double[] measured=new double[N],slope=new double[N];
    private final double[] inverseShift=new double[256];

    static double clamp(double value,double low,double high){return Math.max(low,Math.min(high,value));}

    static double relative(int color,int[] anchors,int channel){
        int shift=16-8*channel;
        double lo=CalibrationSheet.LINEAR[Ultra.ch(anchors[0],shift)];
        double hi=CalibrationSheet.LINEAR[Ultra.ch(anchors[1],shift)];
        return clamp((CalibrationSheet.LINEAR[Ultra.ch(color,shift)]-lo)/Math.max(.0001,hi-lo),0,1);
    }

    static double referenceChannel(int recipe,int channel){
        double value=0;
        for(int ink=0;ink<6;ink++)
            value+=relative(Studio.PAPER[ink],Studio.PAPER,channel)*CalibrationSheet.RECIPES[recipe][ink]/8.;
        return value;
    }

    static double luminance(int color,int[] anchors){
        double y=0;
        for(int k=0;k<3;k++)y+=WEIGHTS[k]*relative(color,anchors,k);
        return y;
    }

    static double referenceLuminance(int recipe){
        double y=0;
        for(int k=0;k<3;k++)y+=WEIGHTS[k]*referenceChannel(recipe,k);
        return y;
    }

    CameraLuminance(int[] samples){
        measured[0]=0;measured[4]=1;
        // Recipes 6,7,8 are the 25%, 50%, 75% white coverages. Six-solid
        // fallback has no measured neutrality curve and is not inferred.
        if(samples.length<CalibrationSheet.STANDARD){
            for(int i=1;i<4;i++)measured[i]=i/4.;
        }else{
            double[] raw={0,luminance(samples[6],samples),luminance(samples[7],samples),
                luminance(samples[8],samples),1};
            double trust=1;
            for(int i=1;i<5;i++){
                // A flat or reversed tone step suggests noisy/glared readings.
                // Pull such a curve towards identity before monotonic fitting.
                if(raw[i]-raw[i-1]<.035)
                    trust=Math.min(trust,clamp(.55+2*(raw[i]-raw[i-1]),.20,.75));
            }
            for(int i=1;i<4;i++){
                double expected=i/4.;
                measured[i]=expected+trust*clamp(raw[i]-expected,-.22,.22);
            }
            // Enforce strictly increasing observations; the inverse must never
            // turn a brighter source tone into a darker white coverage.
            for(int i=1;i<4;i++)measured[i]=Math.max(measured[i],measured[i-1]+.045);
            for(int i=3;i>=1;i--)measured[i]=Math.min(measured[i],measured[i+1]-.045);
        }
        // Monotone cubic Hermite interpolation (harmonic interior slopes).
        double[] secant=new double[4];
        for(int i=0;i<4;i++)secant[i]=4*(measured[i+1]-measured[i]);
        slope[0]=clamp((3*secant[0]-secant[1])/2,0,3*secant[0]);
        slope[4]=clamp((3*secant[3]-secant[2])/2,0,3*secant[3]);
        for(int i=1;i<4;i++)slope[i]=2*secant[i-1]*secant[i]/(secant[i-1]+secant[i]);
        for(int i=0;i<256;i++)inverseShift[i]=255*inverse(i/255.)-i;
    }

    double forward(double coverage){
        coverage=clamp(coverage,0,1);
        int i=Math.min(3,(int)(coverage*4));
        double t=coverage*4-i,t2=t*t,t3=t2*t;
        return clamp((2*t3-3*t2+1)*measured[i]+(t3-2*t2+t)*slope[i]/4+
            (-2*t3+3*t2)*measured[i+1]+(t3-t2)*slope[i+1]/4,measured[i],measured[i+1]);
    }

    double inverse(double value){
        if(value<=0)return 0;if(value>=1)return 1;
        double lo=0,hi=1;
        for(int step=0;step<28;step++){
            double mid=(lo+hi)/2;
            if(forward(mid)<value)lo=mid;else hi=mid;
        }
        return (lo+hi)/2;
    }

    double neutralShift(double code){
        code=clamp(code,0,255);
        int lo=Math.min(254,(int)code);double t=code-lo;
        return inverseShift[lo]+t*(inverseShift[lo+1]-inverseShift[lo]);
    }

    // Additional coloured-ink luminance residual after the neutral response.
    // Expressed in equivalent white coverage (the raster's working domain).
    double colourResidual(int recipe,int[] samples){
        double target=referenceLuminance(recipe),observed=luminance(samples[recipe],samples);
        double residual=forward(target)-observed;
        return clamp(255*(inverse(clamp(target+residual,0,1))-inverse(target)),-40,40);
    }
}
