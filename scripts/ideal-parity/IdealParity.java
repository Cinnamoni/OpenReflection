// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.util.Random;

/** Run against both revisions and compare stdout byte for byte. */
public final class IdealParity {
    static final int[][] scenes={
        {0x412318,0x412318,0xe08028,0xffdf91,0xaa5028},
        {0x191321,0x1c1720,0x8249aa,0xc74f87,0x3954ad},
        {0x20202a,0x20202a,0x272b35,0x8094a2,0x397699},
        {0x191921,0x192332,0x54291a,0x267a92,0xaa6020,0x308641},
        {0x212121,0x212121,0x828282,0x8094a2,0x808080,0x727272},
        {0x442e28,0x442e28,0x68798b,0x997f73,0x306080,0x9a8fa2},
        {0x3182aa,0x308641,0xf0c041,0x67dbff},
        {0x418ad1,0x52c3fb,0x8de0ff},
        {0xffba51,0xffcd76,0xe46522},
        {0x303030,0xe1e1e1,0xe1e1e1,0x888888,0x75b4e2},
        {}
    };
    static int gates(int[] p,int w,int h){
        boolean[] a={IdealAmberArchitecture.accepts(p,w,h),IdealVioletDuskLandscape.accepts(p,w,h),
            IdealRainShadows.accepts(p,w,h),IdealTwilightWater.accepts(p,w,h),
            IdealTexturedDusk.accepts(p,w,h),IdealWarmDusk.accepts(p,w,h),
            IdealVividLandscape.accepts(p,w,h),IdealLuminousGlass.accepts(p,w,h),
            IdealSunlitEmber.accepts(p,w,h),IdealPrismaticMaterial.acceptsIvory(p,w,h)};
        int mask=0;
        for(int i=0;i<a.length;i++)if(a[i])mask|=1<<i;
        return mask;
    }
    public static void main(String[] args)throws Exception{
        Panel[] tables=new Panel[64];
        Panel ideal=Skipper.ideal();
        tables[SpectraLooks.slot(Skipper.IDEAL)]=ideal;
        if(IdealYellowGrid.data()==null||!ideal.spectraCoordinates())throw new AssertionError();
        DataOutputStream out=new DataOutputStream(new BufferedOutputStream(System.out));
        Random random=new Random(188);
        int seen=0;
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;
            int[] src=new int[w*h];
            for(int j=0;j<scenes.length;j++){
                int[] palette=scenes[j];
                for(int i=0;i<src.length;i++)src[i]=0xff000000|(palette.length==0?random.nextInt():palette[random.nextInt(palette.length)]);
                int mask=gates(src,w,h);
                seen|=mask;
                out.writeInt(mask);
                if(w>300&&j!=3&&j!=10)continue;
                Look v=new Look();
                v.auto=false;v.profile=Profile.ANIME;v.mode=SkipperHybrid.BALANCED;
                v.selectTable(SpectraLooks.slot(Skipper.IDEAL));
                int[] pixels=src.clone();
                long start=System.nanoTime();
                v.configureNeonScene(pixels,0,0,w,h,tables);
                byte[] raw=v.renderColor(pixels,tables,Studio.PAPER);
                System.err.println(w+" "+j+" "+mask+" "+(System.nanoTime()-start)/1000000);
                out.write(raw);
                for(int n:IdealYellowFeedback.artifacts(src,raw,w,h))out.writeInt(n);
                for(int n:IdealWarmDusk.warmSpots(src,raw))out.writeInt(n);
                for(int c:pixels)out.writeInt(c);
                ProofScore.Prepared ref=new ProofScore.Prepared(src,w,0,0,w,h);
                for(double x:ProofScore.autoMetrics(ref,raw,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,new int[src.length]))
                    out.writeLong(Double.doubleToRawLongBits(x));
                if(w==300)out.write(IdealYellowFeedback.base(src.clone(),ideal));
            }
        }
        out.flush();
        if(seen!=1023)throw new AssertionError("Missing gate coverage "+seen);
    }
}
