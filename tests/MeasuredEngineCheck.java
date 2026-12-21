// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.*;

final class MeasuredEngineCheck {
    static int simulated(int[] recipe){
        int sum=Arrays.stream(recipe).sum(),c=0xff000000;
        double[] w=new double[6];for(int j=0;j<6;j++)w[j]=recipe[j]/(double)sum;
        for(int k=0;k<3;k++){
            double v=0;
            for(int j=0;j<6;j++)v+=w[j]*CalibrationSheet.LINEAR[Ultra.ch(Studio.PAPER[j],16-8*k)];
            // Independent deterministic synthetic interactions, including asymmetry and triples.
            v+=w[0]*w[1]*.20 + w[3]*w[4]*(k==1?-.17:.24)
                + w[2]*w[5]*(k==0?-.13:.09) + w[1]*w[3]*(w[1]-w[3])*.14
                + w[1]*w[3]*w[4]*(k==2?.40:-.25);
            c|=CalibrationSheet.encoded(v)<<(16-8*k);
        }
        return c;
    }
    static int[] samples(int n){
        int[] a=new int[n];
        for(int i=0;i<n;i++)a[i]=simulated(CalibrationSheet.RECIPES[i]);
        return a;
    }
    static void model(){
        PigmentModel standard=new PigmentModel(samples(6)),fitted=PigmentModel.of(samples(96));
        assert fitted==PigmentModel.of(samples(96));
        for(int i=0;i<6;i++){
            int[] w=new int[6];w[i]=8;assert fitted.colour(w)==Studio.PAPER[i];
        }
        double fixed=0,measured=0;
        int[] validation=new int[51];
        for(int i=0;i<51;i++){
            int[] w=ValidationChart.RECIPES[i];validation[i]=simulated(w);
            if(i<6)continue;
            double[] target=ValidationChart.lab(standard.relativeColour(validation[i]));
            fixed+=ValidationChart.deltaE(target,ValidationChart.lab(standard.relative(w)));
            measured+=ValidationChart.deltaE(target,ValidationChart.lab(fitted.relative(w)));
            for(int[] recipe:CalibrationSheet.RECIPES){
                boolean same=true;for(int j=0;j<6;j++)same&=2*recipe[j]==w[j];
                assert !same:"Validation recipe was trained";
            }
        }
        assert measured<fixed*.8:"Forward model did not improve unseen mixtures "+measured+" / "+fixed;
        Map<String,Object> report=ValidationChart.report(validation,fitted);
        assert Math.abs((double)report.get("mean")-measured/45)<1e-8;
        assert ((double[])report.get("errors")).length==45;
        assert Math.abs(ValidationChart.deltaE(new double[]{50,2.6772,-79.7751},new double[]{50,0,-82.7485})-2.0425)<.0001;
        // Check the fitted inverse on attainable synthetic colours, using the same
        // reference ink fractions as the LUT optimizer.
        double before=0,after=0;int[] w=new int[6];
        for(int r=32;r<240;r+=48)for(int g=32;g<240;g+=48)for(int b=32;b<240;b+=48){
            int c=Ultra.rgb(r,g,b);InkModel.separate(c,w);int goal=fitted.relative(w);
            double[] ideal=Colour.lab(goal);
            InkModel.separate(goal,w);before+=Math.sqrt(Perceptual.distance(ideal,Colour.lab(fitted.relative(w))));
            InkModel.separate(fitted.target(goal),w);after+=Math.sqrt(Perceptual.distance(ideal,Colour.lab(fitted.relative(w))));
        }
        assert after<before:"Inverse failed to improve attainable colours "+after+" / "+before;
        for(int i=0,prev=0;i<256;i++){
            int grey=fitted.target(Ultra.rgb(i,i,i));
            assert Cartoon.spread(Ultra.ch(grey,16),Ultra.ch(grey,8),Ultra.ch(grey,0))==0;
            assert (grey&255)>=prev;prev=grey&255;
        }
        System.out.printf(Locale.ROOT,"Synthetic holdout mean ΔE00 %.2f → %.2f; attainable inverse OKLab error %.4f → %.4f%n",fixed/45,measured/45,before/125,after/125);
    }
    static double lightness(PigmentModel model,Panel table,int c){
        int[] patch=new int[256],inks=new int[6];
        Arrays.fill(patch,table.mapped(c));
        byte[] raw=table.uniformPatch(patch);
        for(int i=0;i<256;i++)inks[Vision.ink(raw,i)]++;
        return Colour.lab(model.relative(inks))[0];
    }
    static void cameraTone(){
        for(int n:new int[]{51,96}){
            int[] readings=samples(n);
            PigmentModel model=PigmentModel.of(readings);
            Panel table=Prism.base().cameraTable(readings);
            assert model.relativeColour(readings[0])==0xff000000;
            assert model.relativeColour(readings[1])==0xffffffff;
            int previous=0;
            for(int i=0;i<=255;i++){
                int mapped=table.mapped(Ultra.rgb(i,i,i));
                assert SpectraRange.neutral(mapped):i;
                assert Quality.luma(mapped)>=previous:i;
                previous=Quality.luma(mapped);
            }
            assert previous==255;
            // Simulated paper-relative OKLab L after diffusion. Catch a second
            // transfer curve on coverage as well as a blanket brightness lift.
            int[] colours={0xff000000,0xff303236,0xff808080,0xffb77a61,
                0xffefbfaa,0xffeed0eb,0xffcdaafa,0xffacdedf,0xffffffff};
            double[] expected={0,.40,.70,.72,.89,.94,.84,.89,1};
            for(int i=0;i<colours.length;i++){
                double actual=lightness(model,table,colours[i]);
                assert Math.abs(actual-expected[i])<.06:n+" patch "+i+" L="+actual;
            }
        }
    }
    static void gamut(){
        double[][] cloud=new double[180][];
        for(int i=0;i<cloud.length;i++){double h=i*2*Math.PI/180;cloud[i]=new double[]{.5,.14*Math.cos(h),.14*Math.sin(h)};}
        MeasuredGamut g=new MeasuredGamut(cloud);
        double prior=0;
        for(int i=0;i<200;i++){
            double c=i/400.,a=c*.6,b=c*.8;double[] p=g.compress(new double[]{.5,a,b});
            double chroma=Math.hypot(p[1],p[2]);
            assert p[0]==.5&&Math.abs(p[1]*.8-p[2]*.6)<1e-10;
            assert chroma>=prior-1e-12&&chroma<=c+1e-12;prior=chroma;
        }
        assert prior<=.141;
    }
    static void chart(){
        byte[] raw=CalibrationSheet.chart(2);
        assert raw.length==Studio.SIZE;
        int[] pixels=Studio.preview(raw,Studio.PAPER);
        Finder.Result f=Finder.find(pixels,1200,1600);
        assert f!=null&&f.page==2&&f.colors.length==51:f==null?"Validation chart not found":f.message;
        int[] flipped=new int[pixels.length];
        for(int i=0;i<pixels.length;i++)flipped[i]=pixels[pixels.length-i-1];
        Finder.Result rotated=Finder.find(flipped,1200,1600);
        assert rotated!=null&&rotated.page==2&&rotated.colors.length==51;
        for(int i=6;i<51;i++)assert Cartoon.distance(f.colors[i],new PigmentModel(Studio.PAPER).colour(ValidationChart.RECIPES[i]))<25;
    }
    static void previewAndAuto(){
        int w=300,h=400;int[] samples=samples(96);
        byte[] raw=new byte[w*h/2];
        Arrays.fill(raw,(byte)((Photo.codes[3]<<4)|Photo.codes[4]));
        byte[] saved=raw.clone();
        int[] view=PanelPreview.render(raw,samples,w,0,3,false);
        int expected=PigmentModel.of(samples).colour(new int[]{0,0,0,1,1,0});
        assert Cartoon.distance(view[(h/2)*w+w/2],expected)<10;
        assert Arrays.equals(PanelPreview.render(raw,samples,w,0,0,false),Studio.unpack(raw,samples));
        assert Arrays.equals(saved,raw);
        assert !Arrays.equals(view,PanelPreview.render(raw,samples,w,1,3,false));
        double score=ProofScore.autoMetricsV2(view,raw,samples,w,0,0,w,h,0,3,false,PanelFidelity.Scene.GENERAL)[0];
        double wrong=ProofScore.autoMetricsV2(view,raw,samples,w,0,0,w,h,3,3,false,PanelFidelity.Scene.GENERAL)[0];
        assert score>wrong&&score<=100&&wrong>=0;
        double[] defaultView=ProofScore.autoMetricsV2(view,raw,samples,w,0,0,w,h,0,0,false,PanelFidelity.Scene.GENERAL);
        double[] mixedView=ProofScore.autoMetricsV2(view,raw,samples,w,0,0,w,h,0,2,false,PanelFidelity.Scene.GENERAL);
        assert defaultView.length==9;
        for(int i=3;i<9;i++)assert Double.isFinite(defaultView[i])&&defaultView[i]>=0&&defaultView[i]<=1;
        assert Arrays.equals(defaultView,mixedView):"Auto must assess mixtures even in pixel inspection mode";
        assert Arrays.equals(saved,raw);
    }
    static void memo(){
        int[] src=new int[120*160];Random r=new Random(281);
        for(int i=0;i<src.length;i++)src[i]=0xff000000|r.nextInt(1<<24);
        Panel[] panels=new Panel[]{Prism.base(),Prism.base().cameraTable(samples(51))};
        MappedMemo cache=new MappedMemo();
        Look v=new Look();Look.frameDefault(v,true);v.auto=false;v.mode=Look.REGIONAL;v.selectTable(1);
        for(int mode:new int[]{Look.REGIONAL,Look.ORDERED,Look.GRADIENTS,Serpentine.FIRST,Look.REGIONAL}){
            v.mode=mode;
            for(int strength:new int[]{100,60,0,85}){
                v.strength=strength;
                byte[] a=v.renderColor(src.clone(),panels,Studio.PAPER,cache,"source");
                assert Arrays.equals(a,v.renderColor(src.clone(),panels,Studio.PAPER));
            }
            assert cache.hit:"Dither-only edit did not reuse mapped target";
        }
        v.tableBrightness=5;
        assert Arrays.equals(v.renderColor(src.clone(),panels,Studio.PAPER,cache,"source"),v.renderColor(src.clone(),panels,Studio.PAPER));
        assert !cache.hit;
        v.selectTable(0);v.renderColor(src.clone(),panels,Studio.PAPER,cache,"source");assert !cache.hit;
        v.adaptiveSharp=40;v.renderColor(src.clone(),panels,Studio.PAPER,cache,"source");assert !cache.hit;
        v.renderColor(src.clone(),panels,Studio.PAPER,cache,"other crop");assert !cache.hit;
        cache.clear();assert !cache.hit;
    }
    public static void main(String[] args){
        model();cameraTone();gamut();chart();previewAndAuto();memo();
        System.out.println("Measured model, independent validation, hue compression, measured proof, Auto V2 and mapped-cache integrity passed");
    }
}
