// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class SageSceneCheck {
    private static int[] fixture(int w,int mode){
        int h=w*4/3;int[] p=new int[w*h];
        int[][] palette=new int[5][20];
        for(int d=0;d<5;d++)for(int band=0;band<20;band++){
            int charcoal=Ultra.rgb(20+d,21+d,32+d);
            int warm=Ultra.rgb(30+d,23+d,18+d);
            int sage=Ultra.rgb(124+d,139+d,119+d);
            int pale=Ultra.rgb(177+d,188+d,171+d);
            int white=0xfffcfcfc;
            if(mode==SageScene.AMBER_CHARCOAL)
                palette[d][band]=band<4?Ultra.rgb(175+d,109+d,78+d):band<8?Ultra.rgb(220+d,182+d,161+d):band<13?Ultra.rgb(30+d,27+d,31+d):band<15?Ultra.rgb(98+d,36+d,48+d):band<18?Ultra.rgb(236+d,195+d,142+d):white;
            else if(mode==SageScene.OLIVE_CHARCOAL)
                palette[d][band]=band<4?Ultra.rgb(150+d,147+d,127+d):band<9?Ultra.rgb(31+d,28+d,35+d):band<13?Ultra.rgb(180+d,165+d,184+d):band<17?Ultra.rgb(207+d,168+d,152+d):white;
            else if(mode==SageScene.FIRELIGHT_VIGNETTE)
                palette[d][band]=band<4?Ultra.rgb(186+d,105+d,69+d):band<7?Ultra.rgb(238+d,190+d,112+d):band<11?Ultra.rgb(65+d,125+d,145+d):band<16?Ultra.rgb(37+d,39+d,43+d):white;
            else if(mode==SageScene.LAVENDER_BLOOM)
                palette[d][band]=band<2?Ultra.rgb(39+d,26+d,69+d):band<7?Ultra.rgb(124+d,86+d,184+d):band<13?Ultra.rgb(195+d,169+d,220+d):band<14?Ultra.rgb(162+d,111+d,140+d):band<15?Ultra.rgb(206+d,167+d,145+d):white;
            else if(mode==SageScene.TEAL_STARFIELD)
                palette[d][band]=band<7?Ultra.rgb(18+d,18+d,20+d):band<13?Ultra.rgb(32+d,52+d,61+d):band<17?Ultra.rgb(65+d,145+d,168+d):band<19?Ultra.rgb(40+d,95+d,130+d):white;
            else if(mode==SageScene.SKY_CREW)
                palette[d][band]=band<5?Ultra.rgb(60+d,120+d,190+d):band<8?Ultra.rgb(128+d,92+d,154+d):band<10?Ultra.rgb(204+d,146+d,169+d):band<13?Ultra.rgb(215+d,166+d,135+d):band<17?Ultra.rgb(34+d,57+d,99+d):band<18?Ultra.rgb(35+d,31+d,33+d):white;
            else if(mode==SageScene.WINTER_CRIMSON)
                palette[d][band]=band<7?Ultra.rgb(180+d,83+d,58+d):band<10?Ultra.rgb(205+d,151+d,122+d):band<12?Ultra.rgb(184+d,133+d,165+d):band<18?Ultra.rgb(51+d,43+d,40+d):white;
            else if(mode==SageScene.DUAL_LIGHT_ROOM)
                palette[d][band]=band<2?Ultra.rgb(62+d,132+d,28+d):band<7?Ultra.rgb(211+d,210+d,202+d):band<12?Ultra.rgb(22+d,36+d,76+d):band<15?Ultra.rgb(31+d,30+d,32+d):band<18?Ultra.rgb(157+d,125+d,97+d):band<19?Ultra.rgb(60+d,145+d,205+d):white;
            else if(mode==SageScene.PARCHMENT_ART)
                palette[d][band]=band<9?Ultra.rgb(244,239,214):band<13?Ultra.rgb(163+d,118+d,85+d):band<15?Ultra.rgb(62+d,28+d,37+d):band<17?Ultra.rgb(25+d,32+d,66+d):band<18?Ultra.rgb(65+d,91+d,114+d):white;
            else if(mode==SageScene.FESTIVAL_VIOLET)
                palette[d][band]=band<2?Ultra.rgb(53+d,30+d,70+d):band<4?Ultra.rgb(26+d,50+d,96+d):band<6?Ultra.rgb(76+d,184+d,213+d):band<15?Ultra.rgb(170+d,113+d,196+d):band<18?Ultra.rgb(210+d,169+d,161+d):white;
            else if(mode==SageScene.GOLD_CHARCOAL)
                palette[d][band]=band<4?Ultra.rgb(36+d,32+d,35+d):band<8?Ultra.rgb(77+d,72+d,74+d):band<14?Ultra.rgb(240+d,205+d,165+d):band<17?Ultra.rgb(220+d,180+d,160+d):white;
            else if(mode==SageScene.SPECTRAL_PRISM)
                palette[d][band]=band<4?Ultra.rgb(18+d,28+d,68+d):band<9?Ultra.rgb(60+d,72+d,145+d):band<13?Ultra.rgb(138+d,102+d,170+d):band<17?Ultra.rgb(38+d,92+d,152+d):band<18?Ultra.rgb(208+d,148+d,100+d):white;
            else if(mode==SageScene.DESERT_LIGHT)
                palette[d][band]=band<5?Ultra.rgb(35+d,115+d,175+d):band<11?Ultra.rgb(248+d,215+d,172+d):band<14?Ultra.rgb(165+d,130+d,150+d):band<17?Ultra.rgb(235+d,147+d,75+d):white;
            else if(mode==SageScene.CEL_GREEN_LANDSCAPE)
                palette[d][band]=band<5?Ultra.rgb(45+d,120+d,195+d):band<12?Ultra.rgb(105+d,155+d,25+d):band<16?white:band<18?Ultra.rgb(20+d,95+d,25+d):Ultra.rgb(40+d,100+d,125+d);
            else if(mode==SageScene.MUTED_ARMOUR)
                palette[d][band]=band<8?Ultra.rgb(103+d,91+d,108+d):band<12?Ultra.rgb(110+d,109+d,107+d):band<16?Ultra.rgb(160+d,132+d,119+d):band<18?Ultra.rgb(31+d,45+d,67+d):white;
            else if(mode==SageScene.RAIN_HYDRANGEA)
                palette[d][band]=band<7?Ultra.rgb(55+d,135+d,155+d):band<11?Ultra.rgb(119+d,68+d,190+d):band<15?Ultra.rgb(28+d,42+d,84+d):band<18?Ultra.rgb(206+d,159+d,213+d):white;
            else if(mode==SageScene.SNOW_WATERCOLOR)
                palette[d][band]=band<8?Ultra.rgb(128+d,148+d,173+d):band<15?Ultra.rgb(228+d,226+d,225+d):band<18?Ultra.rgb(217+d,209+d,175+d):band<19?Ultra.rgb(45+d,47+d,49+d):white;
            else if(mode==SageScene.SOLAR_EMBERS)
                palette[d][band]=band<4?Ultra.rgb(217+d,120+d,68+d):band<7?Ultra.rgb(240+d,190+d,76+d):band<11?Ultra.rgb(65+d,36+d,86+d):band<14?Ultra.rgb(43+d,55+d,105+d):band<17?Ultra.rgb(177+d,80+d,117+d):Ultra.rgb(32+d,15+d,47+d);
            else if(mode==SageScene.COOL_SUNRISE)
                palette[d][band]=band<7?Ultra.rgb(115+d,157+d,185+d):band<11?Ultra.rgb(131+d,99+d,130+d):band<14?Ultra.rgb(40+d,53+d,83+d):band<18?white:Ultra.rgb(185+d,140+d,188+d);
            else if(mode==SageScene.WILDFLOWER_FOREST)
                palette[d][band]=band<5?Ultra.rgb(24+d,49+d,39+d):band<15?Ultra.rgb(83+d,119+d,42+d):band<18?Ultra.rgb(126+d,159+d,89+d):white;
            else if(mode==SageScene.BACKLIT_ARMOUR)
                palette[d][band]=band<5?Ultra.rgb(27+d,39+d,63+d):band<8?Ultra.rgb(53+d,48+d,44+d):band<11?Ultra.rgb(127+d,90+d,108+d):band<17?Ultra.rgb(228+d,154+d,91+d):white;
            else if(mode==SageScene.SUNLIT_LIBRARY)
                palette[d][band]=band<6?Ultra.rgb(220+d,134+d,82+d):band<12?Ultra.rgb(66+d,24+d,17+d):band<15?Ultra.rgb(43+d,66+d,123+d):band<18?Ultra.rgb(190+d,151+d,108+d):white;
            else if(mode==SageScene.BLOSSOM_GARDEN)
                palette[d][band]=band<5?Ultra.rgb(240+d,185+d,196+d):band<9?Ultra.rgb(246+d,215+d,118+d):band<11?Ultra.rgb(152+d,200+d,195+d):band<12?Ultra.rgb(117+d,123+d,173+d):band<16?Ultra.rgb(180+d,85+d,78+d):white;
            else if(mode==SageScene.CRIMSON_SPACE)
                palette[d][band]=band<7?Ultra.rgb(20+d,19+d,24+d):band<11?Ultra.rgb(28+d,43+d,61+d):band<15?Ultra.rgb(150+d,46+d,48+d):band<17?Ultra.rgb(220+d,175+d,80+d):band<19?white:Ultra.rgb(48+d,125+d,160+d);
            else if(mode==SageScene.AUTUMN_BLUE)
                palette[d][band]=band<6?Ultra.rgb(242+d,175+d,83+d):band<11?Ultra.rgb(220+d,121+d,47+d):band<18?Ultra.rgb(29+d,70+d,126+d):white;
            else if(mode==SageScene.WARM_FABRIC)
                palette[d][band]=band<5?Ultra.rgb(49+d,42+d,37+d):band<11?sage:band<16?Ultra.rgb(172+d,79+d,60+d):white;
            else if(mode==SageScene.FIRE_DUSK)
                palette[d][band]=band<6?Ultra.rgb(210+d,108+d,53+d):band<8?Ultra.rgb(173+d,51+d,74+d):band<14?Ultra.rgb(54+d,29+d,78+d):band<18?Ultra.rgb(39+d,62+d,136+d):Ultra.rgb(37+d,170+d,220+d);
            else if(mode==SageScene.MINT_FILL)
                palette[d][band]=band<13?Ultra.rgb(155+d,182+d,175+d):band<17?Ultra.rgb(113+d,150+d,145+d):Ultra.rgb(200+d,166+d,150+d);
            else if(mode==SageScene.BLUE_DAYLIGHT)
                palette[d][band]=band<12?Ultra.rgb(50+d,107+d,158+d):band<16?Ultra.rgb(90+d,145+d,195+d):band<19?white:Ultra.rgb(190+d,158+d,146+d);
            else if(mode==SageScene.COASTAL_PORTRAIT)
                palette[d][band]=band<11?Ultra.rgb(130+d,195+d,205+d):band<16?Ultra.rgb(205+d,167+d,151+d):band<19?white:Ultra.rgb(175+d,50+d,45+d);
            else if(mode==SageScene.SUNFLOWER_DAYLIGHT)
                palette[d][band]=band<4?Ultra.rgb(220+d,175+d,50+d):band<7?Ultra.rgb(60+d,100+d,55+d):band<12?Ultra.rgb(205+d,166+d,150+d):band<15?Ultra.rgb(70+d,110+d,170+d):white;
            else if(mode==SageScene.PASTEL_PORTRAIT)
                palette[d][band]=band<7?Ultra.rgb(234+d,193+d,223+d):band<12?Ultra.rgb(210+d,174+d,159+d):band<16?Ultra.rgb(158+d,145+d,204+d):white;
            else if(mode==SageScene.DEEP_OCEAN)
                palette[d][band]=band<7?Ultra.rgb(15+d,32+d,86+d):band<13?Ultra.rgb(39+d,80+d,154+d):band<17?Ultra.rgb(149+d,188+d,208+d):band<18?white:Ultra.rgb(74+d,48+d,99+d);
            else if(mode==SageScene.GOLDEN_CITY)
                palette[d][band]=band<4?Ultra.rgb(200+d,151+d,56+d):band<8?Ultra.rgb(100+d,148+d,183+d):band<12?Ultra.rgb(65+d,60+d,32+d):band<17?Ultra.rgb(46+d,40+d,30+d):Ultra.rgb(165+d,91+d,61+d);
            else if(mode==SageScene.STARLIGHT)
                palette[d][band]=band<6?Ultra.rgb(59+d,43+d,74+d):band<14?Ultra.rgb(33+d,50+d,84+d):band<18?Ultra.rgb(126+d,107+d,149+d):band<19?Ultra.rgb(187+d,110+d,100+d):white;
            else if(mode==SageScene.PASTEL_LANDSCAPE)
                palette[d][band]=band<8?Ultra.rgb(235+d,205+d,229+d):band<13?Ultra.rgb(125+d,157+d,217+d):band<18?Ultra.rgb(143+d,92+d,88+d):white;
            else if(mode==SageScene.NAVY_DUSK)
                palette[d][band]=Ultra.rgb(18+band+d,28+band+d,47+band+d);
            else if(mode==SageScene.ROSE_LIGHT)
                palette[d][band]=band<4?Ultra.rgb(139+d,92+d,92+d):band<8?Ultra.rgb(162+d,132+d,145+d):band<12?Ultra.rgb(158+d,72+d,104+d):band<16?Ultra.rgb(99+d,85+d,135+d):band<18?Ultra.rgb(248-d,190+d,105+d):white;
            else if(mode==SageScene.MIXED_LIGHT)
                palette[d][band]=band<4?warm:band<10?Ultra.rgb(76+d,49+d,29+d):band<12?sage:band<15?Ultra.rgb(17+d,50+d,54+d):band<18?Ultra.rgb(150+d,49+d,38+d):white;
            else if(mode==SageScene.PALE_SAGE)
                palette[d][band]=band<7?pale:band<11?white:band<16?Ultra.rgb(165+d,60+d,75+d):sage;
            else if(mode==SageScene.NONE)
                palette[d][band]=band<13?Ultra.rgb(50+d,34+d,23+d):band<17?sage:white;
            else
                palette[d][band]=band<13?(mode==SageScene.WARM_LIGHT?warm:charcoal):band<16?sage:band<18?white:0xffba9380;
        }
        for(int y=0;y<5;y++)for(int x=0;x<w;x++)p[y*w+x]=palette[y][x*20/w];
        for(int y=5;y<h;y++)System.arraycopy(p,(y%5)*w,p,y*w,w);
        if(mode==SageScene.NAVY_DUSK)p[(h/2)*w+w/2]=0xffc52b21;
        return p;
    }
    private static int[] phaseFixture(int w,int end,int shift,boolean horizontal){
        int h=w*4/3;int[] p=buffer(w*h),ends={240,619,end,1056,1128,1200},
            colors={0xff121c44,0xff3c4891,0xff8a66aa,0xff265c98,0xffd09464,0xfffcfcfc};
        for(int axis=0;axis<(horizontal?h:w);axis++){
            int pos=Math.floorMod(axis-shift,horizontal?h:w)*1200/(horizontal?h:w),k=0;
            while(pos>=ends[k])k++;
            if(horizontal)Arrays.fill(p,axis*w,(axis+1)*w,colors[k]);
            else p[axis]=colors[k];
        }
        if(!horizontal)for(int y=1;y<h;y++)System.arraycopy(p,0,p,y*w,w);
        return p;
    }
    // One JVM per task. Each generator overwrites every pixel before use.
    private static int[] scratch = new int[0];
    private static int[] buffer(int size) {
        if (scratch.length != size) scratch = new int[size];
        return scratch;
    }

    private static int[] sageFamilyFixture(int w,int variation,int phase,boolean horizontal,int negative){
        int h=w*4/3;int[] p=buffer(w*h);
        return SceneFixture.bands(p,w,h,phase,horizontal,(band,d)->{
            // Three distinct luminance and hue families, not a particular composition.
            int sage=Ultra.rgb(105+variation*19+d,120+variation*19+d,113+variation*19+d);
            int cool=Ultra.rgb(100+variation*22+d,117+variation*22+d,121+variation*22+d);
            int navy=Ultra.rgb(25+d,38+d,72+d),skin=Ultra.rgb(207+d,166+d,155+d);
            if(negative==1){sage=Ultra.rgb(100+d,100+d,100+d);cool=Ultra.rgb(160+d,160+d,160+d);}
            if(negative==2){sage=Ultra.rgb(60+d,200+d,80+d);cool=Ultra.rgb(20+d,170+d,160+d);}
            if(negative==3)navy=Ultra.rgb(170+d,180+d,185+d);
            if(negative==4)skin=Ultra.rgb(160+d,160+d,160+d);
            return band<2?sage:band<6?cool:band<12?navy:band<15?skin:band<17?0xfff1f1f1:0xff777777;
        });
    }
    private static void sageFamilyChecks(){
        for(int w:new int[]{120,150,300,600,1200})for(int variation=0;variation<3;variation++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                assert SageHairInk.matches(sageFamilyFixture(w,variation,phase,horizontal,0),w):"sage family positive";
                for(int neg=1;neg<=4;neg++)assert !SageHairInk.matches(sageFamilyFixture(w,variation,phase,horizontal,neg),w):"sage family negative "+neg;
            }
        int w=300,h=w*4/3;int[] s=sageFamilyFixture(w,1,0,false,0),pixels=new int[s.length];byte[] raw=new byte[s.length/2];
        int warm=0;
        for(int i=0;i<s.length;i++){
            int v=SageHairInk.localMask(s[i])>0.99f?((i&1)==0?2:3):0;
            if(v==2||v==3)warm++;
            raw[i/2]|=(byte)(Photo.codes[v]<<((1-i%2)*4));pixels[i]=Photo.palette[v];
        }
        byte[] before=raw.clone();int[] old=pixels.clone();SageHairInk.apply(s,pixels,raw,w,0);
        assert Arrays.equals(raw,before)&&Arrays.equals(pixels,old):"zero strength preserves base";
        SageHairInk.apply(s,pixels,raw,w,100);
        int warmAfter=0;
        for(int i=0;i<s.length;i++){
            int ink=Vision.ink(raw,i);assert pixels[i]==Photo.palette[ink]:"sage packing";
            if(SageHairInk.localMask(s[i])==0){assert ink==Vision.ink(before,i):"unrelated hue changed";}
            if(ink==2||ink==3)warmAfter++;
        }
        assert warm>0&&warmAfter<warm/10:"warm specks remain";
        assert SageHairInk.acceptsScene(SageScene.NONE)&&SageHairInk.acceptsScene(SageScene.MIXED_LIGHT)&&
            SageHairInk.acceptsScene(SageScene.WARM_FABRIC)&&!SageHairInk.acceptsScene(SageScene.CRIMSON_SPACE)&&
            !SageHairInk.acceptsScene(SageScene.CEL_GREEN_LANDSCAPE):"specialised scene protection";
        // The actual Skipper call can opt in; a manual table brightness override
        // or non-anime look must keep its selected mapping rather than replace it.
        Panel table=Skipper.table();
        byte[] disabled=SkipperHybrid.raster(s.clone(),table,SkipperHybrid.BALANCED,100,
            Regional.DEFAULT_CUTOFF,false,true,false,SageScene.NONE,false);
        byte[] enabled=SkipperHybrid.raster(s.clone(),table,SkipperHybrid.BALANCED,100,
            Regional.DEFAULT_CUTOFF,false,true,false,SageScene.NONE,true);
        assert !Arrays.equals(disabled,enabled):"family route not used";
        int slot=SpectraLooks.slot(Skipper.ID);
        Panel[] tables=new Panel[slot+1];tables[slot]=table;
        Look manual=new Look();Look.frameDefault(manual,true);manual.selectTable(slot);
        manual.profile=Profile.ANIME;manual.auto=false;manual.mode=SkipperHybrid.BALANCED;
        manual.strength=100;manual.tableBrightness=10;manual.finishControls(0,false);
        manual.configureNeonScene(s,0,0,w,h,tables);
        assert !manual.sageSceneActive()&&!manual.diffusedLightActive()&&!manual.neonAdaptiveActive();
        byte[] manualExpected=SkipperHybrid.raster(s.clone(),table.brightness(10).prepareForRaster(s.length),
            manual.mode,manual.strength,manual.shadowCutoff,false,true,false,SageScene.NONE,false);
        assert Arrays.equals(manualExpected,manual.renderColor(s.clone(),tables,Studio.PAPER)):"manual brightness ignored";
        assert SageHairInk.localMask(0xff909090)==0&&SageHairInk.localMask(0xff36b941)==0&&
            SageHairInk.localMask(0xffd49e89)==0:"neutral, vivid green and skin masks";
    }
    private static int[] starFamilyFixture(int w,int variation,int phase,boolean horizontal,int negative){
        int h=w*4/3;int[] p=buffer(w*h);int neutral=variation==0?4:variation==1?7:2,cloud=variation==0?15:variation==1?14:15;
        return SceneFixture.bands(p,w,h,phase,horizontal,(band,d)->{
            int black=Ultra.rgb(17+d,18+d,20+d),teal=Ultra.rgb(28+variation*4+d,50+variation*4+d,59+variation*4+d);
            int cyan=Ultra.rgb(60+variation*5+d,145+variation*5+d,155+variation*5+d);
            if(negative==1)cyan=Ultra.rgb(31+d,49+d,70+d);
            if(negative==2)teal=Ultra.rgb(140+d,88+d,62+d);
            return band<neutral?black:band<cloud?teal:band<19?cyan:0xfff5f5f5;
        });
    }
    private static void starFamilyChecks(){
        for(int w:new int[]{120,150,300,600,1200})for(int variation=0;variation<3;variation++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                assert SageScene.classify(starFamilyFixture(w,variation,phase,horizontal,0),w,0,0,w,h)==SageScene.TEAL_STARFIELD:"star family positive "+variation;
                for(int neg=1;neg<=2;neg++)assert SageScene.classify(starFamilyFixture(w,variation,phase,horizontal,neg),w,0,0,w,h)!=SageScene.TEAL_STARFIELD:"star family negative "+neg;
            }
    }
    private static int[] lavenderFamilyFixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;int[] p=buffer(w*h);
        return SceneFixture.bands(p,w,h,phase,horizontal,(band,d)->{
            int deep=Ultra.rgb(35+d,24+d,65+d),mid=Ultra.rgb(112+v*10+d,76+v*12+d,170+v*8+d);
            int pale=Ultra.rgb(191+v*5+d,160+v*9+d,222+v*5+d),rose=Ultra.rgb(160+d,110+d,140+d);
            int skin=Ultra.rgb(206+d,167+d,145+d),light=0xfff8f8f8;
            if(negative==1){mid=Ultra.rgb(190+d,111+d,132+d);pale=Ultra.rgb(221+d,168+d,195+d);}
            if(negative==2){mid=Ultra.rgb(120+d,120+d,120+d);pale=Ultra.rgb(180+d,180+d,180+d);}
            if(negative==3)light=0xff909090;
            if(negative==4)mid=Ultra.rgb(194+d,112+d,61+d);
            if(negative==4)pale=Ultra.rgb(218+d,181+d,125+d);
            return band<2?deep:band<7?mid:band<13?pale:band<14?rose:band<15?skin:light;
        });
    }
    private static void lavenderFamilyChecks(int[] widths,boolean includeTail){
        for(int w:widths)for(int v=0;v<3;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                assert SageScene.classify(lavenderFamilyFixture(w,v,phase,horizontal,0),w,0,0,w,h)==SageScene.LAVENDER_BLOOM:"cool lavender family "+v;
                for(int neg=1;neg<=4;neg++)assert SageScene.classify(lavenderFamilyFixture(w,v,phase,horizontal,neg),w,0,0,w,h)!=SageScene.LAVENDER_BLOOM:"lavender negative "+neg;
            }
        if(!includeTail)return;
        int mapped=0xff7d668e,mid=0xff7651b7;
        int t=SkipperHybrid.lavenderTarget(mid,mapped,100);
        assert (t>>16&255)<(mapped>>16&255)&&(t>>8&255)>(mapped>>8&255)&&(t&255)>(mapped&255):"cool lavender target";
        assert SkipperHybrid.lavenderTarget(mid,mapped,0)==mapped:"zero strength";
        for(int c:new int[]{0xff808080,0xffbe6894,0xff897e60,0xff438344,0xffffffff,0xff000000})
            assert SkipperHybrid.lavenderTarget(c,mapped,100)==mapped:"unrelated midtone or endpoint";
    }
    private static int[] firelightFamilyFixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;int[] p=buffer(w*h);
        return SceneFixture.bands(p,w,h,phase,horizontal,(band,d)->{
            int fire=Ultra.rgb(175+v*12+d,100+v*8+d,67+v*5+d);
            int gold=Ultra.rgb(229+v*6+d,185+v*5+d,104+v*9+d);
            int teal=Ultra.rgb(63+v*9+d,120+v*12+d,142+v*9+d);
            int dark=Ultra.rgb(33+v*5+d,35+v*5+d,39+v*5+d),light=0xfff8f8f8;
            if(negative==1)gold=Ultra.rgb(213+d,207+d,203+d);
            if(negative==2)fire=Ultra.rgb(125+d,125+d,125+d);
            if(negative==3)teal=Ultra.rgb(160+d,156+d,153+d);
            if(negative==4)dark=Ultra.rgb(155+d,153+d,157+d);
            if(negative==5)light=Ultra.rgb(144+d,143+d,146+d);
            return band<4?fire:band<7?gold:band<11?teal:band<16?dark:light;
        });
    }
    private static void firelightFamilyChecks(int[] widths){
        for(int w:widths)for(int v=0;v<3;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                assert SageScene.classify(firelightFamilyFixture(w,v,phase,horizontal,0),w,0,0,w,h)==SageScene.FIRELIGHT_VIGNETTE:"firelight family "+v;
                for(int neg=1;neg<=5;neg++)assert SageScene.classify(firelightFamilyFixture(w,v,phase,horizontal,neg),w,0,0,w,h)!=SageScene.FIRELIGHT_VIGNETTE:"firelight negative "+neg;
            }
    }
    private static int[] oliveCharcoalFixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;int[] p=buffer(w*h);
        return SceneFixture.bands(p,w,h,phase,horizontal,(band,d)->{
            int olive=Ultra.rgb(128+v*19+d,125+v*18+d,107+v*20+d);
            // Keep a substantive genuinely deep neutral band, not an
            // already-covered higher-key pastel portrait.
            int dark=Ultra.rgb(27+v*2+d,25+v*2+d,32+v*2+d);
            int lilac=Ultra.rgb(155+v*13+d,144+v*10+d,159+v*14+d);
            int skin=Ultra.rgb(199+v*9+d,160+v*7+d,145+v*6+d),light=0xfff6f6f6;
            if(negative==1)olive=Ultra.rgb(145+d,145+d,145+d);
            if(negative==2)dark=Ultra.rgb(122+d,120+d,123+d);
            if(negative==3)lilac=Ultra.rgb(178+d,176+d,176+d);
            if(negative==4)skin=Ultra.rgb(173+d,171+d,173+d);
            if(negative==5)dark=Ultra.rgb(75+d,49+d,29+d);
            if(negative==6)light=Ultra.rgb(161+d,160+d,159+d);
            return band<4?olive:band<9?dark:band<13?lilac:band<17?skin:light;
        });
    }
    private static void oliveCharcoalChecks(int[] widths){
        for(int w:widths)for(int v=0;v<3;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                assert SageScene.classify(oliveCharcoalFixture(w,v,phase,horizontal,0),w,0,0,w,h)==SageScene.OLIVE_CHARCOAL:"olive charcoal family "+v;
                for(int neg=1;neg<=6;neg++)
                    assert SageScene.classify(oliveCharcoalFixture(w,v,phase,horizontal,neg),w,0,0,w,h)!=SageScene.OLIVE_CHARCOAL:"olive charcoal negative "+neg;
            }
    }
    private static int[] amberCharcoalFixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;int[] p=buffer(w*h);
        return SceneFixture.bands(p,w,h,phase,horizontal,(band,d)->{
            int hair=Ultra.rgb(165+v*12+d,101+v*8+d,73+v*6+d);
            int skin=Ultra.rgb(217+v*5+d,181+v*5+d,159+v*5+d);
            int dark=Ultra.rgb(30+v*2+d,27+v*2+d,31+v*2+d);
            int wine=Ultra.rgb(91+v*8+d,34+v*4+d,46+v*4+d);
            int gold=Ultra.rgb(234+v*5+d,192+v*6+d,140+v*6+d),light=0xfff8f8f8;
            if(negative==1)hair=Ultra.rgb(124+d,124+d,124+d);
            if(negative==2){hair=Ultra.rgb(134+d,78+d,55+d);skin=Ultra.rgb(170+d,170+d,170+d);gold=Ultra.rgb(205+d,205+d,205+d);}
            if(negative==3)dark=Ultra.rgb(125+d,123+d,126+d);
            if(negative==4){gold=Ultra.rgb(175+d,145+d,110+d);light=Ultra.rgb(170+d,170+d,170+d);skin=Ultra.rgb(175+d,149+d,137+d);}
            if(negative==5)light=Ultra.rgb(60+d,155+d,166+d);
            if(negative==6)light=Ultra.rgb(133+d,140+d,116+d);
            return band<4?hair:band<8?skin:band<13?dark:band<15?wine:band<18?gold:light;
        });
    }
    private static void amberCharcoalChecks(int[] widths,boolean includeTail){
        for(int w:widths)for(int v=0;v<3;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int actual=SageScene.classify(amberCharcoalFixture(w,v,phase,horizontal,0),w,0,0,w,h);
                assert actual==SageScene.AMBER_CHARCOAL:"amber charcoal family "+v+" actual "+actual;
                for(int neg=1;neg<=6;neg++)
                    assert SageScene.classify(amberCharcoalFixture(w,v,phase,horizontal,neg),w,0,0,w,h)!=SageScene.AMBER_CHARCOAL:"amber charcoal negative "+neg;
            }
        if(!includeTail)return;
        int c=0xff662b37;
        assert AmberWineInk.mask(c)>.5f;
        for(int other:new int[]{0xff333333,0xffca9b85,0xff1f5848,0xff335a9c,0xfff3e1e1})
            assert AmberWineInk.mask(other)==0:"wine mask unrelated hue";
        int w=120,h=160;int[] s=new int[w*h],p=new int[w*h];byte[] raw=new byte[s.length/2];
        for(int i=0;i<s.length;i++){s[i]=i%w<w/2?c:0xff888888;int v=i%w<w/2?3:1;raw[i/2]|=(byte)(Photo.codes[v]<<((1-i%2)*4));p[i]=Photo.palette[v];}
        byte[] before=raw.clone();AmberWineInk.apply(s,p,raw,w,0,1);assert java.util.Arrays.equals(before,raw);
        AmberWineInk.apply(s,p,raw,w,100,1);
        int black=0,red=0;
        for(int i=0;i<s.length;i++){
            int ink=Vision.ink(raw,i);assert p[i]==Photo.palette[ink];
            if(i%w>=w/2)assert ink==Vision.ink(before,i):"wine must not alter other pixels";
            else {assert ink!=1; if(ink==0)black++;if(ink==3)red++;}
        }assert black>0&&red>0:"wine must keep both red and dark material";
    }
    private static int[] warmPortraitFixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;int[] p=buffer(w*h);int sageBands=variant==2?1:4,greenBands=variant==2?4:1;
        return SceneFixture.bands(p,w,h,phase,horizontal,(band,d)->{
            int sage=Ultra.rgb(112+variant*17+d,126+variant*17+d,108+variant*17+d);
            int green=Ultra.rgb(24+d,42+d,29+d),skin=Ultra.rgb(205+d,164+d,151+d);
            int black=Ultra.rgb(20+d,20+d,22+d),light=0xfff3f1e8;
            if(negative==1){sage=Ultra.rgb(130+d,130+d,130+d);green=black;}
            if(negative==2){sage=Ultra.rgb(40+d,195+d,60+d);green=Ultra.rgb(13+d,85+d,20+d);}
            if(negative==3)skin=Ultra.rgb(160+d,160+d,160+d);
            if(negative==4)light=Ultra.rgb(165+d,165+d,165+d);
            if(negative==5){sage=Ultra.rgb(105+d,131+d,129+d);green=Ultra.rgb(26+d,42+d,75+d);}
            return band<sageBands?sage:band<sageBands+greenBands?green:band<10?skin:
                band<15?black:band<18?light:0xff878787;
        });
    }
    private static void warmPortraitChecks(){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<3;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                assert SageHairInk.matchesWarm(warmPortraitFixture(w,v,phase,horizontal,0),w):"warm sage family positive "+v;
                for(int neg=1;neg<=5;neg++)assert !SageHairInk.matchesWarm(warmPortraitFixture(w,v,phase,horizontal,neg),w):"warm sage negative "+neg;
            }
        assert WarmSageDarkInk.mask(0xff182a1d)>0.9f;
        assert WarmSageDarkInk.mask(0xff302e30)==0&&WarmSageDarkInk.mask(0xff24335f)==0&&
            WarmSageDarkInk.mask(0xffc8a890)==0&&WarmSageDarkInk.mask(0xff22a644)==0:"unrelated pigments";
        int w=120,h=160;int[] source=new int[w*h],pixels=new int[source.length];byte[] raw=new byte[source.length/2];
        Arrays.fill(source,0xff18251b);Arrays.fill(pixels,Photo.palette[0]);
        for(int i=0;i<source.length;i++)if(i%w>=w/2)source[i]=0xff263d2a;
        for(int i=0;i<source.length;i++)raw[i/2]|=(byte)(Photo.codes[0]<<((1-i%2)*4));
        WarmSageDarkInk.apply(source,pixels,raw,w,100);
        int dark=0,light=0;
        for(int i=0;i<source.length;i++){int ink=Vision.ink(raw,i);assert pixels[i]==Photo.palette[ink]&&ink!=1:"dark mixture packing";
            if(ink==5){if(i%w<w/2)dark++;else light++;}}
        assert light>dark&&dark>0:"preserve shadow relief";
        int corner=source.length-1,glint=w+1;source[glint+1]=0xffffffff;
        for(int i:new int[]{corner,glint}){int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[1]<<shift));pixels[i]=Photo.palette[1];}
        WarmSageDarkInk.guard(source,pixels,raw,w);
        assert Vision.ink(raw,corner)==0&&Vision.ink(raw,glint)==1:"remove isolated edge dot, preserve adjacent true glint";
        int[] s=warmPortraitFixture(w,0,0,false,0);Panel table=Skipper.table();
        byte[] disabled=SkipperHybrid.raster(s.clone(),table,SkipperHybrid.BALANCED,100,Regional.DEFAULT_CUTOFF,false,true,false,SageScene.NONE,false);
        byte[] enabled=SkipperHybrid.raster(s.clone(),table,SkipperHybrid.BALANCED,100,Regional.DEFAULT_CUTOFF,false,true,false,SageScene.NONE,true);
        assert !Arrays.equals(disabled,enabled):"warm palette route not used";
    }
    // Register new independent families here for both standalone and CI runs.
    private interface Task { void run() throws Exception; }
    private enum Group {
        sageFamilyChecks(SageSceneCheck::sageFamilyChecks),
        starFamilyChecks(SageSceneCheck::starFamilyChecks),
        lavenderFamilyChecksSmall(()->lavenderFamilyChecks(new int[]{120,150,300,600},false)),
        lavenderFamilyChecksLarge(()->lavenderFamilyChecks(new int[]{1200},true)),
        firelightFamilyChecksSmall(()->firelightFamilyChecks(new int[]{120,150,300,600})),
        firelightFamilyChecksLarge(()->firelightFamilyChecks(new int[]{1200})),
        oliveCharcoalChecksSmall(()->oliveCharcoalChecks(new int[]{120,150,300,600})),
        oliveCharcoalChecksLarge(()->oliveCharcoalChecks(new int[]{1200})),
        amberCharcoalChecksSmall(()->amberCharcoalChecks(new int[]{120,150,300,600},false)),
        amberCharcoalChecksLarge(()->amberCharcoalChecks(new int[]{1200},true)),
        warmPortraitChecks(SageSceneCheck::warmPortraitChecks),
        sceneClassificationSmall(()->sceneClassificationChecks(new int[]{120,150,300,600})),
        sceneClassificationLarge(()->sceneClassificationChecks(new int[]{1200})),
        sceneRenderChecks(SageSceneCheck::sceneRenderChecks);

        final Task check;
        Group(Task check) { this.check = check; }
    }

    public static void main(String[] args) throws Exception {
        if (args.length == 0) {
            for (Group group : Group.values()) group.check.run();
        } else if (args[0].equals("--list")) {
            for (Group group : Group.values()) System.out.println(group.name());
        } else {
            Group.valueOf(args[0]).check.run();
        }
    }

    private static void sceneClassificationChecks(int[] widths) {
        for(int w:widths)for(boolean horiz:new boolean[]{false,true})
            for(int shift=0;shift<4;shift++)for(int end:new int[]{832,864,900})
                assert SageScene.classify(phaseFixture(w,end,shift,horiz),w,0,0,w,w*4/3)==
                    (end==864?SageScene.SPECTRAL_PRISM:SageScene.NONE):"phase-dependent spectral classification";

        for(int w:widths)for(int mode=0;mode<=SageScene.AMBER_CHARCOAL;mode++)
            assert SageScene.classify(fixture(w,mode),w,0,0,w,w*4/3)==mode:"scene "+mode+" at "+w+" actual "+SageScene.classify(fixture(w,mode),w,0,0,w,w*4/3);
        for(int w:widths){
            int h=w*4/3;int[] p=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int band=x*20/w,d=y%5;
                p[y*w+x]=band<2?Ultra.rgb(49+d,42+d,37+d):
                    band<8?Ultra.rgb(124+d,139+d,119+d):
                    band<12?0xfffcfcfc:Ultra.rgb(172+d,144+d,132+d);
            }
            assert SageScene.classify(p,w,0,0,w,h)==SageScene.WARM_FABRIC:"sunlit fabric at "+w;
        }
    }

    private static void sceneRenderChecks() throws Exception {
        int w=300,h=400,slot=SpectraLooks.slot(Skipper.ID);
        Panel[] tables=new Panel[slot+1];tables[slot]=Skipper.table();
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;
        look.mode=SkipperHybrid.BALANCED;look.selectTable(slot);look.finishControls(0,false);
        SkipperFallbackMemo memo=new SkipperFallbackMemo();
        for(int mode=1;mode<=SageScene.AMBER_CHARCOAL;mode++){
            int[] src=fixture(w,mode),p=src.clone();
            look.configureNeonScene(src,0,0,w,h,tables);
            assert look.sageSceneActive()&&!look.diffusedLightActive();
            assert look.preparationProfile()==((mode==SageScene.PALE_SAGE||mode==SageScene.MIXED_LIGHT||mode==SageScene.ROSE_LIGHT||mode==SageScene.NAVY_DUSK||mode==SageScene.PASTEL_LANDSCAPE||mode==SageScene.STARLIGHT||mode==SageScene.GOLDEN_CITY||mode==SageScene.DEEP_OCEAN||mode>=SageScene.MINT_FILL&&mode!=SageScene.SNOW_WATERCOLOR&&mode!=SageScene.DESERT_LIGHT&&mode!=SageScene.GOLD_CHARCOAL&&mode!=SageScene.FESTIVAL_VIOLET&&mode!=SageScene.PARCHMENT_ART&&mode!=SageScene.SKY_CREW)?Profile.ANIME:Profile.STANDARD);
            look.preparationProfile().prepare(p,0,0,w,h,0,0);
            int[] repeat=p.clone();
            byte[] raw=look.renderColor(p,tables,Studio.PAPER);
            assert Arrays.equals(raw,memo.render(look,repeat,tables,Studio.PAPER));
            for(int i=0;i<p.length;i++)assert p[i]==Photo.palette[Vision.ink(raw,i)];
            if(mode!=SageScene.PALE_SAGE&&mode!=SageScene.ROSE_LIGHT&&mode!=SageScene.PASTEL_LANDSCAPE&&mode!=SageScene.GOLDEN_CITY&&mode!=SageScene.DEEP_OCEAN&&mode<SageScene.MINT_FILL){
                int white=0,nonBlack=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<(w/2);x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink!=0)nonBlack++;
                }
                assert white==0:"paper in dark field "+white;
                assert nonBlack>0:"shadow crushed";
            }
            if(mode==SageScene.DEEP_OCEAN){
                int black=0,blueInk=0,other=0,white=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<w/4;x++){
                    int ink=Vision.ink(raw,y*w+x);
                    if(ink==0)black++;else if(ink==4)blueInk++;else{other++;if(ink==1)white++;}
                }
                assert black>0&&blueInk>0&&white==0&&other*10<black+blueInk:"deep blue projection must preserve tones without competing dots: "+other;
            }
            if(mode==SageScene.WARM_FABRIC){
                int white=0,black=0,other=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<w/5;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;else if(ink==0)black++;else other++;
                }
                assert white==0&&black>0&&other>0:"warm charcoal must retain shadow detail without white specks";
            }
            if(mode==SageScene.CRIMSON_SPACE){
                int white=0,black=0,blue=0;
                for(int y=20;y<h-20;y++)for(int x=w*7/20+4;x<w*11/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==4)blue++;
                }
                assert white==0&&black>0&&blue>0:"crimson-space shadows must retain blue detail and suppress paper";
            }
            if(mode==SageScene.SUNLIT_LIBRARY){
                int white=0,black=0,warm=0;
                for(int y=20;y<h-20;y++)for(int x=w*6/20+4;x<w*12/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==2||ink==3)warm++;
                }
                assert white==0&&black>0&&warm>0:"sunlit wood shadows must keep dark and warm pigments";
            }
            if(mode==SageScene.BACKLIT_ARMOUR){
                int white=0,black=0,blue=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<w*5/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==4)blue++;
                }
                assert white==0&&black>0&&blue>0:"cold armour shadows must retain blue detail without paper";
            }
            if(mode==SageScene.WILDFLOWER_FOREST){
                int white=0,black=0,green=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<w*5/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==5)green++;
                }
                assert white==0&&black>0&&green>0:"forest canopy must retain green detail without paper";
            }
            if(mode==SageScene.COOL_SUNRISE){
                int white=0,black=0,blue=0;
                for(int y=20;y<h-20;y++)for(int x=w*11/20+4;x<w*14/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==4)blue++;
                }
                assert white==0&&black>0&&blue>0:"navy garment must retain shadow detail without paper";
            }
            if(mode==SageScene.SOLAR_EMBERS){
                int white=0,black=0,blue=0;
                for(int y=20;y<h-20;y++)for(int x=w*7/20+4;x<w*11/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==4)blue++;
                }
                assert white==0&&black>0&&blue>0:"solar violet shadows must retain chroma and black without paper";
            }
            if(mode==SageScene.SNOW_WATERCOLOR){
                int white=0,blue=0,black=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<w*8/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==4)blue++;if(ink==0)black++;
                }
                assert white>0&&blue>0:"blue watercolor must keep both paper and pigment";
            }
            if(mode==SageScene.RAIN_HYDRANGEA){
                int white=0,black=0,blue=0;
                for(int y=20;y<h-20;y++)for(int x=w*11/20+4;x<w*15/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==4)blue++;
                }
                assert white==0&&black>0&&blue>0:"rainy navy foliage must preserve blue and black without white specks";
            }
            if(mode==SageScene.MUTED_ARMOUR){
                int white=0,black=0,blue=0;
                for(int y=20;y<h-20;y++)for(int x=w*16/20+4;x<w*18/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==4)blue++;
                }
                assert white==0&&black>0&&blue>0:"muted blue armour shadows must keep detail without paper dots";
            }
            if(mode==SageScene.CEL_GREEN_LANDSCAPE){
                int green=0,yellow=0,white=0;
                for(int y=20;y<h-20;y++)for(int x=w*5/20+4;x<w*12/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==5)green++;if(ink==2)yellow++;if(ink==1)white++;
                }
                assert green>0&&yellow>0&&white==0:"spring-green fields must retain green and yellow pigments without paper specks";
            }
            if(mode==SageScene.DESERT_LIGHT){
                int blue=0,yellow=0,paper=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<w/4-4;x++)if(Vision.ink(raw,y*w+x)==4)blue++;
                for(int y=20;y<h-20;y++)for(int x=w/4+4;x<w*11/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==2)yellow++;if(ink==1)paper++;
                }
                assert blue>0&&yellow>0&&paper>0:"bright sky and sandstone need blue, yellow and paper pigments";
            }
            if(mode==SageScene.SPECTRAL_PRISM){
                int white=0,black=0,blue=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<w*4/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==4)blue++;
                }
                assert white==0&&black>0&&blue>0:"spectral dark-blue shadows must keep blue and black without paper dots";
            }
            if(mode==SageScene.GOLD_CHARCOAL){
                int paper=0,black=0,detail=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<w*8/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)paper++;else if(ink==0)black++;else detail++;
                }
                assert paper==0&&black>0&&detail>0:"charcoal shadows must retain non-white detail";
            }
            if(mode==SageScene.FESTIVAL_VIOLET){
                int paper=0,black=0,blue=0,red=0,cyan=0;
                for(int y=20;y<h-20;y++)for(int x=8;x<w*2/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)paper++;if(ink==0)black++;if(ink==4)blue++;
                }
                for(int y=20;y<h-20;y++)for(int x=w*6/20+4;x<w*15/20-4;x++)if(Vision.ink(raw,y*w+x)==3)red++;
                for(int y=20;y<h-20;y++)for(int x=w*4/20+4;x<w*6/20-4;x++)if(Vision.ink(raw,y*w+x)==5)cyan++;
                assert paper==0&&black>0&&blue>0&&red>0&&cyan>0:"festival violet/cyan fractions must preserve both colors and clean shadows";
            }
            if(mode==SageScene.PARCHMENT_ART){
                int paper=0,yellow=0,foreign=0,shadowWhite=0,black=0;
                for(int y=20;y<h-20;y++)for(int x=20;x<w*9/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)paper++;else if(ink==2)yellow++;else foreign++;
                }
                for(int y=20;y<h-20;y++)for(int x=w*13/20+4;x<w*17/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)shadowWhite++;if(ink==0)black++;
                }
                assert paper>0&&yellow>0&&foreign==0&&shadowWhite==0&&black>0:"ivory paper must retain yellow and paper only; deep colour must retain black without white";
            }
            if(mode==SageScene.DUAL_LIGHT_ROOM){
                int white=0,black=0,blue=0,green=0;
                for(int y=20;y<h-20;y++)for(int x=w*7/20+4;x<w*12/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)white++;if(ink==0)black++;if(ink==4)blue++;
                }
                for(int y=20;y<h-20;y++)for(int x=4;x<w*2/20-4;x++)if(Vision.ink(raw,y*w+x)==5)green++;
                assert white==0&&black>0&&blue>0&&green>0:"two-light room must retain dark navy, green foliage and no shadow paper";
            }
            if(mode==SageScene.WINTER_CRIMSON){
                int paper=0,black=0,red=0;
                for(int y=20;y<h-20;y++)for(int x=w*12/20+4;x<w*18/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)paper++;if(ink==0)black++;
                }
                for(int y=20;y<h-20;y++)for(int x=10;x<w*7/20-4;x++)if(Vision.ink(raw,y*w+x)==3)red++;
                assert paper==0&&black>0&&red>0:"winter crimson must retain red fabric and deep charcoal without white";
            }
            if(mode==SageScene.SKY_CREW){
                int paper=0,black=0,blue=0,sky=0;
                for(int y=20;y<h-20;y++)for(int x=w*13/20+4;x<w*17/20-4;x++){
                    int ink=Vision.ink(raw,y*w+x);if(ink==1)paper++;if(ink==0)black++;if(ink==4)blue++;
                }
                for(int y=20;y<h-20;y++)for(int x=5;x<w*5/20-4;x++)if(Vision.ink(raw,y*w+x)==4)sky++;
                assert paper==0&&black>0&&blue>0&&sky>0:"sky crew must preserve clean navy shadows and blue sky";
            }
            if(mode==SageScene.TEAL_STARFIELD){
                int darkWhite=0,coloured=0,glints=0;
                for(int y=20;y<h-20;y++)for(int x=6;x<w-6;x++){
                    int ink=Vision.ink(raw,y*w+x);
                    if(x<w*7/20-4&&ink==1)darkWhite++;
                    if(x>w*7/20+4&&x<w*13/20-4&&(ink==4||ink==5))coloured++;
                    if(x>w*19/20+4&&ink==1)glints++;
                }
                assert darkWhite==0&&coloured>0&&glints>0:"star family shadow and glint";
            }
            if(mode==SageScene.LAVENDER_BLOOM){
                int darkWhite=0,black=0,blue=0,paper=0;
                for(int y=20;y<h-20;y++)for(int x=6;x<w-6;x++){
                    int ink=Vision.ink(raw,y*w+x);
                    if(x<w/10-4){if(ink==1)darkWhite++;if(ink==0)black++;}
                    if(x>w/10+4&&x<w*7/20-4&&ink==4)blue++;
                    if(x>w*15/20+4&&ink==1)paper++;
                }
                assert darkWhite==0&&black>0&&blue>0&&paper>0:"lavender shadows, violet detail and source white";
            }
            if(mode==SageScene.FIRELIGHT_VIGNETTE){
                int whiteInDark=0,black=0,red=0,gold=0,teal=0;
                for(int y=20;y<h-20;y++)for(int x=6;x<w-6;x++){
                    int ink=Vision.ink(raw,y*w+x);
                    if(x>w*11/20+4&&x<w*16/20-4){if(ink==1)whiteInDark++;if(ink==0)black++;}
                    if(x<w*4/20-4&&ink==3)red++;
                    if(x>w*4/20+4&&x<w*7/20-4&&ink==2)gold++;
                    if(x>w*7/20+4&&x<w*11/20-4&&(ink==4||ink==5))teal++;
                }
                assert whiteInDark==0&&black>0&&red>0&&gold>0&&teal>0:"firelight preserves gold, warm/cool chroma and clean shadows";
            }
            if(mode==SageScene.OLIVE_CHARCOAL){
                int whiteInDark=0,black=0,paper=0,oliveDetail=0;
                for(int y=20;y<h-20;y++)for(int x=6;x<w-6;x++){
                    int ink=Vision.ink(raw,y*w+x);
                    if(x>w*4/20+4&&x<w*9/20-4){if(ink==1)whiteInDark++;if(ink==0)black++;}
                    if(x<w*4/20-4&&ink!=0)oliveDetail++;
                    if(x>w*17/20+4&&ink==1)paper++;
                }
                assert whiteInDark==0&&black>0&&oliveDetail>0&&paper>0:"olive charcoal keeps clean darks and light detail";
            }
            if(mode==SageScene.AMBER_CHARCOAL){
                int deepWhite=0,black=0,wineRed=0;
                for(int y=20;y<h-20;y++)for(int x=6;x<w-6;x++){
                    int ink=Vision.ink(raw,y*w+x);
                    if(x>w*8/20+4&&x<w*13/20-4){if(ink==1)deepWhite++;if(ink==0)black++;}
                    if(x>w*13/20+4&&x<w*15/20-4&&ink==3)wineRed++;
                }
                assert deepWhite==0&&black>0&&wineRed>0:"amber charcoal clean shadows and red fabric detail";
            }
            look.tableBrightness=10;look.configureNeonScene(src,0,0,w,h,tables);assert !look.sageSceneActive();
            look.tableBrightness=0;look.mode=SkipperHybrid.STRONGER;look.configureNeonScene(src,0,0,w,h,tables);assert !look.sageSceneActive();
            look.mode=SkipperHybrid.BALANCED;
        }
        Panel panel=Skipper.table();
        for(int c:new int[]{0xff000000,0xff303030,0xff808080,0xffd12820,0xff20a620,0xff3a71ef,0xffffffff}){
            int mapped=panel.linearCameraTarget(c);
            assert NavyDusk.correct(c,mapped,panel,100,10)==mapped:"unrelated hue changed";
        }
        int c=0xff202e40,mapped=panel.linearCameraTarget(c),corrected=NavyDusk.correct(c,mapped,panel,100,0);
        assert corrected!=mapped&&((corrected&255)-(corrected>>16&255))>((mapped&255)-(mapped>>16&255));
        assert NavyDusk.correct(c,mapped,panel,0,10)==mapped;
        System.out.println("Sage scene guards, warm/charcoal shadows, pale, mixed-light, rose-light, navy-dusk, pastel-landscape violet starlight, golden city, deep-ocean, mint, blue daylight, coastal, sunflower, pastel portrait fiery dusk, autumn/water and warm fabric and crimson-space and blossom garden and sunlit library and backlit armour and wildflower forest and cool sunrise and solar ember and snow watercolor and rainy hydrangea and muted armour and cel green landscape desert light spectral prism, gold charcoal, festival violet, parchment, dual-light room, winter crimson, sky crew, sage portrait, warm sage, teal starfield cool lavender firelight vignette olive charcoal and amber charcoal families; phase-invariant spectral fixtures, memo, packing and override tests passed");
    }
}

