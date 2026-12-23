// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class SceneFixtureCheck {
    public static void main(String[] args) {
        // Verify the optimized row copies against the direct coordinate formula.
        for (int w : new int[]{1,2,3,7,120,150,300,600,1200}) {
            int h=Math.max(1,w*4/3);
            int[] pixels=new int[w*h];
            for (boolean horizontal : new boolean[]{false,true})
                for (int phase=0;phase<4;phase++) {
                    SceneFixture.bands(pixels,w,h,phase,horizontal,(band,d)->band*3+d);
                    for (int y=0;y<h;y++)for (int x=0;x<w;x++) {
                        int band=((horizontal?y:x)+phase)%(horizontal?h:w)*20/(horizontal?h:w);
                        assert pixels[y*w+x]==band*3+(x+y)%3 : "fixture pixel "+x+","+y;
                    }
                }
        }
        System.out.println("Band fixture row copies match the direct pixel formula");
    }
}
