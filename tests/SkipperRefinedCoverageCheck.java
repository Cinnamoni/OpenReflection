// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.InputStream;
import java.util.Arrays;
import java.util.Random;

final class SkipperRefinedCoverageCheck {
    private static void require(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }
    private static int spread(int c) {
        int r=c>>16&255,g=c>>8&255,b=c&255;
        return Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b));
    }
    private static double linearLuma(int c) {
        return .2126*Colour.linear(c>>16&255)+.7152*Colour.linear(c>>8&255)+.0722*Colour.linear(c&255);
    }
    public static void main(String[] args) throws Exception {
        Panel refined=Skipper.refined(), ideal=Skipper.ideal();
        require(refined.spectraCoordinates(), "Refined uses independent spectral basis");
        require(refined!=ideal, "Refined remains a distinct LUT");
        try (InputStream in=Skipper.class.getResourceAsStream("refined.bin")) {
            require(Arrays.equals(in.readAllBytes(),refined.exportCameraLut()), "Refined EI41 roundtrip");
        }
        for (int k=0;k<6;k++) for (int c=0;c<3;c++)
            require(refined.component(k,c)==ideal.component(k,c),"Spectral pigment changed");
        for (int i=0;i<CameraLut.CELLS;i++)
            require(refined.choose(i)==ideal.choose(i),"Independent selector grid changed");
        float[] coverage=new float[6];
        float previousWhite=-1f;
        for (int y=0;y<256;y++) {
            RefinedCoverage.weights(Ultra.rgb(y,y,y),coverage,0);
            for (int k=2;k<6;k++) require(coverage[k]==0f,"Neutral chromatic coverage");
            require(Math.abs(coverage[0]+coverage[1]-1f)<1e-5f,"Neutral unit sum");
            require(coverage[1]>=previousWhite-1e-6f,"Neutral white curve must be monotone");
            previousWhite=coverage[1];
            if (y<=24) require(coverage[1]==0f,"Black floor must remain black");
            if (y<=64) require(coverage[1]<=8f/255f+1e-6f,"Deep neutral white budget exceeded");
        }
        Random random=new Random(562731);
        for (int i=0;i<100000;i++) {
            int c=0xff000000|random.nextInt(1<<24);
            RefinedCoverage.weights(c,coverage,0);
            float sum=0;
            for (float f:coverage) {
                require(Float.isFinite(f)&&f>=0f&&f<=1.00001f,"Invalid interpolated budget");
                sum+=f;
            }
            require(Math.abs(sum-1f)<1e-5f,"Interpolated budget is not normalized");
            int luma=Quality.luma(c);
            if (luma<=64) {
                if (spread(c)>=12||luma<=24) require(coverage[1]==0f,"Protected deep shadow white coverage");
                else require(coverage[1]<=8f/255f+1e-6f,"Near-neutral white budget exceeded");
            }
        }
        int[] input=new int[120*160];
        for (int y=0;y<160;y++) for (int x=0;x<120;x++) {
            input[y*120+x]=x<20?Ultra.rgb(y,y,y):
                Ultra.rgb(Math.min(255,x+y),Math.min(255,y+x/3),Math.min(255,240-y/2));
        }
        for (boolean compact:new boolean[]{true,false}) {
            int[] p=input.clone();
            byte[] a=RefinedCoverage.raster(p,compact),b=RefinedCoverage.raster(input.clone(),compact);
            require(Arrays.equals(a,b),"Refined transport must be deterministic");
            require(a.length==input.length/2,"Packed dimensions");
            for (int i=0;i<p.length;i++) {
                int ink=Vision.ink(a,i),c=input[i];
                require(p[i]==Photo.palette[ink],"Preview/panel mismatch");
                int luma=Quality.luma(c);
                if (luma<=64&&(spread(c)>=12||luma<=24)) require(ink!=1,"Protected deep white dot");
                if ((c>>16&255)==(c>>8&255)&&(c>>8&255)==(c&255))
                    require(ink<=1,"Neutral source gained chromatic dot");
            }
        }
        // Controlled neutral patches must separate below the old cutoff,
        // with strictly black/white ink and a small actual white-dot budget.
        for (boolean compact:new boolean[]{true,false}) {
            int previousCount=-1;
            for (int y:new int[]{24,32,48,64}) {
                int color=Ultra.rgb(y,y,y);
                int[] patch=new int[120*160];
                Arrays.fill(patch,color);
                RefinedCoverage.weights(color,coverage,0);
                float expected=coverage[1];
                byte[] raw=RefinedCoverage.raster(patch,compact);
                int white=0;
                for (int i=0;i<patch.length;i++) {
                    int ink=Vision.ink(raw,i);
                    require(ink<=1,"Deep neutral patch gained chromatic dots");
                    if (ink==1) white++;
                }
                require(white>previousCount,"Deep neutral patches must separate");
                require(Math.abs(white/(float)patch.length-expected)<=.006f,
                    "Deep neutral patch white budget inaccurate");
                if (y==24) require(white==0,"Black floor gained a white dot");
                previousCount=white;
            }
        }
        RefinedCoverage.weights(Ultra.rgb(57,56,55),coverage,0);
        require(coverage[1]>0f&&coverage[1]<=8f/255f,"Near-neutral toe missing");
        RefinedCoverage.weights(Ultra.rgb(64,56,48),coverage,0);
        require(coverage[1]==0f,"Chromatic shadow must remain white-free");
        // Exact saturated green remains predominately green while its
        // modeled brightness improves using the two brighter pigments.
        RefinedCoverage.weights(Ultra.rgb(0,255,0),coverage,0);
        require(coverage[5]>=.80f&&coverage[5]<.90f,"Green pigment predominance");
        require(coverage[1]>0&&coverage[2]>0,"Green brightness mixture missing");
        require(coverage[0]==0&&coverage[3]==0&&coverage[4]==0,"Unwanted green pigments");
        double mixedLuma=0;
        for (int k=0;k<6;k++) mixedLuma+=coverage[k]*linearLuma(Studio.PAPER[k]);
        require(mixedLuma>=1.3*linearLuma(Studio.PAPER[5]),"Green lightness did not improve");
        int slot=SpectraLooks.slot(Skipper.REFINED);
        Panel[] tables=new DerivedTableBank(null,null).bank(slot,false).panels;
        Look look=new Look(); Look.frameDefault(look,true);
        look.auto=false; look.mode=SkipperHybrid.BALANCED; look.profile=Profile.ANIME;
        look.selectTable(slot); look.tableBrightness=0; look.strength=100;
        byte[] profile=look.renderColor(input.clone(),tables,Studio.PAPER);
        require(Arrays.equals(profile,RefinedCoverage.raster(input.clone())),"Refined preset route");
        System.out.println("Refined coverage: spectral LUT roundtrip, unit budgets, neutral toe and deep guard, deterministic packed output and preset route.");
    }
}
