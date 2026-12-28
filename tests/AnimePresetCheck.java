// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Appended catalogue recipe maps to the existing native anime pipeline. */
public final class AnimePresetCheck {
    public static void main(String[] args){
        assert AnimePreset.ID==Look.SKIPPER_REFINED_PROFILE+1;
        assert AnimePreset.NAME.equals("Anime Optimized");
        assert DisplayNames.label(1,AnimePreset.NAME).equals("Anime");
        assert DisplayNames.label(1,"Anime").equals("Anime Classic");
        for(int id=0;id<AnimePreset.ID;id++)
            assert AnimePreset.rendererProfile(id)==id:"old recipe identity changed";
        int[] modes=ExtraDither.colour;
        for(int i=0;i<=modes.length+Serpentine.names.length+11+ExperimentalDither.names.length+NeonGamut.names.length+PastelGamut.names.length;i++){
            Look prior=new Look(),anime=new Look();
            prior.selectEditorProfile(Profile.ANIME.ordinal()+1,i);
            anime.selectEditorProfile(AnimePreset.rendererProfile(AnimePreset.ID),i);
            assert anime.profile==Profile.ANIME;
            assert anime.auto==prior.auto&&anime.mode==prior.mode:"manual dithering changed";
        }
        Look anime=new Look();Look.frameDefault(anime,true);
        anime.selectEditorProfile(AnimePreset.rendererProfile(AnimePreset.ID),modes.length+Serpentine.names.length+9);
        assert !anime.auto&&anime.mode==SkipperHybrid.BALANCED;
        int slot=SpectraLooks.slot(Skipper.REFINED);
        Panel[] panels=new Panel[slot+1];panels[slot]=Skipper.refined();
        anime.selectTable(slot);anime.sat=105;anime.contrast=104;anime.clarity=6;
        anime.finishControls(0,false);
        int w=120,h=160;int[] source=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int r=120+x,g=65+y/2,b=100+x/2;
            source[y*w+x]=(x%37<2)?Ultra.rgb(28,26,38):Ultra.rgb(r,g,b);
        }
        int[] prepared=source.clone();anime.configureNeonScene(source,0,0,w,h,panels);
        CommonPreparation.apply(prepared,anime,w,0,0,w,h,false);
        anime.preparationProfile().prepare(prepared,0,0,w,h,0,anime.clarity);
        byte[] first=anime.renderColor(prepared.clone(),panels,Studio.PAPER);
        byte[] second=anime.renderColor(prepared.clone(),panels,Studio.PAPER);
        assert java.util.Arrays.equals(first,second)&&first.length==source.length/2;
        for(int i=0;i<source.length;i++){
            int ink=Vision.ink(first,i);assert ink>=0&&ink<6;
        }
        System.out.println("Anime recipe ID, legacy identity and all existing dither modes preserved.");
    }
}
