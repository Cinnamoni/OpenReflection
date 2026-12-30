// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.graphics.Bitmap;
import java.util.*;
import java.util.function.Supplier;

/** Run with each desktop jar in a fresh JVM. Measures CPU stages, not GPU presentation. */
public final class DesktopRender {
    private static final int W=1200,H=1600;
    private static final int[] source=new Random(198).ints(W*H).toArray();
    private static final Panel panel=Skipper.table();
    private static Object render(){
        int[] pixels=source.clone();
        byte[] raw=SkipperHybrid.raster(pixels,panel,SkipperHybrid.BALANCED,100,
            Regional.DEFAULT_CUTOFF,false,true,false,SageScene.NONE,true);
        return new Object[]{pixels,raw};
    }
    private static void measure(String stage,int samples,Supplier<Object> run){
        RenderWorkers.desktopBudget(false,1);
        Object reference=run.get();
        int threads=RenderWorkers.desktopBudget(false,0);
        long[] times=new long[samples];
        for(int i=-4;i<samples;i++){
            long start=System.nanoTime();
            Object result=run.get();
            long elapsed=System.nanoTime()-start;
            if(!Objects.deepEquals(reference,result))throw new AssertionError(stage+" output changed");
            if(i>=0)times[i]=elapsed;
        }
        Arrays.sort(times);
        System.out.printf(Locale.ROOT,"%s auto=%d median %.2f ms (%d samples), checksum %08x%n",
            stage,threads,times[samples/2]/1e6,samples,Arrays.deepHashCode(new Object[]{reference}));
    }
    public static void main(String[] args){
        Bitmap surface=Bitmap.createBitmap(W,H,Bitmap.Config.ARGB_8888);
        measure("ARGB write + read",21,()->{
            int[] copy=new int[source.length];
            surface.setPixels(source,0,W,0,0,W,H);
            surface.getPixels(copy,0,W,0,0,W,H);
            return copy;
        });
        for(int i=0;i<source.length;i++)source[i]|=0xff000000;
        measure("Shadow mask",21,()->SkipperHybrid.shadowInterior(source,W));
        measure("Skipper Balanced raster",11,DesktopRender::render);
    }
}
