// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
final class PreviewMemoCheck {
    static int[] reference(int[] src,Look v,boolean guard){
        int[] p=src.clone();int w=FrameTools.width(p),h=p.length/w;
        for(int i=0;i<p.length;i++){
            int filtered=Pixel.filter(Studio.correct(p[i],v.wr,v.wg,v.wb,v.lightCurve),v.filter);
            p[i]=Colour.tune(Render.adjust(filtered,guard?Silk.saturation(filtered,v.sat):v.sat,v.contrast,v.bright),v.bands);
            if(v.mixer!=null)p[i]=HueMixer.apply(p[i],v.mixer);
        }
        Paper.tone(p,v,Studio.PAPER);if(guard)Silk.smooth(p,w,0,0,w,h,false);return p;
    }
    static void memoryLifecycle(){
        PreviewCache cache=new PreviewCache(1920000,2,false);
        assert !cache.keepPrepared;
        int size=1200*1600;
        int[] source=new int[size];source[0]=0xff123456;
        cache.update("first",source);
        int[] work=cache.copy(source);
        assert work!=source&&work[0]==source[0];
        assert cache.work(size)==work;
        Object bank=new Object();Map<String,String> key=Map.of("geometry","first");
        byte[] raw=new byte[size/2];
        cache.memo.find(key,bank);cache.memo.save(key,raw);
        cache.releaseScratch();
        assert cache.pixels==source&&cache.work(size)!=work;
        cache.discardBuffers();
        assert cache.geometry==null&&cache.pixels==null&&cache.preparedKey==null&&cache.prepared==null;
        assert cache.memo.find(key,bank)==raw:"A trim may retain its packed raster";
        cache.update("second",new int[120*160]);
        cache.prepared=cache.pixels.clone();cache.preparedKey="prepared";
        cache.forgetSource();
        assert cache.pixels==null&&cache.prepared==null&&cache.geometry==null;
        assert cache.memo.find(key,bank)==null:"Old source rasters persisted";
        assert new PreviewCache().keepPrepared:"Option lanes must keep the prepared proof";
    }
    public static void main(String[] args){
        memoryLifecycle();
        Object bank=new Object();RasterMemo m=new RasterMemo(2880000,128);
        for(int j=0;j<63;j++){assert m.find(Map.of("dither",j),bank)==null;m.save(Map.of("dither",j),new byte[9600]);}
        for(int j=0;j<63;j++)assert m.find(Map.of("dither",j),bank)!=null;
        assert m.find(Map.of("dither",1),new Object())==null;
        int[] source=new int[120*160];Random r=new Random(27);for(int i=0;i<source.length;i++)source[i]=r.nextInt()|0xff000000;
        Look l=new Look();Look.frameDefault(l,true);l.sat=120;l.bright=2;l.contrast=107;l.range=5;l.ev=1;l.curve=6;l.bands[2]=3;
        for(boolean guard:new boolean[]{false,true}){
            int[] output=source.clone();CommonPreparation.apply(output,l,120,0,0,120,160,guard);
            assert Arrays.equals(output,reference(source,l,guard));
            CommonPrepMemo cache=new CommonPrepMemo();String key=CommonPreparation.key(l,guard);cache.save(key,output);
            output[0]^=0xffffff;assert !Arrays.equals(output,cache.find(key));
            l.profile=Profile.PEOPLE;assert key.equals(CommonPreparation.key(l,guard));
            assert !key.equals(CommonPreparation.key(l,!guard));
            l.sat++;assert !key.equals(CommonPreparation.key(l,guard));l.sat--;
            cache.clear();assert cache.find(key)==null;
        }
        Panel skipper=Skipper.table();int slot=SpectraLooks.slot(Skipper.ID);Panel[] panels=new Panel[slot+1];panels[slot]=skipper;
        SkipperFallbackMemo fallback=new SkipperFallbackMemo();
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;
        look.selectTable(slot);look.finishControls(0,false);look.smartStrength=false;look.strength=100;
        int[] ordinary=new int[120*160];for(int i=0;i<ordinary.length;i++)ordinary[i]=Ultra.rgb(70+i%27,45+i%7,25+i%9);
        for(int mode:new int[]{106,119,120,121,122,123,124}){
            look.mode=mode;int[] x=ordinary.clone(),y=ordinary.clone();
            byte[] before=look.renderColor(x,panels,Studio.PAPER),after=fallback.render(look,y,panels,Studio.PAPER);
            assert Arrays.equals(before,after)&&Arrays.equals(x,y);
            after[0]^=0x11; // caller cannot poison the memo
        }
        look.mode=119;look.tableBrightness=5;
        int[] x=ordinary.clone(),y=ordinary.clone();
        assert Arrays.equals(look.renderColor(x,panels,Studio.PAPER),fallback.render(look,y,panels,Studio.PAPER));
        assert Arrays.equals(x,y);
        look.tableBrightness=0;
        int[] neon=new int[120*160];for(int i=0;i<neon.length;i++)neon[i]=Ultra.rgb(175+i%40,8+i%12,160+i%60);
        x=neon.clone();y=neon.clone();
        assert NeonGamut.confidence(neon,120)>0;
        assert Arrays.equals(look.renderColor(x,panels,Studio.PAPER),fallback.render(look,y,panels,Studio.PAPER));
        assert Arrays.equals(x,y);fallback.clear();
        System.out.println("63 picker thumbnails retained; preparation prefix exact and independently invalidated");
    }
}
