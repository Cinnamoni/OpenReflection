// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

final class SkipperHybridCheck {
    static final int W=300,H=400;
    static int[] fixture(){
        int[] p=new int[W*H];
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int u=x*22/W, v=y*20/H;
            p[y*W+x]=y>=H/2?Ultra.rgb(140+u,122+v,166+v):x<W/2?Ultra.rgb(20+u,50+v,55+v):Ultra.rgb(32+u,96+v,54+v);
        }
        p[10]=0xff000000;p[20]=0xffffffff;
        return p;
    }
    static byte[] render(int[] source,int recipe,int dither,Panel table,int slot){
        Look look=new Look();Look.frameDefault(look,true);
        look.selectEditorProfile(recipe,dither);
        look.selectTable(slot);
        look.finishControls(0,false);
        assert look.profile==Profile.ANIME&&!look.auto;
        Panel[] bank=new Panel[slot+1];bank[slot]=table;
        int[] pixels=source.clone();
        byte[] raw=look.renderColor(pixels,bank,Studio.PAPER);
        assert raw.length==pixels.length/2;
        for(int i=0;i<pixels.length;i++)assert pixels[i]==Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
    public static void main(String[] args){
        int n=ExtraDither.colour.length+Serpentine.names.length;
        int first=Look.SKIPPER_ANIME_PROFILE;
        assert Serpentine.fromPicker(ExtraDither.colour,n+8)==Look.OFFICIAL;
        assert Serpentine.fromPicker(ExtraDither.colour,n+9)==SkipperHybrid.BALANCED;
        assert Serpentine.fromPicker(ExtraDither.colour,n+10)==SkipperHybrid.STRONGER;
        assert Serpentine.fromPicker(ExtraDither.mono,ExtraDither.mono.length+Serpentine.names.length+9)==-1;
        int approx=0;
        while(ExtraDither.colour[approx]!=PrintDither.APPROX)approx++;
        int anime=Profile.ANIME.ordinal()+1;
        int[] source=fixture();
        Panel skipper=Skipper.table();int slot=SpectraLooks.slot(Skipper.ID);
        byte[] balanced=render(source,first+1,n+9,skipper,slot);
        byte[] strong=render(source,first+2,n+10,skipper,slot);
        byte[] stock=render(source,first+3,approx,skipper,slot);
        assert Arrays.equals(balanced,render(source,first+1,n+9,skipper,slot));
        assert !Arrays.equals(balanced,strong)&&!Arrays.equals(balanced,stock);
        assert Arrays.equals(stock,render(source,anime,approx,skipper,slot));
        Panel other=Prism.base();
        assert Arrays.equals(render(source,first+1,n+9,other,0),render(source,anime,approx,other,0));
        assert Vision.ink(balanced,10)==0&&Vision.ink(balanced,20)==1;
        assert RegionalMixture.greenScreenAllowance(Ultra.rgb(24,63,70))==0;
        assert RegionalMixture.greenScreenAllowance(Ultra.rgb(18,57,29))==255;
        assert RegionalMixture.greenScreenAllowance(Ultra.rgb(82,168,175))==255;
        System.out.println("Skipper quick profiles, stable IDs, two calibrated hybrids and stock fallback passed");
    }
}
