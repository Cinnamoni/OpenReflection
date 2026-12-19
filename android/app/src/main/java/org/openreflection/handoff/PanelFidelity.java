// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Source-guided comparisons on the simulated panel, restricted to the visible crop. */
final class PanelFidelity {
    private final int columns;
    private final int[] source,print;
    private final double[] loss=new double[10];
    private final int[] area=new int[10];
    private int pixels,ramps;
    private double ripple,edgeLoss,edgeWeight;

    PanelFidelity(int columns,int rows){
        this.columns=columns;
        source=new int[columns*rows];
        print=new int[source.length];
    }

    void cell(int x,int y,int original,int simulated,int count,double error){
        // Use the source hue even if the print turned completely grey.
        // HueMixer separates skin tones from orange and red. Slot 9 is neutral.
        int band=HueMixer.band(original);
        if(band<0)band=9;
        loss[band]+=count*error;
        area[band]+=count;
        pixels+=count;
        int i=y*columns+x;
        source[i]=original;
        print[i]=simulated;
        if(x>=2)gradient(i,1);
        if(y>=2)gradient(i,columns);
    }

    private void gradient(int i,int step){
        // Look for a steady source ramp in any channel. Compare its first
        // and second differences so plateaus and sudden steps both count.
        int span=0,curvature=0,change=0,bend=0;
        for(int shift=0;shift<=16;shift+=8){
            int a=source[i-2*step]>>shift&255,b=source[i-step]>>shift&255,c=source[i]>>shift&255;
            int p=print[i-2*step]>>shift&255,q=print[i-step]>>shift&255,r=print[i]>>shift&255;
            span=Math.max(span,Math.abs(c-a));
            curvature=Math.max(curvature,Math.abs(c-2*b+a));
            change=Math.max(change,Math.abs((r-p)-(c-a)));
            bend=Math.max(bend,Math.abs((r-2*q+p)-(c-2*b+a)));
        }
        if(span<2||span>36||curvature>5)return;
        ripple+=Math.min(1,(change+.65*bend)/(16+span));
        ramps++;
    }

    // Signed contrast across actual source edges. Check at pixel resolution
    // so a hairline inside a 4x4 colour cell cannot disappear unnoticed.
    void edgeAt(int luma,int[] original,int[] simulated,int i,int neighbor){
        int contrast=luma-Quality.luma(original[neighbor]);
        if(Math.abs(contrast)>=24)
            edge(contrast,Quality.luma(simulated[i])-Quality.luma(simulated[neighbor]));
    }
    void edge(int contrast,int printed){
        int magnitude=Math.abs(contrast);
        double weight=Math.min(1,(magnitude-20)/48.);
        edgeWeight+=weight;
        edgeLoss+=weight*Math.min(1,Math.abs(contrast-printed)/(double)(magnitude+16));
    }

    double regional(){
        double sum=0,weights=0;
        for(int k=0;k<area.length;k++)if(area[k]>0){
            // Equal weight above 2% coverage. Fade out isolated specks.
            double weight=Math.min(1,area[k]/Math.max(64.,pixels*.02));
            sum+=weight*Math.exp(-4*loss[k]/area[k]);
            weights+=weight;
        }
        return weights==0?1:sum/weights;
    }

    double gradientScore(double fallback){
        return fallback+(1-ripple/Math.max(1,ramps)-fallback)*Math.min(1,ramps/Math.max(8.,pixels*.001));
    }
    double detailScore(double fallback){
        return fallback+(1-edgeLoss/Math.max(1e-9,edgeWeight)-fallback)*Math.min(1,edgeWeight/Math.max(8.,pixels*.002));
    }
    double points(double overall){
        return 12*overall+12*regional()+8*gradientScore(overall)+8*detailScore(overall);
    }
}
