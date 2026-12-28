// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Two new editor-only profile and finish identities. Existing catalogue
 * indices remain stable, including the original chunky Pocket 1-bit finish. */
final class MonochromePreset {
    static final String GRAYSCALE="Grayscale", BIT_COLOUR="1-bit Colour";
    static final String GRAY_DITHER="Grayscale Diffusion", BIT_DITHER="1-bit Colour";
    static final int GRAY_PROFILE=PhotosPreset.ID+1, BIT_PROFILE=GRAY_PROFILE+1;
    static final int NONE=0, GRAY=1, COLOUR=2;

    static int rendererProfile(int selected){
        return selected==GRAY_PROFILE||selected==BIT_PROFILE?Profile.STANDARD.ordinal()+1:selected;
    }

    static int[] choices(int profile){
        return profile==Profile.MANGA.ordinal()+1?ExtraDither.mono:ExtraDither.colour;
    }

    static int firstFinish(int[] choices){
        // Must match FlutterHome.modes(): all existing options, including
        // retired slots, remain ahead of the two new finishes.
        int count=choices.length+Serpentine.names.length+9+ExperimentalDither.names.length;
        if(choices==ExtraDither.colour)count+=3+NeonGamut.names.length+PastelGamut.names.length;
        return count;
    }

    static int finish(int profile,int dither){
        int offset=dither-firstFinish(choices(profile));
        return offset==0?GRAY:offset==1?COLOUR:NONE;
    }

    static int rendererDither(int profile,int dither){
        if(finish(profile,dither)==NONE)return dither;
        int[] ids=choices(profile);
        // The opt-in binary renderer handles the pixels. The conventional
        // fallback is a neutral, non-automatic finish for source preparation.
        for(int i=0;i<ids.length;i++)if(ids[i]==5)return i;
        return 0;
    }

    static boolean pocket(int profile,int dither){
        return Serpentine.fromPicker(choices(profile),dither)==ExtraDither.POCKET;
    }

    private MonochromePreset(){}
}
