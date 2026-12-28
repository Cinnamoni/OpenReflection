// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

final class SkipperHybridCheck {
    static final int W=300,H=400;
    static int[] fixture(){
        int[] p=new int[W*H];
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int u=x*22/W, v=y*20/H;
            p[y*W+x]=y>=H/2?Ultra.rgb(140+u,122+v,166+v):x<W/2?Ultra.rgb(20+u,50+v,55+v):Ultra.rgb(32+u,96+v,54+v);
        }
        p[10]=0xff000000;p[20]=0xffffffff;
        return p;
    }
    static byte[] render(int[] source,int recipe,int dither,Panel table,int slot){
        Look look=new Look();Look.frameDefault(look,true);
        look.selectEditorProfile(recipe,dither);
        look.selectTable(slot);
        look.finishControls(0,false);
        assert look.profile==Profile.ANIME&&!look.auto;
        Panel[] bank=new Panel[slot+1];bank[slot]=table;
        int[] pixels=source.clone();
        byte[] raw=look.renderColor(pixels,bank,Studio.PAPER);
        assert raw.length==pixels.length/2;
        for(int i=0;i<pixels.length;i++)assert pixels[i]==Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
    static void checkShadowMask(){
        int w=19,h=17;
        int[] grid=new int[w*h];
        java.util.Random rng=new java.util.Random(75);
        for(int i=0;i<grid.length;i++)grid[i]=Ultra.rgb(rng.nextInt(90),rng.nextInt(90),rng.nextInt(90));
        grid[8*w+10]=0xffffffff;
        boolean[] mask=SkipperHybrid.shadowInterior(grid,w);
        int count=0;
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int i=y*w+x;
            boolean wanted=x>=3&&x<w-3&&y>=3&&y<h-3&&Quality.luma(grid[i])<64;
            if(wanted){
                boolean chroma=false;
                for(int dy=-3;dy<=3;dy++)for(int dx=-3;dx<=3;dx++){
                    int c=grid[i+dy*w+dx],r=c>>16&255,g=c>>8&255,b=c&255;
                    wanted &= Quality.luma(c)<81;
                    chroma |= Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b))>2;
                }
                wanted &= chroma;
            }
            assert mask[i]==wanted:"incorrect shadow mask at "+x+","+y;
            if(mask[i])count++;
        }
        assert count>0;
        Arrays.fill(grid,0xff202122);
        for(boolean protectedPixel:SkipperHybrid.shadowInterior(grid,w))assert !protectedPixel:"a neutral fill was protected";
    }
    static void checkShadowPixels(int[] source,byte[] raster,int glint){
        boolean[] protect=SkipperHybrid.shadowInterior(source,W);
        int colours=0,protectedCount=0;
        for(int i=0;i<protect.length;i++)if(protect[i]){
            int ink=Vision.ink(raster,i);
            assert ink!=1:"paper white in a protected shadow";
            protectedCount++;
            if(ink!=0)colours++;
        }
        assert protectedCount>W*H/10&&colours>protectedCount/20:"the shadows were crushed to black";
        assert !protect[glint-1]&&Vision.ink(raster,glint)==1:"the glint was lost";
    }
    static void checkShadowLift(){
        int w=64,h=48;
        int[] source=new int[w*h],target=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int i=y*w+x,v=(x/4+y/4)%2*5;
            source[i]=x<16?0xff242424:Ultra.rgb(76+v,63+v,42+v);
            target[i]=x<16?0xff1f1f1f:Ultra.rgb(58+v,45+v,24+v);
        }
        int black=15*w+22,glint=15*w+43,gray=24*w+8;
        source[black]=target[black]=0xff000000;
        source[glint]=target[glint]=0xffffffff;
        int[] before=target.clone();
        boolean[] protect=new boolean[source.length];
        SkipperShadowLift.apply(source,target,w,0,protect);
        assert Arrays.equals(target,before);
        SkipperShadowLift.apply(source,target,w,100,protect);
        int open=26*w+30;
        assert Quality.luma(target[open])>Quality.luma(before[open])+3;
        assert protect[open];
        assert target[black]==before[black]&&target[glint]==before[glint]&&target[gray]==before[gray];
        assert !protect[glint]&&!protect[gray];
        int d=(target[open]&255)-(before[open]&255);
        assert d==((target[open]>>8&255)-(before[open]>>8&255));
        assert d==((target[open]>>16&255)-(before[open]>>16&255));
    }
    static void checkShadowMix(Panel panel){
        int w=160,h=100;
        int[] src=new int[w*h],target=new int[src.length],pixels=new int[src.length];
        byte[] raw=new byte[src.length/2];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int i=y*w+x;
            src[i]=x<80?Ultra.rgb(52,58,53):x<120?Ultra.rgb(23,44,90):Ultra.rgb(24,95,38);
            target[i]=panel.linearCameraTarget(src[i]);
            pixels[i]=Photo.palette[4];
            raw[i/2]|=(byte)(Photo.codes[4]<<((1-i%2)*4));
        }
        int glint=40*w+45;
        src[glint]=target[glint]=0xffffffff;
        int shift=(1-glint%2)*4;
        raw[glint/2]=(byte)((raw[glint/2]&~(15<<shift))|(Photo.codes[1]<<shift));
        SkipperShadowMix.apply(src,target,pixels,raw,w,panel);
        int coloured=0;
        for(int y=10;y<h-10;y++)for(int x=15;x<w-15;x++){
            int i=y*w+x,n=Vision.ink(raw,i);
            if(i==glint){assert n==1;continue;}
            if(x<70){
                assert n!=4&&n!=1:"blue or white leaked into a muted shadow";
                if(n!=0)coloured++;
            }
            if(x>=80)assert n==4:"a saturated blue or green region was edited";
        }
        assert coloured>400:"the replacement crushed the shadow to black";
    }
    static int[] scene(int w,int h,boolean cool){
        int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int v=(x+y)%7;
            src[y*w+x]=cool&&x<w*2/3?Ultra.rgb(19+v,42+v,61+v):
                Ultra.rgb(57+v,53+v,46+v);
        }
        return src;
    }
    static void checkGuardedRecovery(Panel panel){
        for(int w:new int[]{150,300,600,1200}){
            int h=w*4/3;
            assert GuardedShadowRecovery.confidence(scene(w,h,false),w)==0;
            assert GuardedShadowRecovery.confidence(scene(w,h,true),w)==1;
        }
        int w=150,h=200;
        int[] warm=scene(w,h,false),mapped=warm.clone(),pixels=new int[w*h];
        for(int i=0;i<warm.length;i++)mapped[i]=panel.linearCameraTarget(warm[i]);
        Arrays.fill(pixels,Photo.palette[4]);
        byte[] raw=new byte[w*h/2];
        Arrays.fill(raw,(byte)(Photo.codes[4]*17));
        byte[] legacy=raw.clone();int[] legacyPixels=pixels.clone();
        SkipperShadowMix.apply(warm,mapped,legacyPixels,legacy,w,panel);
        GuardedShadowRecovery.apply(warm,mapped,pixels,raw,w,panel,0);
        assert Arrays.equals(legacy,raw)&&Arrays.equals(legacyPixels,pixels):"warm recovery changed";
        int[] cool=scene(w,h,true);
        int gray=20*w+20,glint=25*w+25,isolated=40*w+40;
        cool[gray]=0xff373737;cool[glint]=0xffffffff;
        for(int i=0;i<cool.length;i++)mapped[i]=panel.linearCameraTarget(cool[i]);
        Arrays.fill(raw,(byte)(Photo.codes[4]*17));Arrays.fill(pixels,Photo.palette[4]);
        for(int i:new int[]{gray,glint,isolated}){
            int ink=i==gray?0:1,shift=(1-i%2)*4;
            raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[ink]<<shift));
            pixels[i]=Photo.palette[ink];
        }
        GuardedShadowRecovery.apply(cool,mapped,pixels,raw,w,panel,1);
        assert Vision.ink(raw,glint)==1:"true glint removed";
        assert Vision.ink(raw,isolated)!=1:"isolated dark white retained";
        assert Vision.ink(raw,10*w+10)==4:"genuine blue sky recoloured";
        for(int i=0;i<cool.length;i++)assert pixels[i]==Photo.palette[Vision.ink(raw,i)];
        // The optional source-hue correction must not alter the warm fallback.
        int[] skin=new int[w*h],mt=new int[w*h];Arrays.fill(skin,Ultra.rgb(171,123,105));
        Arrays.fill(mt,Ultra.rgb(159,82,70));
        int[] ref=mt.clone();
        GuardedShadowRecovery.correctSkin(skin,mt,w,0,100);
        assert Arrays.equals(mt,ref);
        GuardedShadowRecovery.correctSkin(skin,mt,w,1,100);
        int sample=100*w+75;
        assert Quality.luma(mt[sample])>Quality.luma(ref[sample]);
        assert (mt[sample]>>8&255)>(ref[sample]>>8&255);
    }
    static void checkUnifiedPortrait(Panel panel,int slot){
        int[] source=new int[W*H];
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int v=y%12;
            source[y*W+x]=x<W/2?Ultra.rgb(24+v,43+v,66+v):
                Ultra.rgb(171+v,112+v,91+v);
        }
        assert GuardedShadowRecovery.confidence(source,W)>0.99f;
        assert GuardedShadowRecovery.portraitScene(source,W);
        int[] landscape=scene(W,H,true);
        landscape[W*20+20]=Ultra.rgb(180,135,110);
        assert !GuardedShadowRecovery.portraitScene(landscape,W):"single warm glint triggered portrait";
        assert NeonGamut.confidence(source,W)==0&&PastelGamut.confidence(source,W)==0;
        Panel[] bank=new Panel[slot+1];bank[slot]=panel;
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;
        look.selectTable(slot);look.mode=SkipperHybrid.BALANCED;look.finishControls(0,false);
        byte[] expected=look.renderColor(source.clone(),bank,Studio.PAPER);
        SkipperFallbackMemo memo=new SkipperFallbackMemo();
        assert Arrays.equals(expected,memo.render(look,source.clone(),bank,Studio.PAPER));
        for(int mode:new int[]{SkipperHybrid.NIGHT_PORTRAIT,NeonGamut.BALANCE,PastelGamut.BALANCE}){
            look.mode=mode;
            assert Arrays.equals(expected,look.renderColor(source.clone(),bank,Studio.PAPER)):"portrait fallback diverged";
            assert Arrays.equals(expected,memo.render(look,source.clone(),bank,Studio.PAPER)):"portrait memo diverged";
        }
        look.mode=SkipperHybrid.BALANCED;look.strength=50;
        byte[] weak=look.renderColor(source.clone(),bank,Studio.PAPER);
        look.mode=SkipperHybrid.NIGHT_PORTRAIT;
        assert Arrays.equals(weak,look.renderColor(source.clone(),bank,Studio.PAPER));
        System.out.println("Unified Night Portrait: cool-scene recovery, legacy mode, specialist fallback and memo equivalent");
    }
    public static void main(String[] args){
        checkShadowLift();
        checkShadowMix(Skipper.table());
        checkShadowMask();
        checkGuardedRecovery(Skipper.table());
        checkUnifiedPortrait(Skipper.table(),SpectraLooks.slot(Skipper.ID));
        int n=ExtraDither.colour.length+Serpentine.names.length;
        int first=Look.SKIPPER_ANIME_PROFILE;
        assert Serpentine.fromPicker(ExtraDither.colour,n+8)==Look.OFFICIAL;
        assert Serpentine.fromPicker(ExtraDither.colour,n+9)==SkipperHybrid.BALANCED;
        assert Serpentine.fromPicker(ExtraDither.colour,n+10)==SkipperHybrid.STRONGER;
        int night=n+11+ExperimentalDither.names.length;
        assert Serpentine.fromPicker(ExtraDither.colour,night)==SkipperHybrid.NIGHT_PORTRAIT;
        assert Serpentine.fromPicker(ExtraDither.mono,ExtraDither.mono.length+Serpentine.names.length+9+ExperimentalDither.names.length)==-1;
        assert Serpentine.fromPicker(ExtraDither.mono,ExtraDither.mono.length+Serpentine.names.length+9)==ExperimentalDither.FIRST;
        int approx=0;
        while(ExtraDither.colour[approx]!=PrintDither.APPROX)approx++;
        int anime=Profile.ANIME.ordinal()+1;
        int[] source=fixture();
        int glint=30*W+40;source[glint]=0xffffffff;
        Panel skipper=Skipper.table();int slot=SpectraLooks.slot(Skipper.ID);
        byte[] balanced=render(source,first+1,n+9,skipper,slot);
        byte[] strong=render(source,first+2,n+10,skipper,slot);
        byte[] stock=render(source,first+3,approx,skipper,slot);
        byte[] portrait=render(source,first+4,night,skipper,slot);
        assert Arrays.equals(portrait,balanced):"legacy Night Portrait and Balanced diverged";
        assert Arrays.equals(balanced,render(source,first+1,n+9,skipper,slot));
        assert Look.SKIPPER_IDEAL_PROFILE==first+11&&Look.SKIPPER_REFINED_PROFILE==first+12;
        Panel ideal=Skipper.ideal(),refined=Skipper.refined();
        int idealSlot=SpectraLooks.slot(Skipper.IDEAL),refinedSlot=SpectraLooks.slot(Skipper.REFINED);
        assert Arrays.equals(render(source,Look.SKIPPER_IDEAL_PROFILE,n+9,ideal,idealSlot),
            render(source,first+1,n+9,ideal,idealSlot));
        assert Arrays.equals(render(source,Look.SKIPPER_REFINED_PROFILE,n+9,refined,refinedSlot),
            render(source,first+1,n+9,refined,refinedSlot));
        assert !Arrays.equals(render(source,Look.SKIPPER_IDEAL_PROFILE,n+9,ideal,idealSlot),balanced);
        assert !Arrays.equals(render(source,Look.SKIPPER_REFINED_PROFILE,n+9,refined,refinedSlot),balanced);
        assert !Arrays.equals(balanced,strong)&&!Arrays.equals(balanced,stock);
        assert Arrays.equals(stock,render(source,anime,approx,skipper,slot));
        Panel other=Prism.base();
        assert Arrays.equals(render(source,first+1,n+9,other,0),render(source,anime,approx,other,0));
        assert Arrays.equals(render(source,first+4,night,other,0),render(source,anime,approx,other,0));
        // Explicit dithering must no longer collapse to the same full-strength
        // spectral baseline for either of the two spectral profiles.
        int floyd=0,serpentine=0,atkinson=0,stucki=0,nearest=0,bayer=0;
        int[] choices=ExtraDither.colour;
        for(int i=0;i<choices.length;i++){
            if(choices[i]==0)floyd=i;
            if(choices[i]==1)serpentine=i;
            if(choices[i]==2)atkinson=i;
            if(choices[i]==3)stucki=i;
            if(choices[i]==5)nearest=i;
            if(choices[i]==4)bayer=i;
        }
        for(int recipe:new int[]{Look.SKIPPER_IDEAL_PROFILE,Look.SKIPPER_REFINED_PROFILE}){
            Panel spectral=recipe==Look.SKIPPER_IDEAL_PROFILE?ideal:refined;
            int spectralSlot=recipe==Look.SKIPPER_IDEAL_PROFILE?idealSlot:refinedSlot;
            byte[] alternating=render(source,recipe,serpentine,spectral,spectralSlot);
            assert Arrays.equals(alternating,spectral.raster(source.clone(),100,0));
            assert !Arrays.equals(alternating,render(source,recipe,floyd,spectral,spectralSlot));
            assert !Arrays.equals(alternating,render(source,recipe,atkinson,spectral,spectralSlot));
            assert !Arrays.equals(alternating,render(source,recipe,stucki,spectral,spectralSlot));
            assert Arrays.equals(render(source,recipe,nearest,spectral,spectralSlot),spectral.raster(source.clone(),0,0));
            byte[] ordered=render(source,recipe,bayer,spectral,spectralSlot);
            assert !Arrays.equals(ordered,alternating);
            assert Arrays.equals(ordered,render(source,recipe,bayer,spectral,spectralSlot));
            SpectralManual.Bridge bridge=new SpectralManual.Bridge(spectral);
            for(int ink=0;ink<6;ink++){
                int anchor=Ultra.rgb(spectral.component(ink,0),spectral.component(ink,1),spectral.component(ink,2));
                assert bridge.convert(anchor)==InkModel.rgb[ink]:"Spectral pigment anchor changed";
            }
            Look look=new Look();Look.frameDefault(look,true);look.selectEditorProfile(recipe,serpentine);
            look.selectTable(spectralSlot);look.finishControls(0,false);look.strength=45;
            Panel[] bank=new Panel[spectralSlot+1];bank[spectralSlot]=spectral;
            assert Arrays.equals(look.renderColor(source.clone(),bank,Studio.PAPER),spectral.raster(source.clone(),45,0));
        }
        checkShadowPixels(source,balanced,glint);
        checkShadowPixels(source,strong,glint);
        assert Vision.ink(balanced,10)==0&&Vision.ink(balanced,20)==1;
        assert RegionalMixture.greenScreenAllowance(Ultra.rgb(24,63,70))==0;
        assert RegionalMixture.greenScreenAllowance(Ultra.rgb(18,57,29))==255;
        assert RegionalMixture.greenScreenAllowance(Ultra.rgb(82,168,175))==255;
        System.out.println("Skipper quick profiles, stable IDs, two calibrated hybrids and stock fallback passed");
    }
}
