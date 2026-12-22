// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Synthetic, redistributable fixtures; the real illustration regression stays private. */
final class NeutralShadowCheck {
    static final int W=300,H=400;
    static int[] scene(int w,int h,int kind){
        int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int light=36+(x*56/w)+(y%7);
            int c=kind==0?Ultra.rgb(light+4,light+2,light):
                kind==1?Ultra.rgb(light+27,light+10,light-7):
                kind==2?Ultra.rgb(light,light,light):
                Ultra.rgb(light-12,light+1,light+19);
            // Warm surround and brilliant highlight must be retained.
            if(kind==0&&x>=w*3/4)c=Ultra.rgb(189,127,51);
            p[y*w+x]=c;
        }
        p[w*(h/2)+w/2]=0xffffffff;
        return p;
    }
    static byte[] orig(int[] src,int[] pix,int[] target,Panel panel){
        byte[] raw=new byte[src.length/2];
        for(int i=0;i<src.length;i++){
            target[i]=panel.linearCameraTarget(src[i]);
            int n=src[i]==0xffffffff?1:5;
            pix[i]=Photo.palette[n];raw[i/2]|=(byte)(Photo.codes[n]<<((1-i%2)*4));
        }
        return raw;
    }
    static void fallback(Panel panel,int kind,float cool){
        int[] src=scene(W,H,kind),target=new int[src.length],pix=new int[src.length];
        byte[] raw=orig(src,pix,target,panel);
        byte[] before=raw.clone();int[] beforePix=pix.clone();
        assert NeutralShadowRecovery.apply(src,target,pix,raw,W,panel,cool)==0;
        assert Arrays.equals(before,raw)&&Arrays.equals(beforePix,pix):"fallback modified";
    }
    static void check(Panel panel,int w,int h){
        int[] src=scene(w,h,0),target=new int[src.length],pix=new int[src.length];
        byte[] raw=orig(src,pix,target,panel);
        assert NeutralShadowRecovery.apply(src,target,pix,raw,w,panel,0)>.99f:"charcoal not detected";
        double R=0,G=0,B=0,sR=0,sG=0,sB=0;int count=0;
        for(int y=h/8;y<h*7/8;y++)for(int x=w/8;x<w*5/8;x++){
            int i=y*w+x,ink=Vision.ink(raw,i);
            if(src[i]==0xffffffff)continue;
            assert pix[i]==Photo.palette[ink];
            if(Quality.luma(src[i])<62)assert ink!=1:"white in deep charcoal";
            R+=panel.component(ink,0);G+=panel.component(ink,1);B+=panel.component(ink,2);
            sR+=src[i]>>16&255;sG+=src[i]>>8&255;sB+=src[i]&255;count++;
        }
        double hueError=Math.abs(((B-(R+G)*.5)-(sB-(sR+sG)*.5))/count);
        assert hueError<9:"charcoal warm or blue bias "+hueError;
        double luma=(54*R+183*G+19*B)/256/count;
        double sourceLuma=(54*sR+183*sG+19*sB)/256/count;
        assert Math.abs(luma-sourceLuma)<13:"charcoal was crushed "+luma+" vs "+sourceLuma;
        assert Vision.ink(raw,w*(h/2)+w/2)==1:"glint removed";
        assert Vision.ink(raw,w*(h/2)+w-1)==5:"warm surround modified";
        for(int i=0;i<pix.length;i++)assert pix[i]==Photo.palette[Vision.ink(raw,i)];
        System.out.println("Neutral shadow "+w+"px: hue error="+hueError+" luminance="+luma);
    }
    public static void main(String[] args){
        Panel panel=Skipper.table();
        fallback(panel,1,0); // warm chromatic shadow
        fallback(panel,2,0); // exact neutral ramp
        fallback(panel,3,1); // cool night
        fallback(panel,0,1); // cool scene guard has priority
        check(panel,150,200);check(panel,W,H);check(panel,600,800);
        int[] source=scene(W,H,0);
        for(int mode:new int[]{SkipperHybrid.BALANCED,SkipperHybrid.STRONGER,SkipperHybrid.NIGHT_PORTRAIT}){
            int[] p=source.clone(),q=source.clone();
            byte[] a=SkipperHybrid.raster(p,panel,mode,100,Regional.DEFAULT_CUTOFF);
            byte[] b=SkipperHybrid.raster(q,panel,mode,100,Regional.DEFAULT_CUTOFF);
            assert Arrays.equals(a,b)&&Arrays.equals(p,q):"not deterministic";
            for(int i=0;i<p.length;i++)assert p[i]==Photo.palette[Vision.ink(a,i)];
            assert Vision.ink(a,W*(H/2)+W/2)==1;
        }
        System.out.println("Neutral Shadow recovery, fallback, preview scale, and hybrid integration passed");
    }
}
