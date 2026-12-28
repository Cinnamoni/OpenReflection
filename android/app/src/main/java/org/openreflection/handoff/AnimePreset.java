// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Stable editor-only recipe identity. The original Anime Classic and every
 * existing Skipper preset retain their profile IDs and rendering paths. */
final class AnimePreset {
    static final String NAME="Anime Optimized";
    static final int ID=Look.SKIPPER_REFINED_PROFILE+1;

    static int rendererProfile(int selected){
        return selected==ID?Profile.ANIME.ordinal()+1:selected;
    }

    private AnimePreset(){}
}
