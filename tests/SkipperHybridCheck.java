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
    static void checkShadowMask(){
        int w=19,h=17;
        int[] grid=new int[w*h];
        java.util.Random rng=new java.util.Random(75);
        for(int i=0;i<grid.length;i++)grid[i]=Ultra.rgb(rng.nextInt(90),rng.nextInt(90),rng.nextInt(90));
        grid[8*w+10]=0xffffffff;
        boolean[] mask=SkipperHybrid.shadowInterior(grid,w);
        int count=0;
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int i=y*w+x;
            boolean wanted=x>=3&&x<w-3&&y>=3&&y<h-3&&Quality.luma(grid[i])<64;
            if(wanted){
                boolean chroma=false;
                for(int dy=-3;dy<=3;dy++)for(int dx=-3;dx<=3;dx++){
                    int c=grid[i+dy*w+dx],r=c>>16&255,g=c>>8&255,b=c&255;
                    wanted &= Quality.luma(c)<81;
                    chroma |= Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b))>2;
                }
                wanted &= chroma;
            }
            assert mask[i]==wanted:"incorrect shadow mask at "+x+","+y;
            if(mask[i])count++;
        }
        assert count>0;
        Arrays.fill(grid,0xff202122);
        for(boolean protectedPixel:SkipperHybrid.shadowInterior(grid,w))assert !protectedPixel:"a neutral fill was protected";
    }
    static void checkShadowPixels(int[] source,byte[] raster,int glint){
        boolean[] protect=SkipperHybrid.shadowInterior(source,W);
        int colours=0,protectedCount=0;
        for(int i=0;i<protect.length;i++)if(protect[i]){
            int ink=Vision.ink(raster,i);
            assert ink!=1:"paper white in a protected shadow";
            protectedCount++;
            if(ink!=0)colours++;
        }
        assert protectedCount>W*H/10&&colours>protectedCount/20:"the shadows were crushed to black";
        assert !protect[glint-1]&&Vision.ink(raster,glint)==1:"the glint was lost";
    }
    public static void main(String[] args){
        checkShadowMask();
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
        int glint=30*W+40;source[glint]=0xffffffff;
        Panel skipper=Skipper.table();int slot=SpectraLooks.slot(Skipper.ID);
        byte[] balanced=render(source,first+1,n+9,skipper,slot);
        byte[] strong=render(source,first+2,n+10,skipper,slot);
        byte[] stock=render(source,first+3,approx,skipper,slot);
        assert Arrays.equals(balanced,render(source,first+1,n+9,skipper,slot));
        assert !Arrays.equals(balanced,strong)&&!Arrays.equals(balanced,stock);
        assert Arrays.equals(stock,render(source,anime,approx,skipper,slot));
        Panel other=Prism.base();
        assert Arrays.equals(render(source,first+1,n+9,other,0),render(source,anime,approx,other,0));
        checkShadowPixels(source,balanced,glint);
        checkShadowPixels(source,strong,glint);
        assert Vision.ink(balanced,10)==0&&Vision.ink(balanced,20)==1;
        assert RegionalMixture.greenScreenAllowance(Ultra.rgb(24,63,70))==0;
        assert RegionalMixture.greenScreenAllowance(Ultra.rgb(18,57,29))==255;
        assert RegionalMixture.greenScreenAllowance(Ultra.rgb(82,168,175))==255;
        System.out.println("Skipper quick profiles, stable IDs, two calibrated hybrids and stock fallback passed");
    }
}
