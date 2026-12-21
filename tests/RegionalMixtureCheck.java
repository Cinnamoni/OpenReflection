// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Muted nighttime fills, multiscale error, and immutable fallback regions. */
final class RegionalMixtureCheck {
    private static final int W=120,H=160;
    private static double[] error(int[] src,byte[] raw){
        double[] score=new double[2];
        for(int size=4;size<=8;size*=2){
            int stride=size==4?1:4;
            for(int y=0;y+size<=H;y+=stride)for(int x=0;x+size<=W;x+=stride){
                double l=0,a=0,b=0;
                for(int dy=0;dy<size;dy++)for(int dx=0;dx<size;dx++){
                    int i=(y+dy)*W+x+dx,c=src[i],p=InkModel.rgb[Vision.ink(raw,i)];
                    int r=(c>>16&255)-(p>>16&255),g=(c>>8&255)-(p>>8&255),bl=(c&255)-(p&255);
                    l+=(54*r+183*g+19*bl)/256.;a+=r-g;b+=bl-g;
                }
                double area=size*size;
                score[0]+=l*l/(area*area);score[1]+=(a*a+b*b)/(area*area);
            }
        }
        return score;
    }

    private static void check(boolean anime){
        int[] src=new int[W*H];
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int v=90+y/4;
            int c=x<40?Ultra.rgb(v+15,v,v+35):x==40?0xff202020:
                x<80?Ultra.rgb(v-12,v,v+36):x==80?0xffffffff:0xff303040;
            src[y*W+x]=c;
        }
        int[] baseline=src.clone();
        byte[] old=Render.raster(baseline,1,100,70,true);
        byte[] updated=old.clone();
        new RegionalMixture(src,src,W,64,Prism.base(),true,70).apply(baseline,updated,100,false,anime);
        double[] prior=error(src,old),next=error(src,updated);
        assert next[0]<prior[0]&&next[1]<prior[1]:Arrays.toString(next)+" vs "+Arrays.toString(prior);
        assert !Arrays.equals(old,updated);
        for(int i=0;i<src.length;i++){
            int x=i%W;
            assert baseline[i]==Photo.palette[Vision.ink(updated,i)];
            if(x>=80||Math.abs(x-40)<=4)
                assert Vision.ink(updated,i)==Vision.ink(old,i):"contour/shadow changed at "+i;
        }
        int[] a=src.clone(),b=src.clone();
        byte[] packed=Regional.calibrated(a,100,70,false,anime,false);
        assert Arrays.equals(packed,Regional.calibrated(b,100,70,false,anime,false));
        assert Arrays.equals(a,b);
        for(int i=0;i<a.length;i++){
            assert a[i]==Photo.palette[Vision.ink(packed,i)];
            if(i%W==40)assert Vision.ink(packed,i)==0;
            if(i%W==80)assert Vision.ink(packed,i)==1;
        }
        System.out.printf("Nighttime mixture (%s): multiscale luma %.2f%%, chroma %.2f%% lower error%n",
            anime?"anime":"standard",100*(1-next[0]/prior[0]),100*(1-next[1]/prior[1]));
    }

    public static void main(String[] args){
        check(false);check(true);
        int[] neutral=new int[W*H];Arrays.fill(neutral,0xff808080);
        int[] p=neutral.clone();byte[] raw=Render.raster(p,1,100,70,true),copy=raw.clone();
        new RegionalMixture(neutral,neutral,W,64,Prism.base(),true,70).apply(p,raw,100,false,false);
        assert Arrays.equals(copy,raw);
        // An isoluminant colour edge is not a smooth interior.
        int[] boundary=new int[W*H];
        for(int i=0;i<boundary.length;i++)boundary[i]=i%W<60?0xff8070a0:0xff707b80;
        assert !RegionalMixture.smooth(boundary,W,H,59,50);
        assert RegionalMixture.smooth(boundary,W,H,30,50);
    }
}
