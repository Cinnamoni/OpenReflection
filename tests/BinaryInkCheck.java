// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

public final class BinaryInkCheck {
    static final int W=120,H=160;
    private static int[] ramp(){
        int[] source=new int[W*H];
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int l=x*255/(W-1);
            source[y*W+x]=Ultra.rgb(l,l,l);
        }
        return source;
    }

    public static void main(String[] args){
        assert MonochromePreset.GRAY_PROFILE==PhotosPreset.ID+1;
        assert MonochromePreset.BIT_PROFILE==MonochromePreset.GRAY_PROFILE+1;
        for(int i=0;i<MonochromePreset.GRAY_PROFILE;i++)assert MonochromePreset.rendererProfile(i)==i;
        for(int profile:new int[]{0,Profile.MANGA.ordinal()+1,MonochromePreset.GRAY_PROFILE,MonochromePreset.BIT_PROFILE}){
            int[] choices=MonochromePreset.choices(profile);
            int first=MonochromePreset.firstFinish(choices);
            assert Serpentine.fromPicker(choices,first-1)>=0;
            assert Serpentine.fromPicker(choices,first)==-1;
            assert MonochromePreset.finish(profile,first-1)==MonochromePreset.NONE;
            assert MonochromePreset.finish(profile,first)==MonochromePreset.GRAY;
            assert MonochromePreset.finish(profile,first+1)==MonochromePreset.COLOUR;
            assert Serpentine.fromPicker(choices,MonochromePreset.rendererDither(profile,first))==5;
        }
        int[] source=ramp();
        byte[] mask=BinaryInk.raster(source.clone(),0,100);
        assert Arrays.equals(mask,BinaryInk.raster(source.clone(),0,100));
        int[] pigments={0,3,2,5,4};
        for(int choice=0;choice<pigments.length;choice++){
            int[] p=source.clone();int ink=pigments[choice];
            byte[] raw=BinaryInk.raster(p,choice,100);
            assert raw.length==p.length/2;
            for(int i=0;i<p.length;i++){
                int id=Vision.ink(raw,i);
                assert id==1||id==ink;
                assert (id==1)==(Vision.ink(mask,i)==1):"tint changed the binary mask";
                assert p[i]==Photo.palette[id]:"preview and packed ink disagree";
                if(i%W==0)assert id==ink:"black endpoint contaminated";
                if(i%W==W-1)assert id==1:"white endpoint contaminated";
            }
        }
        for(int l=0;l<=255;l+=15){
            int[] flat=new int[W*H];Arrays.fill(flat,Ultra.rgb(l,l,l));
            byte[] raw=BinaryInk.raster(flat,0,100);int count=0;
            for(int i=0;i<flat.length;i++)if(Vision.ink(raw,i)==1)count++;
            assert Math.abs(count/(double)flat.length-l/255.)<.018:"flat tone coverage drift at "+l;
        }
        byte[] threshold=BinaryInk.raster(source.clone(),2,0);
        for(int i=0;i<source.length;i++)
            assert Vision.ink(threshold,i)==(Quality.luma(source[i])>=128?1:2);
        // Retro Pocket receives exactly the same masks and bytes at default
        // black; selecting a physical ink changes only its dark pixels.
        int[] retro=source.clone();byte[] pocket=ExtraDither.pocket(retro,100),original=pocket.clone();
        assert BinaryInk.tintPocket(retro,pocket,0)==pocket&&Arrays.equals(original,pocket);
        byte[] tinted=BinaryInk.tintPocket(retro,pocket.clone(),3);
        for(int i=0;i<retro.length;i++){
            assert Vision.ink(tinted,i)==(Vision.ink(original,i)==1?1:5);
            assert retro[i]==Photo.palette[Vision.ink(tinted,i)];
        }
        assert BinaryInk.ink(-1)==0&&BinaryInk.ink(99)==0;
        System.out.println("Binary profile IDs, five pigments, exact mask tint, deterministic diffusion, tone coverage, threshold and Pocket compatibility passed.");
    }
}
