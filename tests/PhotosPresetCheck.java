// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** The dedicated coverage route is opt-in and never intercepts other finishes. */
public final class PhotosPresetCheck {
    public static void main(String[] args){
        assert PhotosPreset.ID==AnimePreset.ID+1;
        assert PhotosPreset.NAME.equals("Photos");
        for(int i=0;i<PhotosPreset.ID;i++)assert PhotosPreset.rendererProfile(i)==i;
        int hybrid=ExtraDither.colour.length+Serpentine.names.length+9;
        Look look=new Look();Look.frameDefault(look,true);
        look.selectEditorProfile(PhotosPreset.rendererProfile(PhotosPreset.ID),hybrid);
        assert look.profile==Profile.STANDARD&&!look.auto&&look.mode==SkipperHybrid.BALANCED;
        int slot=SpectraLooks.slot(Skipper.REFINED);
        Panel[] panels=new Panel[slot+1];panels[slot]=Skipper.refined();
        look.selectTable(slot);look.finishControls(0,false);
        int w=120,h=160;int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)
            src[y*w+x]=Ultra.rgb(35+x*2,40+y,20+(x+y)/2);
        byte[] first=PhotosPreset.renderIfApplicable(look,src.clone(),panels);
        assert first!=null&&first.length==src.length/2;
        assert Arrays.equals(first,RefinedCoverage.raster(src.clone()));
        assert Arrays.equals(first,PhotosPreset.renderIfApplicable(look,src.clone(),panels));
        for(int i=0;i<src.length;i++){int ink=Vision.ink(first,i);assert ink>=0&&ink<6;}
        look.mode=1;assert PhotosPreset.renderIfApplicable(look,src.clone(),panels)==null;
        look.mode=SkipperHybrid.BALANCED;look.tableBrightness=1;
        assert PhotosPreset.renderIfApplicable(look,src.clone(),panels)==null;
        look.tableBrightness=0;look.strength=40;
        assert PhotosPreset.renderIfApplicable(look,src.clone(),panels)==null;
        look.strength=100;look.pc=true;
        assert PhotosPreset.renderIfApplicable(look,src.clone(),panels)==null;
        look.pc=false;look.selectTable(SpectraLooks.slot(Skipper.ID));
        assert PhotosPreset.renderIfApplicable(look,src.clone(),panels)==null;
        look.selectTable(slot);look.auto=true;
        assert PhotosPreset.renderIfApplicable(look,src.clone(),panels)==null;
        // Standard photographic tone processing does not invoke Cartoon.prepare.
        assert look.preparationProfile()==Profile.STANDARD;
        System.out.println("Photos stable ID, optical grid, deterministic six inks, natural preparation and manual fallback checks passed.");
    }
}
