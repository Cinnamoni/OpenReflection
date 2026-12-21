// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Source-guided comparisons on the simulated panel, restricted to the visible crop. */
final class PanelFidelity {
    private final int columns;
    private final int[] source,print;
    private final double[] loss=new double[10];
    private final int[] area=new int[10];
    private int pixels,ramps;
    private double excessColour,halo,grain,flatArea;
    private double saturationLoss,contrastLoss,contrastWeight;
    private double shadowLoss,shadowWeight,highlightLoss,highlightWeight;
    private double ripple,edgeLoss,edgeWeight;
    private double neutralLoss,neutralWeight;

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
        // Use contrasts between mixed colours 4 and 12 pixels apart. The
        // longer baseline catches washed-out regions behind fine texture.
        if(x>0)contrast(i,i-1);
        if(y>0)contrast(i,i-columns);
        if(x>=3)contrast(i,i-3);
        if(y>=3)contrast(i,i-3*columns);
        if(x>=2)gradient(i,1);
        if(y>=2)gradient(i,columns);
    }

    void saturation(double[] original,double[] simulated,int count){
        // OKLab chroma after mixing dots. Penalise overshoot as well as
        // missing saturation, without dividing by near-zero neutral chroma.
        double a=Math.sqrt(original[1]*original[1]+original[2]*original[2]);
        double b=Math.sqrt(simulated[1]*simulated[1]+simulated[2]*simulated[2]);
        excessColour+=count*Math.max(0,Math.min(1,(b-a-.015)/.09));
        saturationLoss+=count*Math.min(1,Math.abs(a-b)/(.055+a));
        if(a<.025){
            double w=count*(1-a/.025);
            neutralWeight+=w;neutralLoss+=w*Math.min(1,b/.10);
        }
    }

    private void contrast(int i,int j){
        int a=Quality.luma(source[i]),b=Quality.luma(source[j]);
        int delta=a-b,magnitude=Math.abs(delta);
        if(magnitude<4)return;
        int printed=Quality.luma(print[i])-Quality.luma(print[j]);
        double weight=Math.min(1,magnitude/24.);
        // Penalise contrast overshoot across source edges, not every dot.
        halo+=weight*Math.max(0,Math.min(1,(Math.abs(printed)-1.25*magnitude-6)/40.));
        contrastWeight+=weight;
        contrastLoss+=weight*Math.min(1,Math.abs(delta-printed)/(magnitude+8.));
        // Require distinctions already in the source. Loss of separation
        // or a reversed slope is clipping. Extra gain earns no bonus.
        double lost=1-Math.max(0,Math.min(1,printed/(double)delta));
        double dark=weight*SpectraLooks.ramp((112-Math.max(a,b))/48.);
        double bright=weight*SpectraLooks.ramp((Math.min(a,b)-144)/48.);
        shadowWeight+=dark;shadowLoss+=dark*lost;
        highlightWeight+=bright;highlightLoss+=bright*lost;
    }

    double saturationScore(){return 1-saturationLoss/Math.max(1,pixels);}
    private double supported(double loss,double weight,double fallback){
        double confidence=Math.min(1,weight/Math.max(8.,pixels*.001));
        return fallback+confidence*(1-loss/Math.max(1e-9,weight)-fallback);
    }
    double contrastScore(double fallback){return supported(contrastLoss,contrastWeight,fallback);}
    double shadowScore(double fallback){return supported(shadowLoss,shadowWeight,fallback);}
    double highlightScore(double fallback){return supported(highlightLoss,highlightWeight,fallback);}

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
    // The same source analysis is shared by both passes and every candidate.
    enum Scene {
        GENERAL(12,12,10,8,8,8),
        NIGHT(8,12,10,8,12,8),
        SEASCAPE(8,12,12,8,8,10),
        ILLUSTRATION(8,14,10,10,8,8);

        final int overall,regional,saturation,detail,shadow,highlight;
        Scene(int overall,int regional,int saturation,int detail,int shadow,int highlight){
            this.overall=overall;this.regional=regional;this.saturation=saturation;
            this.detail=detail;this.shadow=shadow;this.highlight=highlight;
        }
        static Scene from(String name){
            if("night".equals(name))return NIGHT;
            if("seascape".equals(name))return SEASCAPE;
            if("illustration".equals(name))return ILLUSTRATION;
            return GENERAL;
        }
    }
    void flatNoise(int count,double variance){
        flatArea+=count;
        grain+=count*Math.max(0,Math.min(1,(Math.sqrt(Math.max(0,variance))-12)/70));
    }
    double penalty(){
        return 5*excessColour/Math.max(1,pixels)+4*halo/Math.max(8,contrastWeight)
            +4*grain/Math.max(1,Math.max(flatArea,pixels*.1));
    }
    // V2 score: independent normalized criteria, with a shared scene
    // prior and source evidence. Renormalization is independent of candidate.
    double[] autoCriteria(double overall,double structural,double smooth,Scene scene){
        double colour=.60*overall+.27*regional()+.13*saturationScore();
        double detail=.72*detailScore(structural)+.28*structural;
        double contrast=.62*contrastScore(overall)+.19*shadowScore(overall)+.19*highlightScore(overall);
        if(scene==Scene.NIGHT)contrast=.45*contrastScore(overall)+.40*shadowScore(overall)+.15*highlightScore(overall);
        double noise=.65*Math.max(0,Math.min(1,smooth))+.35*(1-grain/Math.max(1,Math.max(flatArea,pixels*.1)));
        double neutral=supported(neutralLoss,neutralWeight,overall);
        double[] metrics={colour,gradientScore(smooth),detail,contrast,noise,neutral};
        for(int i=0;i<metrics.length;i++)metrics[i]=Math.max(0,Math.min(1,metrics[i]));
        return metrics;
    }
    double autoScore(double overall,double structural,double smooth,Scene scene){
        return scoreCriteria(autoCriteria(overall,structural,smooth,scene),scene);
    }
    double scoreCriteria(double[] metrics,Scene scene){
        int[] weights=switch(scene){
            case NIGHT -> new int[]{26,17,22,22,8,5};
            case SEASCAPE -> new int[]{28,26,14,15,12,5};
            case ILLUSTRATION -> new int[]{28,19,27,12,9,5};
            default -> new int[]{30,20,20,15,10,5};
        };
        double sum=0;
        for(int i=0;i<weights.length;i++)sum+=weights[i]*Math.max(0,Math.min(1,metrics[i]));
        return Math.max(0,Math.min(100,sum-penalty()));
    }
    double points(double overall,Scene scene){
        return scene.overall*overall+scene.regional*regional()+scene.saturation*saturationScore()
            +10*contrastScore(overall)+8*gradientScore(overall)+scene.detail*detailScore(overall)
            +scene.shadow*shadowScore(overall)+scene.highlight*highlightScore(overall);
    }
}
