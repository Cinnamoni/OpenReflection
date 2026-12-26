// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class IdealSofteningCheck {
    public static void main(String[] args){
        int slot=SpectraLooks.slot(Skipper.IDEAL),camera=SpectraLooks.slot(Skipper.ID);
        Panel[] bank=new Panel[Math.max(slot,camera)+1];
        bank[slot]=Skipper.ideal();bank[camera]=Panel.dawn();
        Look look=new Look();Look.frameDefault(look,true);
        look.profile=Profile.ANIME;look.auto=false;look.mode=SkipperHybrid.BALANCED;
        look.selectTable(slot);look.finishControls(0,false);
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;int[] source=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++)
                source[y*w+x]=x<w/2?0xff202030:0xffe0d0c0;
            int[] off=source.clone();IdealSoftening.apply(off,0);
            assert Arrays.equals(off,source);
            int[] low=source.clone(),high=source.clone();
            IdealSoftening.apply(low,25);IdealSoftening.apply(high,100);
            int i=w*(h/2)+w/2-1;
            int a=source[i]&255,b=low[i]&255,c=high[i]&255;
            assert c>a&&a<=b&&b<=c;
            if(w==1200)assert c-a<30:"Adaptive softening must retain the step edge";
            assert high[0]==source[0]&&high[high.length-1]==source[source.length-1];
            int[] fixed=source.clone();Arrays.fill(fixed,0xffb08090);IdealSoftening.apply(fixed,100);
            for(int color:fixed)assert color==0xffb08090;
            look.idealSoftening=100;assert look.idealSofteningActive(bank);
            byte[] enabled=look.renderColor(source.clone(),bank,Studio.PAPER);
            look.idealSoftening=0;
            assert Arrays.equals(enabled,look.renderColor(high.clone(),bank,Studio.PAPER)):"soften exactly once";
            if(w>=600)assert !Arrays.equals(enabled,look.renderColor(source.clone(),bank,Studio.PAPER));
        }
        look.idealSoftening=65;
        String recipe=Look.encodeLook(look);
        Look restored=new Look();Look.restore(restored,recipe,bank);
        assert restored.idealSoftening==65;
        assert restored.mode==look.mode&&restored.calibration==slot;
        look.idealSoftening=0;Look.restore(restored,Look.encodeLook(look),bank);
        assert restored.idealSoftening==0:"old recipe clears new option";
        look.idealSoftening=100;look.selectTable(camera);
        assert !look.idealSofteningActive(bank);
        look.selectTable(slot);look.mode=Look.OFFICIAL;assert !look.idealSofteningActive(bank);
        look.mode=SkipperHybrid.BALANCED;look.pc=true;assert !look.idealSofteningActive(bank);
        look.resetDither();assert look.idealSoftening==0;
        System.out.println("Ideal softening: four resolutions, monotonic RGB blend, exact zero, one pre-dither pass, isolation and legacy persistence passed.");
    }
}
