// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

class InkCoverageCheck {
    static int mask(byte[] raw){
        int mask=0;
        for(int i=0;i<raw.length*2;i++)mask|=1<<Vision.ink(raw,i);
        return mask;
    }
    static double meanError(int[] test,int[] reference){
        double error=0;
        for(int shift=0;shift<24;shift+=8){
            long delta=0;
            for(int i=0;i<test.length;i++){
                int a=Studio.PAPER[ink(test[i])],b=Studio.PAPER[ink(reference[i])];
                delta+=((a>>shift)&255)-((b>>shift)&255);
            }
            error+=Math.abs(delta);
        }
        return error/(3.*test.length);
    }
    static int ink(int c){
        for(int j=0;j<6;j++)if(Photo.palette[j]==c)return j;
        throw new AssertionError("Non-ink output");
    }
    static void calibrated(){
        // Keep the original coverage benchmark on its reference calibration.
        Panel[] bank={Prism.base()};
        int[] samples={0xff41cfff,0xffb575b1,0xffecd16f,0xff5b6f84,0xffc696be,0xff508240,0xfff5c9aa,0xffee4444};
        int[] patch=new int[19200];
        for(int mode:new int[]{0,1,2,3,4,9,11,12,13,17,18,20,25,34,38,39,40,41,42,Look.REGIONAL,Look.ORDERED}){
            double error=0;
            for(int c:samples){
                Look look=new Look();
                Look.frameDefault(look,true);
                Arrays.fill(patch,c);
                int[] reference=patch.clone();
                look.renderColor(reference,bank,Studio.PAPER);
                look.auto=false;look.mode=mode;
                byte[] packed=look.renderColor(patch,bank,Studio.PAPER);
                for(int i=0;i<patch.length;i++)assert patch[i]==Photo.palette[Vision.ink(packed,i)];
                error+=meanError(patch,reference);
            }
            // Atkinson deliberately drops a quarter of the residual. Sierra
            // projects into the measured gamut before choosing an ink.
            double limit=mode==2?12:mode>=11&&mode<=13?7:3;
            assert error/samples.length<limit:mode+" paper error "+error/samples.length;
        }
    }
    public static void main(String[] args){
        calibrated();
        int[] patches=new int[120*160];
        for(int i=0;i<patches.length;i++)patches[i]=Photo.palette[(i%120)/20];
        Look look=new Look();
        Look.frameDefault(look,false);
        int[] modes=Arrays.copyOf(ExtraDither.colour,ExtraDither.colour.length+2);
        modes[modes.length-2]=Look.REGIONAL;
        modes[modes.length-1]=Look.ORDERED;
        int count=0;
        for(int mode:modes){
            look.mode=mode<0?Look.BASE:mode;look.auto=mode<0;
            int mask=mask(look.renderColor(patches.clone(),new Panel[3],Studio.PAPER));
            assert mask==(mode==ExtraDither.POCKET?3:63):mode;
            if(mask!=63)System.out.println("Mode "+mode+" ink mask "+Integer.toBinaryString(mask));
            else count++;
        }
        System.out.println(count+" of "+modes.length+" modes used all six inks");
        int[] ramp=new int[1200*1600];
        for(int i=0;i<ramp.length;i++){
            int t=(i/1200)*99/1599;
            ramp[i]=Ultra.rgb(64+t,24+t,106+t);
        }
        int[] target=ramp.clone();
        byte[] raw=Regional.ordered(ramp,100,85,false);
        int white=0;double mse=0;
        for(int i=0;i<ramp.length;i++){
            if(ramp[i]==-1)white++;
            int d=Quality.luma(ramp[i])-Quality.luma(target[i]);
            mse+=d*d;
        }
        // Original ramp used 547575 white dots and had 103.32 luma RMS.
        assert white<275000 && mse/ramp.length<95*95;
        assert mask(raw)==63;
        int maxError=0;
        for(int y=0;y<1600;y+=16)for(int shift=0;shift<24;shift+=8){
            int delta=0;
            for(int i=y*1200;i<(y+16)*1200;i++)
                delta+=((ramp[i]>>shift)&255)-((target[i]>>shift)&255);
            maxError=Math.max(maxError,Math.abs(delta));
        }
        System.out.printf("Maximum 16-row channel error %.2f/255%n",maxError/19200.);
        assert maxError<3*19200;
        int[] smart=target.clone();
        Regional.smart(smart,100,85,false,true,true);
        assert Arrays.equals(smart,ramp);
        System.out.printf("Violet ramp: %d white pixels, luma RMS %.2f, mask %s%n",
            white,Math.sqrt(mse/ramp.length),Integer.toBinaryString(mask(raw)));
        for(int mode:new int[]{ScreenTone.BAYER,ScreenTone.DOT,PrintDither.HALF,PrintDither.STIPPLE}){
            Arrays.fill(patches,0xff643995);
            int inks=Integer.bitCount(mask(ScreenTone.raster(patches,mode,100,false)));
            // Automatic uses red, blue and white on this violet. Forcing a
            // fourth ink here moves the printed shade away from its target.
            assert inks>=3:mode;
            int[] reference=new int[19200];
            Arrays.fill(reference,0xff643995);
            Panel.mappedTargets().raster(reference,100,0);
            assert meanError(patches,reference)<5:mode;
            System.out.println("Mode "+mode+" violet patch ink count "+inks);
        }
    }
}
