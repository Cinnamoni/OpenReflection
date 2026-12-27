// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.InputStream;
import java.util.Arrays;
import java.util.Random;

final class SkipperRefinedCoverageCheck {
    private static void require(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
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
        for (int y=0;y<256;y++) {
            RefinedCoverage.weights(Ultra.rgb(y,y,y),coverage,0);
            for (int k=2;k<6;k++) require(coverage[k]==0f,"Neutral chromatic coverage");
            require(Math.abs(coverage[0]+coverage[1]-1f)<1e-5f,"Neutral unit sum");
            if (y<=64) require(coverage[1]==0f,"Deep neutral white");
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
            if (Quality.luma(c)<=64) require(coverage[1]==0f,"Deep-shadow white coverage");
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
                if (Quality.luma(c)<=64) require(ink!=1,"Deep white dot");
                if ((c>>16&255)==(c>>8&255)&&(c>>8&255)==(c&255))
                    require(ink<=1,"Neutral source gained chromatic dot");
            }
        }
        int slot=SpectraLooks.slot(Skipper.REFINED);
        Panel[] tables=new DerivedTableBank(null,null).bank(slot,false).panels;
        Look look=new Look(); Look.frameDefault(look,true);
        look.auto=false; look.mode=SkipperHybrid.BALANCED; look.profile=Profile.ANIME;
        look.selectTable(slot); look.tableBrightness=0; look.strength=100;
        byte[] profile=look.renderColor(input.clone(),tables,Studio.PAPER);
        require(Arrays.equals(profile,RefinedCoverage.raster(input.clone())),"Refined preset route");
        System.out.println("Refined coverage: spectral LUT roundtrip, unit budgets, neutral/deep guard, deterministic packed output and preset route.");
    }
}
