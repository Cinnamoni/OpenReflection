// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
import java.util.Random;
import java.util.concurrent.CancellationException;

final class AutoScoreMemoCheck {
    static int[] source(int w){
        int h=w*4/3;
        int[] pixels=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            // Dark chromatic interiors, real glints, near-neutral steps, ramps and edges.
            pixels[y*w+x]=y<h/3?Ultra.rgb(18+x%26,25+y%32,36+(x+y)%30):
                (x+y)%59<2?0xffffffff:Ultra.rgb((x*255/w+y/5)%256,(y*155/h+x/4)%256,40+(x+y)%170);
        }
        return pixels;
    }
    static byte[] raster(int size,int seed){
        byte[] raw=new byte[size/2];Random rng=new Random(seed);
        for(int i=0;i<raw.length;i++)raw[i]=(byte)(Photo.codes[rng.nextInt(6)]*16+Photo.codes[rng.nextInt(6)]);
        return raw;
    }
    static void equal(double[] expected,double[] actual){
        // No tolerances: every score and diagnostic must stay identical.
        if(!Arrays.equals(expected,actual))throw new AssertionError(Arrays.toString(expected)+" != "+Arrays.toString(actual));
    }
    static void proof(){
        AutoSourceMemo memo=new AutoSourceMemo();
        for(int w:new int[]{150,300,600}){
            int h=w*4/3;
            int[] src=source(w),saved=src.clone(),scratch=new int[src.length];
            byte[] raw=raster(src.length,17),other=raster(src.length,27);
            var first=memo.proof(src,w,0,0,w,h);
            assert first==memo.proof(src,w,-2,-4,w+2,h+4);
            for(int[] crop:new int[][]{{0,0,w,h},{3,7,w-11,h-13},{w/3,h/3,w/3+3,h/3+3}}){
                int l=crop[0],t=crop[1],r=crop[2],b=crop[3];
                var prepared=memo.proof(src,w,l,t,r,b);
                assert prepared==memo.proof(src,w,l,t,r,b);
                for(int k=0;k<4;k++){
                    var scene=PanelFidelity.Scene.values()[k];
                    int[] inks=k%2==0?Studio.PAPER:Photo.palette;
                    byte[] dots=k%2==0?raw:other;
                    equal(ProofScore.autoMetrics(src,dots,inks,w,l,t,r,b,k,3-k,k%2==0,scene),
                        ProofScore.autoMetrics(prepared,dots,inks,k,3-k,k%2==0,scene,scratch));
                }
            }
            assert Arrays.equals(src,saved):"Source changed";
            assert first!=memo.proof(src.clone(),w,0,0,w,h):"Different source reused";
            var before=memo.proof(src,w,0,0,w,h);
            memo.clear();
            assert before!=memo.proof(src,w,0,0,w,h):"Memory trim retained analysis";
        }
    }
    static void artifacts(){
        int w=1200,h=1600;
        int[] src=source(w),saved=src.clone();
        byte[] raw=raster(src.length,37),other=raster(src.length,47);
        AutoSourceMemo memo=new AutoSourceMemo();
        var full=memo.artifacts(src,w,0,0,w,h);
        assert full==memo.artifacts(src,w,-2,-4,w+2,h+4);
        for(int[] crop:new int[][]{{0,0,w,h},{3,7,w-11,h-13},{w/3,h/3,w/3+3,h/3+3}}){
            int l=crop[0],t=crop[1],r=crop[2],b=crop[3];
            var prepared=memo.artifacts(src,w,l,t,r,b);
            assert prepared==memo.artifacts(src,w,l,t,r,b);
            for(byte[] dots:new byte[][]{raw,other})for(int[] inks:new int[][]{Studio.PAPER,Photo.palette}){
                equal(AutoArtifacts.measure(src,dots,inks,w,l,t,r,b),AutoArtifacts.measure(prepared,dots,inks));
            }
        }
        assert Arrays.equals(src,saved):"Source changed";
        assert full!=memo.artifacts(src.clone(),w,0,0,w,h);
        var before=memo.artifacts(src,w,0,0,w,h);
        memo.clear();
        assert before!=memo.artifacts(src,w,0,0,w,h);
    }
    static void cancellation(){
        AutoSourceMemo memo=new AutoSourceMemo();
        int w=150,h=200;
        int[] src=source(w);
        FrameTools.superseded.set(()->true);
        try{
            try{memo.proof(src,w,0,0,w,h);throw new AssertionError("Proof preparation ignored cancellation");}
            catch(CancellationException expected){}
            try{memo.artifacts(src,w,0,0,w,h);throw new AssertionError("Artifact preparation ignored cancellation");}
            catch(CancellationException expected){}
        }finally{FrameTools.superseded.remove();}
        var prepared=memo.proof(src,w,0,0,w,h);
        byte[] raw=raster(src.length,99);
        equal(ProofScore.autoMetrics(src,raw,Studio.PAPER,w,0,0,w,h,0,0,false),
            ProofScore.autoMetrics(prepared,raw,Studio.PAPER,0,0,false,PanelFidelity.Scene.GENERAL,new int[src.length]));
    }
    public static void main(String[] args){
        proof();artifacts();cancellation();
        System.out.println("Auto source memo: exact scores, crop/source invalidation, lamp/palette changes, trim and cancellation passed");
    }
}
