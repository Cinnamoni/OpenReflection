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
        // The default overload remains exactly identical to Photo.
        assert Arrays.equals(mask,BinaryInk.raster(source.clone(),0,100,0,false));
        assert Arrays.equals(mask,BinaryInk.raster(source.clone(),0,100,99,false));
        for(int preset=0;preset<3;preset++){
            int previous=-1;
            for(int l=0;l<=255;l++){
                int mapped=BinaryInk.tone(l,preset);
                assert mapped>=previous&&mapped>=0&&mapped<=255;
                if(preset==0)assert mapped==l;
                previous=mapped;
            }
            assert BinaryInk.tone(0,preset)==0&&BinaryInk.tone(255,preset)==255;
            if(preset==1)assert BinaryInk.tone(22,preset)==0&&BinaryInk.tone(232,preset)==255;
            if(preset==2)assert BinaryInk.tone(100,preset)==0&&BinaryInk.tone(182,preset)==255;
            for(int strength:new int[]{0,50,100})for(int choice=0;choice<pigments.length;choice++){
                int[] normal=source.clone(),inverse=source.clone();
                byte[] raw=BinaryInk.raster(normal,choice,strength,preset,false);
                byte[] inv=BinaryInk.raster(inverse,choice,strength,preset,true);
                for(int i=0;i<source.length;i++){
                    int id=Vision.ink(raw,i),flipped=Vision.ink(inv,i),fg=pigments[choice];
                    assert id==1||id==fg;
                    assert flipped==(id==1?fg:1):"inversion is not the exact complement";
                    assert normal[i]==Photo.palette[id]&&inverse[i]==Photo.palette[flipped];
                    if(BinaryInk.tone(Quality.luma(source[i]),preset)==0)assert id==fg;
                    if(BinaryInk.tone(Quality.luma(source[i]),preset)==255)assert id==1;
                    if(strength==0)assert id==(BinaryInk.tone(Quality.luma(source[i]),preset)>=128?1:fg);
                }
            }
        }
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
        System.out.println("Binary profile IDs, five pigments, exact mask tint, deterministic diffusion, tone coverage, three tone presets, exact inversion and Pocket compatibility passed.");
    }
}
