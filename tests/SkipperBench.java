// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.file.*;
import java.util.*;

/** Offline simulator for the Skipper generator; uses the app's actual editor renderer. */
public class SkipperBench {
    static final int W=600,H=800,S=25,CORE=15,COUNT=W/S*(H/S);
    public static void main(String[] args)throws Exception {
        if(args[0].equals("standard")){
            Files.write(Path.of(args[1]),Prism.base().exportCameraLut());
            return;
        }
        Panel table=CameraLut.imported(Files.readAllBytes(Path.of(args[0])));
        byte[] probes=Files.readAllBytes(Path.of(args[1]));
        if(probes.length%3!=0||probes.length/3>COUNT)throw new IllegalArgumentException("Too many probes");
        int n=probes.length/3;
        int[] slots=new int[COUNT];
        Arrays.fill(slots,-1);
        Integer[] order=new Integer[COUNT];
        for(int i=0;i<COUNT;i++)order[i]=i;
        Collections.shuffle(Arrays.asList(order),new Random(80127));
        for(int i=0;i<n;i++)slots[order[i]]=i;
        int[] src=new int[W*H];
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int j=slots[(y/S)*(W/S)+x/S];
            src[y*W+x]=j<0?0xff808080:Ultra.rgb(probes[3*j]&255,probes[3*j+1]&255,probes[3*j+2]&255);
        }
        Look look=new Look();
        Look.frameDefault(look,true);
        look.auto=false;look.mode=Look.REGIONAL;look.profile=Profile.STANDARD;
        look.calibration=0;look.tableBrightness=0;look.strength=100;look.edge=70;
        look.smartStrength=false;look.shadowCutoff=64;
        long start=System.nanoTime();
        byte[] raster=look.renderColor(src,new Panel[]{table},Studio.PAPER);
        if(raster.length!=W*H/2)throw new AssertionError("bad raster");
        double[][] mean=new double[n][3];
        for(int j=0;j<COUNT;j++){
            int i=slots[j];if(i<0)continue;
            int x0=j%(W/S)*S+(S-CORE)/2,y0=j/(W/S)*S+(S-CORE)/2;
            for(int y=y0;y<y0+CORE;y++)for(int x=x0;x<x0+CORE;x++){
                int k=y*W+x,ink=Vision.ink(raster,k);
                if(ink<0||ink>=6||src[k]!=Photo.palette[ink])throw new AssertionError("Invalid pixel");
                for(int c=0;c<3;c++)mean[i][c]+=table.component(ink,c);
            }
        }
        try(DataOutputStream out=new DataOutputStream(new FileOutputStream(args[2]))){
            for(double[] a:mean)for(double v:a)out.writeDouble(v/(CORE*CORE));
        }
        System.out.printf(Locale.ROOT,"%d patches, Adaptive Regional %.0f ms%n",n,(System.nanoTime()-start)/1e6);
    }
}
