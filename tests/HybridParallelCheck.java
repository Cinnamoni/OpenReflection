// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
import java.util.concurrent.CancellationException;

/** Parallel target preparation is independent; actual diffusion remains serial. */
final class HybridParallelCheck {
    private static int[] source(int w) {
        int h=w*4/3;int[] a=new int[w*h];
        int[] colors={0xff242a35,0xff7f98a4,0xffbd9162,0xffcb4d42,0xffe1cda9,0xfff9f9f9,0xff96aa8c,0xff9f83c5};
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int zone=(x*8/w+3*y/h)%8,d=(x+3*y)%17;
            int c=colors[zone];
            a[y*w+x]=Ultra.rgb(Render.clip((c>>16&255)+d),Render.clip((c>>8&255)+d),Render.clip((c&255)+d));
        }
        return a;
    }
    private static byte[] render(int[] source,Panel table,int mode,int scene,boolean diffused){
        return SkipperHybrid.raster(source,table,mode,100,Regional.DEFAULT_CUTOFF,false,true,diffused,scene,true);
    }
    public static void main(String[] args){
        Panel table=Skipper.table();int[] src=source(600);
        int[] scenes={SageScene.NONE,SageScene.WARM_GOLD,SageScene.COOL_SPECTRAL,SageScene.AMBER_CHARCOAL,
            SageScene.COOL_SUNRISE,SageScene.WARM_LIGHT,SageScene.NAVY_DUSK};
        try{
            for(int scene:scenes){
                boolean diffused=scene==SageScene.NAVY_DUSK;
                int mode=scene==SageScene.COOL_SUNRISE?SkipperHybrid.STRONGER:SkipperHybrid.BALANCED;
                int[] serialSource=src.clone(),parallelSource=src.clone(),lowSource=src.clone();
                byte[][] serial=new byte[1][];
                // Nested range work is executed serially by the shared workers.
                RenderWorkers.budget(false);
                RenderWorkers.ranges(2,480000,(start,end)->{
                    if(start==0)serial[0]=render(serialSource,table,mode,scene,diffused);
                });
                byte[] parallel=render(parallelSource,table,mode,scene,diffused);
                RenderWorkers.budget(true);
                byte[] low=render(lowSource,table,mode,scene,diffused);
                if(!Arrays.equals(serial[0],parallel)||!Arrays.equals(serial[0],low)||
                    !Arrays.equals(serialSource,parallelSource)||!Arrays.equals(serialSource,lowSource))
                    throw new AssertionError("Hybrid worker budget changed output: "+scene);
            }
            FrameTools.superseded.set(()->true);
            try {
                render(src.clone(),table,SkipperHybrid.BALANCED,SageScene.WARM_GOLD,false);
                throw new AssertionError("Hybrid ignored cancelled preview");
            } catch(CancellationException expected){} finally {FrameTools.superseded.remove();}
        } finally {RenderWorkers.budget(false);}
        System.out.println("Hybrid serial, normal and low worker budgets, highlight lock and cancellation passed");
    }
}
