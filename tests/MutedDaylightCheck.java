// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class MutedDaylightCheck {
    static int[] fixture(int w,int kind){
        int h=w*4/3;int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int band=x*10/w,delta=y%9;
            int dark=kind==1?Ultra.rgb(72+delta,48+delta,28+delta):Ultra.rgb(28+delta,49+delta,46+delta);
            int sage=Ultra.rgb(115+delta,135+delta,113+delta);
            int bright=kind==2?Ultra.rgb(24+delta,44+delta,66+delta):Ultra.rgb(190+delta,192+delta,182+delta);
            p[y*w+x]=band<3?dark:band<5?sage:band<9?bright:Ultra.rgb(173,123,103);
        }
        return p;
    }
    public static void main(String[] args)throws Exception{
        for(int w:new int[]{120,150,300,600,1200}){
            assert MutedDaylight.matches(fixture(w,0),w);
            assert !MutedDaylight.matches(fixture(w,1),w):"warm basket-like scene activated";
            assert !MutedDaylight.matches(fixture(w,2),w):"dark night scene activated";
        }
        int source=Ultra.rgb(120,145,115),target=Ultra.rgb(82,111,79),out=MutedDaylight.correct(source,target,100);
        assert Quality.luma(out)>Quality.luma(target);
        assert Quality.luma(out)<=Quality.luma(source)+1;
        assert MutedDaylight.correct(source,target,0)==target;
        for(int c:new int[]{0xff000000,0xffffffff,0xff858585,0xffb77e68,0xff00ff00,0xff264348})
            assert MutedDaylight.correct(c,target,100)==target:"non-sage colour changed";
        int w=300,slot=SpectraLooks.slot(Skipper.ID);Panel panel=Skipper.table();
        Panel[] bank=new Panel[slot+1];bank[slot]=panel;
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;
        look.selectTable(slot);look.mode=SkipperHybrid.BALANCED;look.finishControls(0,false);
        int[] src=fixture(w,0),p=src.clone(),legacy=src.clone();
        byte[] expected=look.renderColor(p,bank,Studio.PAPER);
        byte[] previous=SkipperHybrid.raster(legacy,panel,SkipperHybrid.BALANCED,100,Regional.DEFAULT_CUTOFF);
        assert !Arrays.equals(expected,previous):"guard failed to modify qualified scene";
        assert Arrays.equals(expected,look.renderColor(src.clone(),bank,Studio.PAPER));
        for(int i=0;i<p.length;i++)assert p[i]==Photo.palette[Vision.ink(expected,i)];
        SkipperFallbackMemo memo=new SkipperFallbackMemo();
        assert Arrays.equals(expected,memo.render(look,src.clone(),bank,Studio.PAPER));
        for(int mode:new int[]{NeonGamut.BALANCE,PastelGamut.BALANCE}){
            look.mode=mode;
            assert Arrays.equals(expected,look.renderColor(src.clone(),bank,Studio.PAPER));
            assert Arrays.equals(expected,memo.render(look,src.clone(),bank,Studio.PAPER));
        }
        look.mode=SkipperHybrid.BALANCED;
        // A mixed warm scene may now contain locally protected sage, even
        // when MutedDaylight.matches is false. Its warm-only counterpart
        // must still use the exact old shadow path.
        int[] mixed=fixture(w,1),warm=mixed.clone();
        for(int i=0;i<warm.length;i++){
            int band=(i%w)*10/w,delta=(i/w)%9;
            if(band>=3&&band<5)warm[i]=Ultra.rgb(136+delta,112+delta,95+delta);
            if(band>=5&&band<9)warm[i]=Ultra.rgb(190+delta,185+delta,180+delta);
            assert SkipperHybrid.sageLocal(warm[i])==0&&SkipperShadowMix.sageShield(warm[i])==0;
        }
        assert Arrays.equals(look.renderColor(warm.clone(),bank,Studio.PAPER),
            SkipperHybrid.raster(warm.clone(),panel,SkipperHybrid.BALANCED,100,Regional.DEFAULT_CUTOFF));
        assert !Arrays.equals(look.renderColor(mixed.clone(),bank,Studio.PAPER),
            SkipperHybrid.raster(mixed.clone(),panel,SkipperHybrid.BALANCED,100,Regional.DEFAULT_CUTOFF));
        assert SkipperHybrid.sageLocal(Ultra.rgb(120,130,110))>.95f;
        assert SkipperShadowMix.sageShield(Ultra.rgb(120,130,110))>.95f;
        assert SkipperHybrid.sageLocal(0xff00ff00)==0;
        Panel imported=CameraLut.imported(panel.exportCameraLut());
        int imp=SpectraLooks.slot(35);bank[imp]=imported;look.selectTable(imp);
        assert Arrays.equals(look.renderColor(src.clone(),bank,Studio.PAPER),
            SkipperHybrid.raster(src.clone(),imported,SkipperHybrid.BALANCED,100,Regional.DEFAULT_CUTOFF));
        System.out.println("Muted daylight guard, selective tone, legacy warmth, specialist memo and import compatibility passed");
    }
}
