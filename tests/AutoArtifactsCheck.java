// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

final class AutoArtifactsCheck {
    private static final int W=192,H=192;
    static byte[] raster(int[] ink){
        byte[] a=new byte[ink.length/2];
        for(int i=0;i<ink.length;i++)a[i/2]|=(byte)(Photo.codes[ink[i]]<<(4*(1-i%2)));
        return a;
    }
    static double[] measure(int[] source,int[] inks,int left,int top,int right,int bottom){
        return AutoArtifacts.measure(source,raster(inks),Studio.PAPER,W,left,top,right,bottom);
    }
    public static void main(String[] args){
        int[] src=new int[W*H],clean=new int[src.length],speck=new int[src.length];
        Arrays.fill(src,0xff182331);
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int i=y*W+x;
            clean[i]=(x+y)%4==0?4:0;
            speck[i]=x>=96&&y>=96&&x%4==1&&y%4==1?1:clean[i];
        }
        double[] base=measure(src,clean,0,0,W,H),s=measure(src,speck,0,0,W,H);
        assert s[0]>base[0]+.25:"missed localized white specks";
        assert measure(src,speck,0,0,96,H)[0]==0:"counted excluded area";
        for(int y=2;y<H;y+=4)for(int x=2;x<W;x+=4){
            int i=y*W+x;src[i]=0xffffffff;speck[i]=1;
        }
        Arrays.fill(speck,0);
        for(int i=0;i<src.length;i++)if(src[i]==0xffffffff)speck[i]=1;
        assert measure(src,speck,0,0,W,H)[0]==0:"counted real glints";

        Arrays.fill(src,0xff707070);
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int i=y*W+x;clean[i]=x%4==0?1:0;speck[i]=(y/4)%2==0?1:0;
        }
        assert measure(src,speck,0,0,W,H)[1]>measure(src,clean,0,0,W,H)[1]+.35:"missed banding";

        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int i=y*W+x;
            src[i]=(x/12)%2==0?0xff303030:0xffc0c0c0;
            clean[i]=(x/12)%2==0?0:1;speck[i]=0;
        }
        assert measure(src,speck,0,0,W,H)[2]>measure(src,clean,0,0,W,H)[2]+.60:"missed lost line contrast";
        assert measure(src,clean,0,0,24,24)[0]==0;
        System.out.println("Native Auto shadow, edge preservation, banding and detail checks passed");
    }
}
