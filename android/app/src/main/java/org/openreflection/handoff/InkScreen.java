// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Ordered coverage in the calibrated RGB hull. Reuse one six-entry buffer per image. */
final class InkScreen {
    static void separate(int target,int[] w){
        Tetrahedral.separate(target,w);
        // Keep the neutral axis entirely black and white. Fade into the
        // lower-contrast separation continuously as chroma increases.
        int r=target>>16&255,g=target>>8&255,b=target&255;
        int chroma=Cartoon.spread(r,g,b);
        int amount=Math.min(64,Math.max(0,chroma-12));
        // K + W = blue + yellow. K + yellow = red + green.
        // Both exchanges preserve RGB sums and total area in the nominal
        // ink model. Spend up to two blacks per white to favour RGB.
        int replace=Math.min(w[1],w[0]);
        int split=Math.min(w[0]-replace,w[2]+replace);
        replace=(replace*amount+32)/64;
        split=Math.min(w[0]-replace,Math.min(w[2]+replace,(split*amount+32)/64));
        w[0]-=replace+split;
        w[1]-=replace;
        w[2]+=replace-split;
        w[3]+=split;
        w[4]+=replace;
        w[5]+=split;
    }
    static int pick(int target,int rank,int strength,int[] w){
        separate(target,w);
        return Tetrahedral.ink(w,rank,strength);
    }
}
