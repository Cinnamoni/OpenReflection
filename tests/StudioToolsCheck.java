// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

final class StudioToolsCheck {
    public static void main(String[] args){
        int[] crop=new int[120*160];
        for(int y=20;y<120;y++)for(int x=91;x<116;x++)crop[y*120+x]=0xffef9066;
        float focus=FrameTools.focus(crop,120,160,.5f,true);
        assert focus>.6f;
        assert FrameTools.cropOffset(focus,2400,1200,0)<0;
        assert FrameTools.cropOffset(.99f,1200,1200,0)==0;
        assert FrameTools.cropOffset(0,1800,1600,20)==120;
        int[] source=new int[1200*1600];
        Arrays.fill(source,0xff000000);
        Arrays.fill(source,0,1200*800,0xffffffff);
        byte[] raw=new byte[source.length/2];
        RenderReport r=new RenderReport(source,raw,Photo.palette);
        assert r.bands[0]==60000&&r.bands[3]==60000;
        assert r.accuracy[0]==RenderReport.colors[3]&&r.accuracy[119999]==RenderReport.colors[0];
        assert RenderReport.band(.05)==1&&RenderReport.band(.10)==2;
    }
}
