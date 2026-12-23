// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class SageSceneCheck {
    private static int[] fixture(int w,int mode){
        int h=w*4/3;int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int band=x*20/w,d=y%5;
            int charcoal=Ultra.rgb(20+d,21+d,32+d);
            int warm=Ultra.rgb(30+d,23+d,18+d);
            int sage=Ultra.rgb(124+d,139+d,119+d);
            int pale=Ultra.rgb(177+d,188+d,171+d);
            int white=0xfffcfcfc;
            if(mode==SageScene.PALE_SAGE)
                p[y*w+x]=band<7?pale:band<11?white:band<16?Ultra.rgb(165+d,60+d,75+d):sage;
            else if(mode==SageScene.NONE)
                p[y*w+x]=band<13?Ultra.rgb(50+d,34+d,23+d):band<17?sage:white;
            else
                p[y*w+x]=band<13?(mode==SageScene.WARM_LIGHT?warm:charcoal):band<16?sage:band<18?white:0xffba9380;
        }
        return p;
    }
    public static void main(String[] args)throws Exception{
        for(int w:new int[]{120,150,300,600,1200})for(int mode=0;mode<=3;mode++)
            assert SageScene.classify(fixture(w,mode),w,0,0,w,w*4/3)==mode:"scene "+mode+" at "+w;
        int w=300,h=400,slot=SpectraLooks.slot(Skipper.ID);
        Panel[] tables=new Panel[slot+1];tables[slot]=Skipper.table();
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;
        look.mode=SkipperHybrid.BALANCED;look.selectTable(slot);look.finishControls(0,false);
        SkipperFallbackMemo memo=new SkipperFallbackMemo();
        for(int mode=1;mode<=3;mode++){
            int[] src=fixture(w,mode),p=src.clone();
            look.configureNeonScene(src,0,0,w,h,tables);
            assert look.sageSceneActive()&&!look.diffusedLightActive();
            assert look.preparationProfile()==(mode==SageScene.PALE_SAGE?Profile.ANIME:Profile.STANDARD);
            look.preparationProfile().prepare(p,0,0,w,h,0,0);
            int[] repeat=p.clone();
            byte[] raw=look.renderColor(p,tables,Studio.PAPER);
            assert Arrays.equals(raw,memo.render(look,repeat,tables,Studio.PAPER));
            for(int i=0;i<p.length;i++)assert p[i]==Photo.palette[Vision.ink(raw,i)];
            if(mode!=SageScene.PALE_SAGE){
                int white=0,nonBlack=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<(w/2);x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink!=0)nonBlack++;
                }
                assert white==0:"paper in dark field "+white;
                assert nonBlack>0:"shadow crushed";
            }
            look.tableBrightness=10;look.configureNeonScene(src,0,0,w,h,tables);assert !look.sageSceneActive();
            look.tableBrightness=0;look.mode=SkipperHybrid.STRONGER;look.configureNeonScene(src,0,0,w,h,tables);assert !look.sageSceneActive();
            look.mode=SkipperHybrid.BALANCED;
        }
        // The crimson pass preserves non-crimson pixels exactly and
        // introduces no illegal ink codes into the selected red fabric.
        int[] reds=fixture(w,SageScene.PALE_SAGE),prior=reds.clone();
        byte[] before=SkipperHybrid.raster(prior,tables[slot],SkipperHybrid.BALANCED,100,Regional.DEFAULT_CUTOFF);
        int[] result=prior.clone();byte[] after=before.clone();
        Crimson.apply(reds,result,after,w,100);
        assert !Arrays.equals(before,after);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int i=y*w+x;
            assert result[i]==Photo.palette[Vision.ink(after,i)];
            if(x<w*11/20||x>=w*16/20)assert Vision.ink(before,i)==Vision.ink(after,i);
        }
        System.out.println("Sage scene guards, warm/charcoal shadows, pale scene, memo, packing and override tests passed");
    }
}
