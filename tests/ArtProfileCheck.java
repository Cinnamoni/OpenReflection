// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

public final class ArtProfileCheck {
    public static void main(String[] args) {
        // Existing enum and appended recipe IDs cannot move.
        assert Look.SKIPPER_ANIME_PROFILE==33;
        assert Look.SKIPPER_IDEAL_PROFILE==44;
        assert Look.SKIPPER_REFINED_PROFILE==45;
        assert AnimePreset.ID==46&&PhotosPreset.ID==47&&MonochromePreset.GRAY_PROFILE==48&&MonochromePreset.BIT_PROFILE==49&&ArtPreset.ID==50;
        int official=ExtraDither.colour.length+Serpentine.names.length+8;
        assert Serpentine.fromPicker(ExtraDither.colour,official)==Look.OFFICIAL;
        assert Look.SKIPPER_VIVID_PROFILE==51;
        Look quality=new Look(),vivid=new Look();
        quality.selectEditorProfile(Look.SKIPPER_IDEAL_PROFILE,official);
        vivid.selectEditorProfile(Look.SKIPPER_VIVID_PROFILE,official);
        assert vivid.profile==quality.profile&&vivid.mode==quality.mode&&vivid.officialDither();
        int gallery=Arrays.asList(Pixel.filters).indexOf("Gallery");
        assert gallery==10;
        int w=120,h=160;
        int[] source=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int tone=x*255/(w-1);
            source[y*w+x]=y<h/3?Ultra.rgb(tone,tone,tone):
                y<2*h/3?Ultra.rgb(tone,80+y%50,40+x%20):
                Ultra.rgb(40+y%20,90+x%80,140+y%50);
        }
        source[0]=0xff000000;source[1]=0xffffffff;
        int tonedSlot=SpectraLooks.slot(Skipper.TONED);
        Panel[] tonedBank=new DerivedTableBank(null,null).bank(tonedSlot,false).panels;
        assert tonedBank[tonedSlot]==Skipper.refined();
        assert "Skipper Toned".equals(SpectraLooks.label(tonedSlot,tonedBank));
        Look toned=new Look();Look.frameDefault(toned,true);
        int serpentine=0;
        while(ExtraDither.colour[serpentine]!=1)serpentine++;
        toned.selectEditorProfile(52,serpentine);
        toned.selectTable(tonedSlot);
        toned.strength=100;toned.setEdges(0);toned.adaptiveSharp=0;
        toned.smartStrength=false;toned.finishControls(0,false);
        assert toned.profile==Profile.STANDARD&&!toned.auto&&toned.mode==1;
        int smoothSlot=SpectraLooks.slot(Skipper.SMOOTH);
        Panel[] smoothBank=new DerivedTableBank(null,null).bank(smoothSlot,false).panels;
        assert "Skipper Smooth".equals(SpectraLooks.label(smoothSlot,smoothBank));
        assert smoothBank[smoothSlot]==Skipper.smooth();
        toned.selectEditorProfile(53,serpentine);
        toned.selectTable(smoothSlot);
        int[] warm=source.clone(),smoothPixels=source.clone();
        byte[] reference=Skipper.smooth().raster(warm,100,0);
        assert Arrays.equals(reference,toned.renderColor(smoothPixels,smoothBank,Studio.PAPER));
        assert Arrays.equals(warm,smoothPixels);
        toned.selectEditorProfile(52,serpentine);
        toned.selectTable(tonedSlot);
        int[] expected=source.clone(),preview=source.clone();
        Skipper.refined().raster(expected,100,0);
        byte[] packed=toned.renderColor(preview,tonedBank,Studio.PAPER);
        assert Arrays.equals(preview,Studio.unpack(packed,Photo.palette));
        for(int i=0;i<expected.length;i++){
            int c=expected[i];
            int rgb=source[i];
            int y=(54*(rgb>>16&255)+183*(rgb>>8&255)+19*(rgb&255)+128)>>8;
            assert preview[i]==(c==0xff000000&&y>=32?0xffff0000:c==0xffffffff&&y<=200?0xffffff00:c);
        }
        byte[] all={0x00,0x11,0x01,0x10,0x23,0x56};
        int[] swatches=Studio.unpack(all,Photo.palette);
        int[] grays={31,32,200,201,0,255,0,255,100,100,100,100};
        for(int i=0;i<grays.length;i++)grays[i]=Ultra.rgb(grays[i],grays[i],grays[i]);
        Skipper.tone(swatches,all,Skipper.luminance(grays));
        assert Arrays.equals(all,new byte[]{0x03,0x21,0x01,0x23,0x23,0x56});
        assert Arrays.equals(swatches,Studio.unpack(all,Photo.palette));
        Look art=new Look();Look.frameDefault(art,true);
        art.selectEditorProfile(MonochromePreset.rendererProfile(PhotosPreset.rendererProfile(AnimePreset.rendererProfile(ArtPreset.ID))),MonochromePreset.rendererDither(ArtPreset.ID,official));
        assert art.profile==Profile.STANDARD&&!art.auto&&art.officialDither();
        assert MonochromePreset.finish(ArtPreset.ID,official)==MonochromePreset.NONE;
        art.filter=gallery;art.sat=art.contrast=100;art.bright=art.clarity=0;
        art.sharp=65;art.adaptiveSharp=45;art.setEdges(90);
        art.strength=50;art.smartStrength=true;
        art.finishControls(0,false);
        assert art.strength==100&&!art.smartStrength&&art.dampingOff&&art.sharpeningOff;
        assert art.edges()==0&&art.sharp==0&&art.adaptiveSharp==0;
        int slot=SpectraLooks.slot(Skipper.REFINED);
        Panel table=Skipper.refined();
        Panel[] bank=new Panel[slot+1];bank[slot]=table;art.selectTable(slot);
        int[] prepared=source.clone();
        CommonPreparation.apply(prepared,art,w,0,0,w,h,false);
        assert prepared[0]==0xff060504;
        assert prepared[1]==0xfffef6e5;
        int[] unsharpened=prepared.clone();
        art.preparationProfile().prepare(prepared,0,0,w,h,art.sharp,art.clarity,art.sharpeningCutoff());
        assert Arrays.equals(prepared,unsharpened):"Art must preserve the prepared texture";
        byte[] manual=table.raster(prepared.clone(),100,0);
        byte[] actual=art.renderColor(prepared,bank,Studio.PAPER);
        assert Arrays.equals(manual,actual):"Art must use the selected LUT's exact calibrated serpentine pass";
        assert actual.length==w*h/2;
        assert !Arrays.equals(actual,table.raster(source.clone(),100,0)):"Gallery tone must be visible";
        assert Arrays.equals(prepared,Studio.unpack(actual,Photo.palette));
        System.out.println("Art: stable recipe ID, warm Gallery tone, no sharpening or damping, exact calibrated serpentine output");
    }
}
