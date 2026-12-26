// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
/** Native verification only. Synthetic inputs, no renderer or device timing. */
public class AutoPerformanceBench {
    static final int W=1200,H=1600;
    static double sink;
    public static void main(String[] args){
        int[] src=AutoScoreMemoCheck.source(W);
        AutoArtifacts.Prepared prepared=new AutoArtifacts.Prepared(src,W,0,0,W,H);
        byte[][] images=new byte[8][];
        for(int i=0;i<8;i++)images[i]=AutoScoreMemoCheck.raster(src.length,720+i);
        for(int mode=0;mode<3;mode++){
            long[] times=new long[31];
            for(int i=-12;i<times.length;i++){
                byte[] raster=images[i&7];
                long t=System.nanoTime();
                double[] result=AutoArtifacts.verify(src,raster,Studio.PAPER,W,0,0,W,H,prepared,mode!=0,mode==2);
                long ns=System.nanoTime()-t;
                if(i>=0)times[i]=ns;
                for(double v:result)sink+=v;
            }
            Arrays.sort(times);
            System.out.printf(Locale.ROOT,"mode=%d median %.2f ms p95 %.2f ms checksum %.6f%n",mode,times[15]/1e6,times[29]/1e6,sink);
        }
    }
}
