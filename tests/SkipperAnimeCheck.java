// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;
import java.util.Locale;

/** Exercises the application import/colour/Anime/Regional route without bundling a private LUT. */
final class SkipperAnimeCheck {
    static final int[] COLOURS={0xfff1c0ae,0xffd59a85,0xffede0e5,0xffc1adc7,0xff8099bd,
        0xff879fbe,0xffaf8fba,0xff725869,0xff171522,0xfffefefe,0xffb4b4b4,0xffddd2f0};
    static int[] fixture(int w){
        int h=w*4/3;
        int[] pixels=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int col=x*4/w,row=y*3/h;
            int index=row*4+col;
            int c=COLOURS[index],t=index>=8?0:(x%Math.max(1,w/4))*10/(w/4)-5;
            if(x%(w/4)==w/4-1||y%(h/3)==h/3-1)c=0xff14141b;
            if(index==0&&(x% (w/4)==w/9||y%(h/3)==h/10))c=0xff151317;
            pixels[y*w+x]=Ultra.rgb((c>>16&255)+t,(c>>8&255)+t,(c&255)+t);
        }
        return pixels;
    }
    static int inkColour(Panel panel,int ink){
        return Ultra.rgb(panel.component(ink,0),panel.component(ink,1),panel.component(ink,2));
    }
    private static double[] error(int[] target,byte[] raw,Panel panel,int w){
        int h=target.length/w;
        double[] score=new double[2];
        for(int size:new int[]{4,8})for(int y=0;y+size<=h;y+=(size==4?1:4))for(int x=0;x+size<=w;x+=(size==4?1:4)){
            int r=0,g=0,b=0;
            for(int yy=y;yy<y+size;yy++)for(int xx=x;xx<x+size;xx++){
                int i=yy*w+xx,c=target[i],p=inkColour(panel,Vision.ink(raw,i));
                r+=(c>>16&255)-(p>>16&255);g+=(c>>8&255)-(p>>8&255);b+=(c&255)-(p&255);
            }
            double l=(54*r+183*g+19*b)/256.,u=r-g,v=b-g;
            double area=size*size;
            score[0]+=l*l/(area*area);score[1]+=(u*u+v*v)/(area*area);
        }
        return score;
    }

    static void check(Panel panel,int w,int strength,boolean smart){
        int[] src=fixture(w),mapped=src.clone();
        Look.applyTable(mapped,panel);
        int slot=SpectraLooks.slot(35);
        Panel[] tables=new Panel[slot+1];tables[slot]=panel;
        Look look=new Look();
        look.auto=false;look.mode=Look.REGIONAL;look.profile=Profile.ANIME;
        look.strength=strength;look.smartStrength=smart;look.selectTable(slot);
        int[] out=src.clone(),old=mapped.clone();
        byte[] previous=Regional.editor(old,look,false,null);
        byte[] updated=look.renderColor(out,tables,Studio.PAPER);
        assert Arrays.equals(updated,look.renderColor(src.clone(),tables,Studio.PAPER));
        int changed=0;
        int h=src.length/w;
        int[] byPatch=new int[COLOURS.length];
        for(int i=0;i<src.length;i++){
            int x=i%w,y=i/w;
            int n=Vision.ink(updated,i);
            assert out[i]==Photo.palette[n]:"Ink packing mismatch";
            if((src[i]&0xffffff)==0x14141b||Quality.luma(mapped[i])<look.shadowCutoff
                ||Quality.luma(mapped[i])>=232
                ||!RegionalMixture.smooth(mapped,w,h,x,y))
                assert n==Vision.ink(previous,i):"Changed a contour, dark area, or highlight";
            if(n!=Vision.ink(previous,i)){changed++;byPatch[y*3/h*4+x*4/w]++;}
        }
        if(strength<70)assert changed==0:"Low strength behaviour should be unchanged";
        if(strength==100&&!smart)assert changed>0:"No updated interior pixels";
        double[] before=error(mapped,previous,panel,w),after=error(mapped,updated,panel,w);
        if(strength==100&&!smart)assert after[0]<before[0]&&after[1]<before[1]
            :Arrays.toString(before)+" -> "+Arrays.toString(after);
        System.out.printf(Locale.ROOT,"%dx%d strength %d smart %s: %d changed; sampled local luma error %.2f%% lower, chroma error %.2f%% lower%n",
            w,h,strength,smart,changed,100*(1-after[0]/before[0]),100*(1-after[1]/before[1]));
        System.out.println("Changes by colour patch: "+Arrays.toString(byPatch));
    }

    private static void profileShortcut(){
        int mode=ExtraDither.colour.length;
        int nativeCount=Profile.values().length;
        Look old=new Look(),shortcut=new Look();
        old.selectEditorProfile(Profile.ANIME.ordinal()+1,mode);
        shortcut.selectEditorProfile(Look.SKIPPER_ANIME_PROFILE,mode);
        assert Look.SKIPPER_ANIME_PROFILE==nativeCount+4;
        assert shortcut.profile==Profile.ANIME&&!shortcut.auto&&shortcut.mode==Look.REGIONAL;
        for(int id=nativeCount+1;id<nativeCount+4;id++){
            Look earlier=new Look();
            earlier.selectEditorProfile(id,mode);
            assert earlier.profile==Profile.STANDARD;
        }
        int colour=SpectraLooks.slot(Skipper.ID);
        Panel[] tables=new Panel[colour+1];tables[colour]=Skipper.table();
        old.selectTable(colour);shortcut.selectTable(colour);
        int[] src=fixture(120);
        assert Arrays.equals(old.renderColor(src.clone(),tables,Studio.PAPER),
            shortcut.renderColor(src.clone(),tables,Studio.PAPER));
    }

    public static void main(String[] args)throws IOException{
        profileShortcut();
        byte[] lut=args.length==0?Prism.base().exportCameraLut():Files.readAllBytes(Path.of(args[0]));
        Path dir=Files.createTempDirectory("anime-camera");
        try {
            Panel panel=PlusPack.install(dir.toFile(),new ByteArrayInputStream(lut));
            assert panel.hasCameraInkCoordinates();
            assert panel.brightness(2).hasCameraInkCoordinates();
            assert !Prism.base().hasCameraInkCoordinates();
            byte[] generic=lut.clone();Arrays.fill(generic,24,32,(byte)0);
            assert !CameraLut.imported(generic).hasCameraInkCoordinates();
            check(panel,120,100,false);
            check(panel,120,75,true);
            check(panel,120,50,false);
            check(panel,args.length==0?300:1200,100,false);
        } finally {
            try(var files=Files.newDirectoryStream(dir)){for(Path f:files)Files.deleteIfExists(f);}
            Files.deleteIfExists(dir);
        }
    }
}
