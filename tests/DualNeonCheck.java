// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class DualNeonCheck {
    static int[] fixture(int w,int variant){
        int h=w*4/3;int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int col=x*4/w;
            p[y*w+x]=col==0&&variant!=1?Ultra.rgb(10,150+y%30,210):
                col==1&&variant!=2?Ultra.rgb(190,12,190+y%30):
                variant==3?Ultra.rgb(180,155,150):Ultra.rgb(22+y%8,20,26);
        }
        return p;
    }
    public static void main(String[] args)throws Exception{
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;
            assert DualNeon.accepts(fixture(w,0),w,0,0,w,h);
            for(int v=1;v<=3;v++)assert !DualNeon.accepts(fixture(w,v),w,0,0,w,h);
            assert !DualNeon.accepts(fixture(w,0),w,w/2,0,w,h);
        }
        int w=300,h=400,slot=SpectraLooks.slot(Skipper.ID);
        Panel[] bank=new Panel[slot+1];bank[slot]=Skipper.table();
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;
        look.selectTable(slot);look.mode=SkipperHybrid.BALANCED;look.finishControls(0,false);
        int[] src=fixture(w,0);src[w*h/2+5]=0xffffffff;src[w*h/2+6]=0xff000000;
        look.configureNeonScene(src,0,0,w,h,bank);
        assert look.neonAdaptiveActive()&&look.preparationProfile()==Profile.STANDARD;
        int[] p=src.clone();byte[] active=look.renderColor(p,bank,Studio.PAPER);
        for(int i=0;i<p.length;i++)assert p[i]==Photo.palette[Vision.ink(active,i)];
        assert Vision.ink(active,w*h/2+5)==1&&Vision.ink(active,w*h/2+6)==0;
        assert Arrays.equals(active,look.renderColor(src.clone(),bank,Studio.PAPER));
        look.tableBrightness=10;
        assert !Arrays.equals(active,look.renderColor(src.clone(),bank,Studio.PAPER));
        look.tableBrightness=0;
        look.mode=NeonGamut.BALANCE;look.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(active,look.renderColor(src.clone(),bank,Studio.PAPER));
        look.mode=SkipperHybrid.STRONGER;look.configureNeonScene(src,0,0,w,h,bank);
        assert !look.neonAdaptiveActive()&&look.preparationProfile()==Profile.ANIME;
        look.mode=SkipperHybrid.BALANCED;look.configureNeonScene(fixture(w,1),0,0,w,h,bank);
        assert !look.neonAdaptiveActive();
        assert !Arrays.equals(active,look.renderColor(src.clone(),bank,Studio.PAPER));
        look.configureNeonScene(src,0,0,w,h,bank);SkipperFallbackMemo memo=new SkipperFallbackMemo();
        assert Arrays.equals(active,memo.render(look,src.clone(),bank,Studio.PAPER));
        look.selectTable(-1);look.configureNeonScene(src,0,0,w,h,bank);assert !look.neonAdaptiveActive();
        System.out.println("Dual Neon scene gate, preview sizes, preparation, exact packing, shared mode and memo passed");
    }
}
