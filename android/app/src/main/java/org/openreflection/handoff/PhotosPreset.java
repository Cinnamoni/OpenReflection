// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Dedicated photographic recipe, independent of the existing Anime
 * preparation. No change to any previously saved profile or LUT. */
final class PhotosPreset {
    static final String NAME="Photos";
    static final int ID=AnimePreset.ID+1;

    static int rendererProfile(int selected){
        return selected==ID?Profile.STANDARD.ordinal()+1:selected;
    }

    /** Use the six-pigment grid on Standard-prepared photographic RGB.
     * Return null for other user-selected LUTs or finishes; the normal
     * renderer remains responsible for those choices. */
    static byte[] renderIfApplicable(Look look,int[] pixels,Panel[] tables){
        if(look.profile!=Profile.STANDARD||look.pc||look.auto||
            look.mode!=SkipperHybrid.BALANCED||look.strength<70||
            look.tableBrightness!=0||look.calibration!=SpectraLooks.slot(Skipper.REFINED)||
            look.selectedTable(tables)!=Skipper.refined())return null;
        // The user can still increase adaptive detail explicitly; the default
        // recipe leaves it at zero. Ordinary source sharpening happens during
        // the photographic preparation in Main.process.
        if(look.adaptiveSharp>0&&!look.sharpeningOff)
            Quality.adaptive(pixels,Silk.detail(look.adaptiveSharp),look.sharpeningCutoff());
        return RefinedCoverage.raster(pixels);
    }

    private PhotosPreset(){}
}
