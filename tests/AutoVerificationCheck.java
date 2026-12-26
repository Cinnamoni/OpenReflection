// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
import java.util.concurrent.CancellationException;

public final class AutoVerificationCheck {
    public static void main(String[] args){
        int w=600,h=800;
        int[] src=AutoScoreMemoCheck.source(w);
        byte[] raw=AutoScoreMemoCheck.raster(src.length,812);
        AutoArtifacts.Prepared prepared=new AutoArtifacts.Prepared(src,w,7,11,w-3,h-2);
        double[] expected=AutoArtifacts.verify(src,raw,Studio.PAPER,w,7,11,w-3,h-2,null,true,false);
        for(boolean parallel:new boolean[]{true,false}){
            double[] got=AutoArtifacts.verify(src,raw,Studio.PAPER,w,7,11,w-3,h-2,prepared,true,parallel);
            assert Arrays.equals(expected,got);
            assert Arrays.equals(Arrays.copyOf(got,4),AutoArtifacts.measure(prepared,raw,Studio.PAPER));
        }
        assert AutoArtifacts.verify(src,raw,Studio.PAPER,w,0,0,24,24,null,true,false).length==4;
        FrameTools.superseded.set(()->true);
        try{
            AutoArtifacts.verify(src,raw,Studio.PAPER,w,7,11,w-3,h-2,prepared,true,true);
            throw new AssertionError("Cancellation lost");
        }catch(CancellationException ok){}finally{FrameTools.superseded.remove();}
        // 100 repeatable colour fields and contours. Displacing
        // pigments must hurt native fidelity; this is not a user preference test.
        int size=192;
        int[] original=new int[size*size],clean=new int[original.length],wrong=clean.clone();
        for(int i=0;i<100;i++){
            for(int j=0;j<original.length;j++){
                int x=j%size,y=j/size;
                int ink=(i+x/(5+i%31)+y/(7+i%19))%6;
                clean[j]=ink;wrong[j]=(ink+1+i%5)%6;
                original[j]=Studio.PAPER[ink];
            }
            var crop=new AutoArtifacts.Prepared(original,size,0,0,size,size);
            double good=AutoArtifacts.verify(original,AutoArtifactsCheck.raster(clean),Studio.PAPER,size,0,0,size,size,crop,true,false)[4];
            double bad=AutoArtifacts.verify(original,AutoArtifactsCheck.raster(wrong),Studio.PAPER,size,0,0,size,size,crop,true,false)[4];
            assert good>bad: i+": "+good+" vs "+bad;
        }
        System.out.println("Native fidelity: 100 synthetic pigment displacements, deterministic parallel reduction, cache parity and cancellation passed");
    }
}
