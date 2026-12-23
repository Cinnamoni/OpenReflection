// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class DiffusedLightCheck {
    private static int[] fixture(int w,int kind){
        int h=w*4/3;int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            // A broad, slowly varying cool light beam amid dark charcoal.
            double d=Math.abs(x-w/2.)/(w*.5);
            int l=13+(int)(76*Math.max(0,1-d*2.8)*(1-y/(float)h));
            int c=kind==1?Ultra.rgb(l+12,l,l-5):kind==2?Ultra.rgb(l+115,l+120,l+124):Ultra.rgb(l-3,l+2,l+5);
            if(kind!=3&&y>h*.91&&x>w*.2&&x<w*.8)c=0xfffcfcfc;
            if(kind==0&&y>h*.35&&y<h*.45&&x>w*.42&&x<w*.58)c=Ultra.rgb(127,145,120);
            p[y*w+x]=c;
        }
        return p;
    }
    public static void main(String[] args)throws Exception{
        for(int w:new int[]{120,150,300,600,1200}){
            assert DiffusedLight.matches(fixture(w,0),w,0,0,w,w*4/3);
            for(int kind=1;kind<=3;kind++)
                assert !DiffusedLight.matches(fixture(w,kind),w,0,0,w,w*4/3);
        }
        int w=300,h=400,slot=SpectraLooks.slot(Skipper.ID);
        Panel[] tables=new Panel[slot+1];tables[slot]=Skipper.table();
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;
        look.mode=SkipperHybrid.BALANCED;look.selectTable(slot);look.finishControls(0,false);
        int[] src=fixture(w,0),p=src.clone();
        look.configureNeonScene(src,0,0,w,h,tables);
        assert look.diffusedLightActive()&&look.preparationProfile()==Profile.STANDARD;
        look.preparationProfile().prepare(p,0,0,w,h,0,0);
        byte[] raw=look.renderColor(p,tables,Studio.PAPER);
        for(int i=0;i<p.length;i++)assert p[i]==Photo.palette[Vision.ink(raw,i)];
        int white=0,nonBlack=0;
        for(int y=20;y<100;y++)for(int x=20;x<w-20;x++){
            int i=y*w+x,ink=Vision.ink(raw,i);
            if(ink==1)white++;
            if(ink!=0)nonBlack++;
        }
        assert white==0:"bright paper in dim beam: "+white;
        assert nonBlack>0:"shadow gradient crushed";
        long sum=0;int count=0;
        for(int y=145;y<175;y++)for(int x=130;x<170;x++){
            sum+=Quality.luma(Studio.PAPER[Vision.ink(raw,y*w+x)]);count++;
        }
        assert sum/(float)count>120:"sage midtones remained muddy";
        for(int y=375;y<390;y++)for(int x=90;x<210;x++)
            assert Vision.ink(raw,y*w+x)==1:"white rim was not retained";
        int[] repeat=src.clone();look.preparationProfile().prepare(repeat,0,0,w,h,0,0);
        assert Arrays.equals(raw,look.renderColor(repeat,tables,Studio.PAPER));
        int[] memoInput=src.clone();look.preparationProfile().prepare(memoInput,0,0,w,h,0,0);
        assert Arrays.equals(raw,new SkipperFallbackMemo().render(look,memoInput,tables,Studio.PAPER));
        look.mode=SkipperHybrid.STRONGER;look.configureNeonScene(src,0,0,w,h,tables);
        assert !look.diffusedLightActive()&&look.preparationProfile()==Profile.ANIME;
        look.mode=SkipperHybrid.BALANCED;look.tableBrightness=10;
        look.configureNeonScene(src,0,0,w,h,tables);assert !look.diffusedLightActive();
        look.tableBrightness=0;look.configureNeonScene(fixture(w,1),0,0,w,h,tables);assert !look.diffusedLightActive();
        // Synthetic blue-grey fabric patch: no paper in the dark region,
        // and the cooler lifted midtone keeps its pigment packing.
        int[] cloth=new int[w*h];Arrays.fill(cloth,Ultra.rgb(15,23,26));
        for(int y=100;y<200;y++)for(int x=100;x<200;x++)cloth[y*w+x]=Ultra.rgb(80,104,114);
        int[] px=cloth.clone();
        byte[] ink=SkipperHybrid.raster(px,Panel.mappedTargets(),SkipperHybrid.BALANCED,100,Regional.DEFAULT_CUTOFF);
        DiffusedLight.apply(cloth,px,ink,w,100,false,true);
        for(int i=0;i<px.length;i++)assert px[i]==Photo.palette[Vision.ink(ink,i)];
        for(int y=10;y<80;y++)for(int x=10;x<w-10;x++)assert Vision.ink(ink,y*w+x)!=1;
        System.out.println("Diffused light: scene guards, neutral feather, no shadow paper, deterministic packing and memo passed");
    }
}
