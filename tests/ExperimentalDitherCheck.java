// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

final class ExperimentalDitherCheck {
    static int[] source(int w,int h){
        int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int r=x*255/(w-1),g=y*255/(h-1),b=(x+y)*255/(w+h-2);
            p[y*w+x]=x<10?0xff000000:x>=w-10?0xffffffff:Ultra.rgb(r,g,b);
        }
        return p;
    }
    static byte[] render(int[] src,int mode,int strength,int slot,Panel panel,boolean mono){
        Look look=new Look();Look.frameDefault(look,true);
        look.profile=mono?Profile.MANGA:Profile.ANIME;
        int[] choices=mono?ExtraDither.mono:ExtraDither.colour;
        int start=choices.length+Serpentine.names.length+(mono?9:11);
        look.selectEditorProfile(look.profile.ordinal()+1,start+mode);
        assert look.mode==ExperimentalDither.FIRST+mode&&!look.auto;
        look.selectTable(slot);look.finishControls(0,false);look.strength=strength;look.smartStrength=false;
        Panel[] bank=new Panel[Math.max(1,slot+1)];if(slot>=0)bank[slot]=panel;
        int[] pixels=src.clone();byte[] packed=look.renderColor(pixels,bank,Studio.PAPER);
        assert packed.length==src.length/2;
        for(int i=0;i<pixels.length;i++){
            int ink=Vision.ink(packed,i);
            assert ink>=0&&ink<6&&(!mono||ink<2);
            assert pixels[i]==Photo.palette[ink];
        }
        return packed;
    }
    public static void main(String[] args){
        int[] src=source(150,200);
        int skipper=SpectraLooks.slot(Skipper.ID);
        Panel p=Skipper.table();
        java.util.HashSet<Integer> distinct=new java.util.HashSet<>();
        for(int i=0;i<ExperimentalDither.names.length;i++){
            byte[] a=render(src,i,100,skipper,p,false);
            assert Arrays.equals(a,render(src,i,100,skipper,p,false));
            distinct.add(Arrays.hashCode(a));
            assert !Arrays.equals(a,render(src,i,40,skipper,p,false));
            render(src,i,100,0,Panel.prism(),false);
            render(src,i,100,-1,null,false);
            render(src,i,100,skipper,p,true);
        }
        assert distinct.size()==ExperimentalDither.names.length:"duplicate experimental methods";
        System.out.println("10 experimental colour and monochrome modes passed picker, determinism, strength and palette checks");
    }
}
