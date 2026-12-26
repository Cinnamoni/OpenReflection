// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
import java.util.Random;

public final class NativeIdeal {
    static { System.loadLibrary("ideal"); }
    static boolean enabled;
    static int calls, reductions;
    static native boolean diffuse(int[] src,byte[] grid,byte[] result,int width);
    static native void count(int[] src,byte[] raw,int from,int to,int[] result,boolean warm);

    static byte[] raster(int[] src,byte[] data,int w){
        byte[] raw=new byte[src.length/2];
        if(!diffuse(src,data,raw,w))throw new AssertionError("Invalid Ideal grid");
        calls++;
        return raw;
    }
    static int[] counters(int[] src,byte[] raw,int w,int h,boolean warm){
        int[] out=new int[warm?4:5];
        reductions++;
        RenderWorkers.ranges(h,(long)w*h,(a,b)->{
            int[] part=new int[out.length];
            count(src,raw,a*w,b*w,part,warm);
            synchronized(out){for(int k=0;k<out.length;k++)out[k]+=part[k];}
        });
        return out;
    }
    static final Panel[] tables=new Panel[64];
    static final int slot=SpectraLooks.slot(Skipper.IDEAL);
    static byte[] run(int type,int[] p,byte[] ink){
        int w=FrameTools.width(p),h=p.length/w;
        if(type==0)return tables[slot].raster(p,100,0);
        if(type==1){
            int[] a=IdealYellowFeedback.artifacts(p,ink,w,h),b=IdealWarmDusk.warmSpots(p,ink);
            return java.nio.ByteBuffer.allocate(36).putInt(a[0]).putInt(a[1]).putInt(a[2])
                    .putInt(a[3]).putInt(a[4]).putInt(b[0]).putInt(b[1]).putInt(b[2]).putInt(b[3]).array();
        }
        Look v=new Look();
        v.auto=false;v.profile=Profile.ANIME;v.mode=SkipperHybrid.BALANCED;v.selectTable(slot);
        v.configureNeonScene(p,0,0,w,h,tables);
        return v.renderColor(p,tables,Studio.PAPER);
    }
    static void pair(int type,int[] src,byte[] ink,int round,String name){
        int[][] pixels={src.clone(),src.clone()};
        byte[][] results=new byte[2][];
        long[] elapsed=new long[2];
        calls=reductions=0;
        for(int i=0;i<2;i++){
            int k=(round+i)&1;
            enabled=k==1;
            long start=System.nanoTime();
            results[k]=run(type,pixels[k],ink);
            elapsed[k]=System.nanoTime()-start;
        }
        if(!Arrays.equals(results[0],results[1])||!Arrays.equals(pixels[0],pixels[1]))
            throw new AssertionError(name+" mismatch at "+Arrays.mismatch(results[0],results[1]));
        if(type==0&&calls!=1||type==1&&reductions!=2)throw new AssertionError("Missing native path");
        if(round>=0)System.out.println(name+","+round+","+elapsed[0]+","+elapsed[1]+","+calls+","+reductions);
    }
    public static void main(String[] args)throws Exception{
        tables[slot]=Skipper.ideal();
        if(IdealYellowGrid.data()==null)throw new AssertionError("Missing grid");
        if(args.length==1){
            enabled=Boolean.parseBoolean(args[0]);
            IdealParity.main(new String[0]);
            return;
        }
        System.out.println("case,round,java_ns,native_ns,diffusion_calls,count_calls");
        for(int w:new int[]{120,150,300,600,1200}){
            int[] src=new Random(188).ints(w*w*4/3).map(c->c|0xff000000).toArray();
            byte[] ink=runJava(src);
            for(int type=0;type<2;type++){
                for(int n=-3;n<(w==1200?10:0);n++)
                    pair(type,src,ink,n,type==0?"diffusion":"counts");
            }
        }
        for(int scene:new int[]{3,10,4}){
            int[] palette=IdealParity.scenes[scene];
            Random random=new Random(188);
            int[] src=new int[1920000];
            for(int i=0;i<src.length;i++)
                src[i]=0xff000000|(palette.length==0?random.nextInt():palette[random.nextInt(palette.length)]);
            for(int n=-2;n<6;n++){
                src[4804]^=1;
                pair(2,src,null,n,"scene"+scene);
            }
        }
    }
    static byte[] runJava(int[] src){
        enabled=false;
        return tables[slot].raster(src.clone(),100,0);
    }
}
