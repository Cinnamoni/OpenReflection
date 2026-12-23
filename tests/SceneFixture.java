// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
import java.util.function.IntBinaryOperator;

/** Builds the same twenty-band, three-phase pixels using a tiny colour palette and row copies. */
final class SceneFixture {
    private SceneFixture() {}
    static int[] bands(int[] pixels, int w, int h, int phase, boolean horizontal,
                       IntBinaryOperator colour) {
        int[][] palette = new int[20][3];
        for (int band=0;band<20;band++)
            for (int d=0;d<3;d++) palette[band][d]=colour.applyAsInt(band,d);
        if (horizontal) {
            int[] previous = new int[60];
            Arrays.fill(previous,-1);
            for (int y=0;y<h;y++) {
                int band=(y+phase)%h*20/h, key=band*3+y%3, offset=y*w;
                if (previous[key]>=0) System.arraycopy(pixels,previous[key],pixels,offset,w);
                else {
                    for (int x=0;x<w;x++) pixels[offset+x]=palette[band][(x+y)%3];
                    previous[key]=offset;
                }
            }
        } else {
            int rows=Math.min(3,h);
            for (int y=0;y<rows;y++)
                for (int x=0;x<w;x++) pixels[y*w+x]=palette[(x+phase)%w*20/w][(x+y)%3];
            for (int y=rows;y<h;y++) System.arraycopy(pixels,(y%3)*w,pixels,y*w,w);
        }
        return pixels;
    }
}
