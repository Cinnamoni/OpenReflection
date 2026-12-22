// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.*;

final class EditorPreviewCheck {
    public static void main(String[] args){
        RasterMemo memo=new RasterMemo(12);
        Object bank=new Object();
        Map<String,Object> first=Map.of("geometry","photoA/fit","Strength",100);
        Map<String,Object> second=Map.of("geometry","photoA/fill","Strength",100);
        Map<String,Object> third=Map.of("geometry","photoB/fit","Strength",100);
        byte[] a={1,2,3,4},b={5,6,7,8},c={9,10,11,12};
        assert memo.find(first,bank)==null;
        memo.save(first,a);memo.save(second,b);
        assert memo.find(first,bank)==a;
        assert memo.find(third,bank)==null;
        memo.save(third,c);
        memo.trim(false);
        assert memo.find(third,bank)==c&&memo.find(first,bank)==null&&memo.find(second,bank)==null;
        memo.trim(true);memo.save(first,a);
        assert memo.find(first,bank)==null;
        memo.restoreBudget();memo.save(first,a);
        assert memo.find(first,bank)==a;
        assert memo.find(first,new Object())==null;

        int w=120,h=160;
        int[] source=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int l=x*255/(w-1);source[y*w+x]=0xff000000|l*0x010101;
        }
        int[] reuse=new int[source.length];
        byte[] packed=new byte[source.length/2];Arrays.fill(packed,(byte)0x11);
        assert Studio.unpack(packed,Photo.palette,reuse)==reuse;
        assert Arrays.equals(reuse,Studio.unpack(packed,Photo.palette));
        for(int amount=-15;amount<=15;amount+=5){
            Panel lut=Panel.dawn().brightness(amount);
            int[] runs=source.clone();Arrays.fill(runs,0,5000,0xff557733);
            int[] expected=runs.clone();
            for(int i=0;i<runs.length;i++)expected[i]=lut.mapped(runs[i]);
            Look.applyTable(runs,lut);assert Arrays.equals(runs,expected);
        }
        Look look=new Look();Look.frameDefault(look,false);
        look.auto=false;look.mode=Look.REGIONAL;look.strength=100;
        assert look.supportsShadowInspection();
        byte[] base=look.renderColor(source.clone(),new Panel[0],Studio.PAPER);
        ShadowInspection.begin(source.length);
        byte[] diagnostic=look.renderColor(source.clone(),new Panel[0],Studio.PAPER);
        byte[] mask=ShadowInspection.end();
        assert ShadowInspection.current()==null;
        assert Arrays.equals(base,diagnostic);
        int dark=0,near=0,light=0;
        for(byte pixel:mask){if((pixel&3)==1)dark++;else if((pixel&3)==2)near++;else if((pixel&3)==3)light++;}
        assert dark>0&&near>0&&light>0&&dark+near+light==source.length;
        int[] display=Studio.unpack(base,Photo.palette),original=display.clone();
        ShadowInspection.overlay(display,mask,w,2,true);
        assert !Arrays.equals(display,original);
        assert display[0]==original[0]&&display[w*h-1]==original[w*h-1];
        assert Arrays.equals(base,diagnostic);
        look.strength=0;assert !look.supportsShadowInspection();
        System.out.println("Cross-crop LRU, calibration invalidation, memory trimming and byte-identical shadow inspection passed");
    }
}
