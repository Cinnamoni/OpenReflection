// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
import java.util.Random;

final class SpectraCalibrationCheck {
    public static void main(String[] args){
        DerivedTableBank bank=new DerivedTableBank(null,null);
        assert SpectraLooks.slot(40)==24;
        assert SpectraLooks.slot(41)==25;
        assert SpectraLooks.slot(42)==26;
        Panel[] initial=bank.bank(24,false).panels;
        assert initial[25]==null&&initial[26]==null;
        int[] src=new Random(41).ints(120*160).map(c->c|0xff000000).toArray();
        for(int id:new int[]{41,42}){
            int slot=SpectraLooks.slot(id);
            Panel[] panels=bank.bank(slot,false).panels;
            Panel table=panels[slot];
            assert panels[24]==Skipper.table();
            assert SpectraLooks.label(slot,panels).equals(id==41?"Ideal":"Skipper Refined");
            assert table.spectraCoordinates();
            assert !table.hasCameraInkCoordinates();
            for(int endpoint:new int[]{0,1}){
                int[] patch=new int[src.length];
                Arrays.fill(patch,Photo.palette[endpoint]);
                for(byte packed:table.raster(patch,100,0))assert packed==17*endpoint;
            }
            Look look=new Look();
            look.selectTable(slot);
            look.profile=Profile.ANIME;
            look.auto=false;
            look.tableBrightness=12;
            look.strength=0;
            int[] expected=src.clone();
            byte[] raw=table.brightness(12).raster(expected,100,0);
            int[] nearest=src.clone();
            byte[] zero=table.brightness(12).raster(nearest,0,0);
            assert !Arrays.equals(raw,zero);
            for(int mode:new int[]{Look.OFFICIAL,SkipperHybrid.BALANCED,ExperimentalDither.FIRST,Look.ORDERED}){
                look.mode=mode;
                int[] actual=src.clone();
                boolean fixed=mode==Look.OFFICIAL||mode==SkipperHybrid.BALANCED;
                assert Arrays.equals(fixed?raw:zero,look.renderColor(actual,panels,Studio.PAPER));
                assert Arrays.equals(fixed?expected:nearest,actual);
            }
            Look restored=new Look();
            Look.restore(restored,Look.encodeLook(look),panels);
            assert restored.selectedTable(panels)==table;
        }
        assert initial[25]==null&&initial[26]==null;
        Panel ideal=Skipper.ideal();
        for(int c:new int[]{0xff000000,0xff4488ee,0xffffffff})
            assert ideal.brightness(15).mapped(c)==ideal.mapped(ideal.brightness(15).compensate(c));
        for(int id:new int[]{41,42})for(boolean pc:new boolean[]{false,true}){
            Look look=new Look();
            look.pc=pc;
            look.profile=pc?Profile.STANDARD:Profile.MANGA;
            look.mode=Look.OFFICIAL;
            look.auto=false;
            look.block=4;
            int slot=SpectraLooks.slot(id);
            Panel[] panels=bank.bank(slot,false).panels;
            look.selectTable(slot);
            byte[] output=look.renderColor(src.clone(),panels,Studio.PAPER);
            look.selectTable(-1);
            assert Arrays.equals(output,look.renderColor(src.clone(),panels,Studio.PAPER));
        }
    }
}
