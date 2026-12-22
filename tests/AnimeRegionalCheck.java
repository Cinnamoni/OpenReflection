// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

final class AnimeRegionalCheck {
    public static void main(String[] args){
        int w=1200;
        int[] src=new int[w*1600];
        for(int i=0;i<src.length;i++){
            int x=i%w;
            src[i]=x==600?0xff202020:x<600?0xffffbaba:0xff9955bb;
        }
        int glint=800*w+600;
        src[glint]=0xfffafafa;
        int[] p=src.clone();
        byte[] raw=Regional.raster(p,100,90,false,true);
        for(int i=0;i<p.length;i++){
            int code=(raw[i/2]>>((1-i%2)*4))&15;
            assert Photo.palette[code>=5?code-1:code]==p[i];
            if(i==glint)assert code==1;
            else if(i%w==600)assert code==0;
            else if(i%w<598)assert code==1||code==3;
            else if(i%w>602)assert code!=2&&code!=6;
        }
        Look look=new Look();
        look.auto=false;look.mode=Look.REGIONAL;look.profile=Profile.ANIME;
        look.strength=96;
        Panel[] tables=OpenInk.tables(null);
        int[] small=new int[120*160];
        for(int i=0;i<small.length;i++)small[i]=src[i*37];
        for(int slot=1;slot<tables.length;slot++){
            if(tables[slot]==null)continue; // Skipper camera path tested in SkipperAnimeCheck
            look.selectTable(slot);
            int[] expected=small.clone();
            Look.applyTable(expected,tables[slot]);
            assert Arrays.equals(look.renderColor(small.clone(),tables,Studio.PAPER),
                slot==SpectraLooks.STANDARD_PLUS
                    ?Regional.calibrated(expected,96,look.edges(),false,true,false,look.shadowCutoff,true)
                    :Regional.raster(expected,96,look.edges(),false,true)):slot;
        }
        System.out.println("Anime cel pigments, contour, highlight, packing and single calibration passed");
    }
}
