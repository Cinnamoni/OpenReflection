// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Ideal and camera profiles use different coordinate bases. */
final class IdealToneCheck {
    private static int[] fixture(int w,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        return SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(band<8){r=110;g=75;b=170;}
            else if(band<11){r=35;g=65;b=170;}
            else if(band<14){r=190;g=130;b=90;}
            else if(band<17){r=225;g=215;b=235;}
            else{r=30;g=25;b=45;}
            if(negative==1&&band<11){r=60;g=140;b=65;}
            if(negative==2&&band>=11&&band<14){r=100;g=90;b=145;}
            if(negative==3&&band>=14&&band<17){r=100;g=95;b=135;}
            if(negative==4&&band<11){r=25;g=22;b=42;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    private static Look look(int slot,int mode){
        Look q=new Look();Look.frameDefault(q,true);
        q.profile=Profile.ANIME;q.auto=false;q.mode=mode;
        q.selectTable(slot);q.finishControls(0,false);return q;
    }
    private static int[] cyanFixture(int w,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        return SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(band<12){r=35;g=118+3*band;b=117+2*band;}
            else if(band<16){r=55;g=230;b=224;}
            else {r=18;g=49;b=64;}
            if(negative==1&&band<16){r=45;g=150;b=35;}
            if(negative==2&&band>=12&&band<16){r=25;g=48;b=75;}
            if(negative==3&&band<16){r=100;g=230;b=228;}
            if(negative==4&&band<12){r=g=b=115;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    private static void checkDarkVioletNeutral(){
        for(int w:new int[]{120,300,600,1200})for(boolean vertical:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,vertical,(band,d)->{
                if(band<5)return Ultra.rgb(48+d,38+d,63+d);
                if(band<12)return Ultra.rgb(213+d,211+d,215+d);
                return Ultra.rgb(108+d,99+d,90+d);
            });
            assert IdealNeutralPigment.darkVioletScene(src,w,h):"muted violet fixture";
            for(int i=0;i<src.length;i++)if(IdealNeutralPigment.darkVioletMask(src[i])>.1f)src[i]=0xff353535;
            assert !IdealNeutralPigment.darkVioletScene(src,w,h):"neutral negative";
        }
        assert IdealNeutralPigment.darkVioletMask(0xff30263f)>0;
        assert IdealNeutralPigment.darkVioletMask(0xff6c635a)==0;
        assert IdealNeutralPigment.dullBrownMask(0xff6c635a)>0;
        assert IdealNeutralPigment.dullBrownMask(0xff30263f)==0;
        assert IdealNeutralPigment.violetResidual(150,0)==150;
        assert IdealNeutralPigment.violetResidual(150,1)<=100;
        assert IdealNeutralPigment.violetResidual(-150,1)>=-100;
    }
    private static void checkCoolLantern(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<9)return Ultra.rgb(65+d,105+d,150+d);
                if(band<16)return Ultra.rgb(221+d,225+d,239+d);
                return Ultra.rgb(211+d,185+d,162+d);
            });
            assert IdealLight.acceptsCoolLantern(src,w,h):"smooth blue/warm family";
            for(int i=0;i<src.length;i++)if(IdealLight.coolLanternMask(src[i])>.1f)src[i]=0xff888888;
            assert !IdealLight.acceptsCoolLantern(src,w,h):"no blue negative";
        }
        assert IdealLight.warmGlintMask(0xffe0e0e0)==0;
        assert IdealLight.warmGlintMask(0xffffffbf)>0;
        assert IdealLight.coolLanternMask(0xff4778bb)>0;
        assert IdealLight.coolLanternMask(0xffe1c7b4)==0;
    }
    private static void checkFormalRoseViolet(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<5)return Ultra.rgb(200+d,160+d,183+d);
                if(band<8)return Ultra.rgb(140+d,113+d,162+d);
                if(band<18)return Ultra.rgb(230+d,228+d,231+d);
                return Ultra.rgb(110+d,104+d,100+d);
            });
            assert IdealBrightMixed.acceptsFormalViolet(src,w,h):"balanced rose violet";
            for(int i=0;i<src.length;i++)if(Quality.luma(src[i])>185)src[i]=0xffc078a0;
            assert !IdealBrightMixed.acceptsFormalViolet(src,w,h):"monochromatic rose negative";
        }
        assert IdealBrightMixed.formalVioletMask(0xff8c71a2)>0;
        assert IdealBrightMixed.formalRoseMask(0xffc8a0b7)>0;
        assert IdealBrightMixed.formalRoseMask(0xffc8b7a0)==0;
    }
    private static void checkBlueDusk(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<8)return Ultra.rgb(20+d,45+d,125+d);
                if(band<16)return Ultra.rgb(40+d,100+d,205+d);
                if(band<18)return Ultra.rgb(130+d,70+d,175+d);
                if(band==18)return Ultra.rgb(250+d,210+d,75+d);
                return Ultra.rgb(180+d,90+d,165+d);
            });
            assert IdealLight.acceptsBlueDusk(src,w,h):"mid-key blue twilight";
            for(int i=0;i<src.length;i++)if(IdealLight.duskBlueMask(src[i])>.1f)src[i]=0xff305f68;
            assert !IdealLight.acceptsBlueDusk(src,w,h):"cyan negative";
        }
        assert IdealLight.duskBlueMask(0xff142d7d)>0;
        assert IdealLight.duskBlueMask(0xffe4b943)==0;
        assert IdealLight.duskVioletMask(0xff9646a5)>0;
        assert IdealLight.duskVioletMask(0xff142d7d)==0;
    }
    private static void checkEveningBlue(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<10)return Ultra.rgb(74+d,132+d,185+d);
                if(band<12)return Ultra.rgb(130+d,170+d,210+d);
                if(band<16)return Ultra.rgb(160+d,151+d,167+d);
                if(band<19)return Ultra.rgb(220+d,217+d,218+d);
                return Ultra.rgb(30+d,32+d,34+d);
            });
            assert IdealLight.acceptsEveningBlue(src,w,h):"smooth mixed blue/cyan";
            int[] neg=src.clone();Arrays.fill(neg,0xff2656e0);
            assert !IdealLight.acceptsEveningBlue(neg,w,h):"saturated blue without mixed light";
            Arrays.fill(neg,0xff779f34);assert !IdealLight.acceptsEveningBlue(neg,w,h):"green negative";
        }
        Panel ideal=Skipper.ideal();int[][] pal=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        int c=0xfff5ee99,t=ideal.mapped(IdealLight.target(c));
        assert IdealLight.eveningGlintTarget(t,c,pal,.8f)!=t;
        assert IdealLight.warmGlintMask(0xff8aadcf)==0;
        assert IdealLight.warmGlintMask(0xfff5ee99)>0;
    }
    private static void checkFestivalRoseGold(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<2)return Ultra.rgb(45+d,42+d,49+d);
                if(band<5)return Ultra.rgb(210+d,210+d,210+d);
                if(band<8)return Ultra.rgb(230+d,170+d,85+d);
                if(band<15)return Ultra.rgb(195+d,100+d,140+d);
                if(band<18)return Ultra.rgb(225+d,195+d,180+d);
                return Ultra.rgb(150+d,130+d,145+d);
            });
            assert IdealGold.acceptsFestivalRoseGold(src,w,h):"mixed rose gold and charcoal";
            Arrays.fill(src,0xffcc537a);assert !IdealGold.acceptsFestivalRoseGold(src,w,h):"rose-only negative";
            Arrays.fill(src,0xffd9b754);assert !IdealGold.acceptsFestivalRoseGold(src,w,h):"gold-only negative";
            Arrays.fill(src,0xff4d758d);assert !IdealGold.acceptsFestivalRoseGold(src,w,h):"cool-only negative";
        }
    }
    private static void checkGoldenJade(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<2)return Ultra.rgb(25+d,40+d,80+d);
                if(band<5)return Ultra.rgb(40+d,150+d,105+d);
                if(band<7)return Ultra.rgb(40+d,145+d,160+d);
                if(band<12)return Ultra.rgb(230+d,165+d,72+d);
                return Ultra.rgb(237+d,210+d,125+d);
            });
            assert IdealGold.acceptsGoldenJade(src,w,h):"gold jade and navy";
            Arrays.fill(src,0xffe6c974);assert !IdealGold.acceptsGoldenJade(src,w,h):"gold-only negative";
            Arrays.fill(src,0xff247fb0);assert !IdealGold.acceptsGoldenJade(src,w,h):"blue-only negative";
            Arrays.fill(src,0xff70aa43);assert !IdealGold.acceptsGoldenJade(src,w,h):"green-only negative";
        }
    }
    private static void checkVioletSunset(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<4)return Ultra.rgb(55+d,25+d,95+d);
                if(band<9)return Ultra.rgb(120+d,70+d,175+d);
                if(band<14)return Ultra.rgb(200+d,85+d,145+d);
                if(band<17)return Ultra.rgb(239+d,205+d,95+d);
                return Ultra.rgb(226+d,170+d,210+d);
            });
            assert IdealTone.acceptsVioletSunset(src,w,h):"mixed violet rose and gold";
            Arrays.fill(src,0xff4b88be);assert !IdealTone.acceptsVioletSunset(src,w,h):"cyan negative";
            Arrays.fill(src,0xffd3d3d3);assert !IdealTone.acceptsVioletSunset(src,w,h):"neutral negative";
        }
        assert IdealTone.sunsetPurpleMask(0xff7846af)>0;
        assert IdealTone.sunsetPinkMask(0xffc85591)>0;
        assert IdealTone.sunsetGoldMask(0xffefcd5f)>0;
        assert IdealTone.sunsetPurpleMask(0xffefcd5f)==0;
    }

    private static void checkRubyPortrait(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<1)return Ultra.rgb(40+d,33+d,35+d);
                if(band<7)return Ultra.rgb(185+d,65+d,80+d);
                if(band<9)return Ultra.rgb(210+d,185+d,173+d);
                if(band<17)return Ultra.rgb(222+d,217+d,219+d);
                if(band<19)return Ultra.rgb(195+d,128+d,145+d);
                return Ultra.rgb(202+d,170+d,112+d);
            });
            assert IdealBrightMixed.acceptsRubyPortrait(src,w,h):"bright mixed ruby and rose";
            Arrays.fill(src,0xffd87c34);assert !IdealBrightMixed.acceptsRubyPortrait(src,w,h):"gold negative";
            Arrays.fill(src,0xffdddcdc);assert !IdealBrightMixed.acceptsRubyPortrait(src,w,h):"neutral negative";
        }
        assert IdealBrightMixed.rubyScarletMask(0xffb94050)>0;
        assert IdealBrightMixed.rubyScarletMask(0xff8e6264)==0;
        assert IdealBrightMixed.rubyBlushMask(0xffeaa5ad)>0;
        assert IdealBrightMixed.rubyBlushMask(0xff3075b0)==0;
    }

    private static void checkStellarCyan(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<5)return Ultra.rgb(5+d,18+d,52+d);
                if(band<13)return Ultra.rgb(12+d,54+d,91+d);
                if(band<19)return Ultra.rgb(18+d,95+d,132+d);
                return Ultra.rgb(155+d,190+d,205+d);
            });
            assert IdealWaterShadowInk.acceptsStellarCyan(src,w,h):"deep cyan with sparse luminous highlights";
            Arrays.fill(src,0xff29469a);assert !IdealWaterShadowInk.acceptsStellarCyan(src,w,h):"predominantly blue negative";
            Arrays.fill(src,0xffb7e6ed);assert !IdealWaterShadowInk.acceptsStellarCyan(src,w,h):"high key negative";
            Arrays.fill(src,0xff111828);assert IdealWaterShadowInk.broadHighlightMix(src,w,h)==0;
            Arrays.fill(src,0xffd9e5e8);assert IdealWaterShadowInk.broadHighlightMix(src,w,h)==1;
        }
        assert IdealWaterShadowInk.stellarMask(0xff154d91)>0;
        assert IdealWaterShadowInk.stellarMask(0xff359b24)==0;
        assert IdealWaterShadowInk.stellarMask(0xff020406)==0;
    }

    private static void checkNeutralStone(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<3)return Ultra.rgb(27+d,30+d,31+d);
                if(band<6)return Ultra.rgb(48+d,51+d,48+d);
                if(band<12)return Ultra.rgb(95+d,100+d,89+d);
                if(band<16)return Ultra.rgb(153+d,150+d,146+d);
                return Ultra.rgb(211+d,216+d,208+d);
            });
            assert IdealShadow.acceptsWhiteGuard(src,w,0,0,w,h):"neutral shadow guard";
            assert IdealShadow.acceptsNeutralStone(src,w,h):"neutral textured tones";
            Arrays.fill(src,0xff394c99);assert !IdealShadow.acceptsNeutralStone(src,w,h):"blue negative";
            Arrays.fill(src,0xffd8d8d8);assert !IdealShadow.acceptsNeutralStone(src,w,h):"high-key negative";
        }
        assert IdealShadow.neutralStoneMask(0xff1d2020)==0;
        assert IdealShadow.neutralStoneMask(0xfffdfdfd)==0;
        assert IdealShadow.neutralStoneMask(0xff235ca2)==0;
        int c=0xff72766c;Panel ideal=Skipper.ideal();int[][] pal=new int[6][3];
        for(int i=0;i<6;i++)for(int k=0;k<3;k++)pal[i][k]=ideal.component(i,k);
        int t=ideal.mapped(IdealLight.target(c));
        assert IdealShadow.neutralStoneTarget(t,c,pal,IdealShadow.neutralStoneMask(c))!=t;
    }

    private static void checkStormMix(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<4)return Ultra.rgb(24+d,45+d,79+d);
                if(band<10)return Ultra.rgb(78+d,123+d,169+d);
                if(band<13)return Ultra.rgb(112+d,140+d,149+d);
                if(band<17)return Ultra.rgb(143+d,146+d,139+d);
                if(band<18)return Ultra.rgb(205+d,211+d,215+d);
                if(band<19)return Ultra.rgb(49+d,54+d,60+d);
                return Ultra.rgb(135+d,97+d,74+d);
            });
            assert IdealLight.acceptsStormMix(src,w,h):"dim mixed cyan and neutral";
            Arrays.fill(src,0xff2257df);assert !IdealLight.acceptsStormMix(src,w,h):"saturated blue negative";
            Arrays.fill(src,0xff838383);assert !IdealLight.acceptsStormMix(src,w,h):"gray negative";
        }
        assert IdealLight.stormSageMask(0xff91948b)>0;
        assert IdealLight.stormSageMask(0xff4f8cb9)==0;
        assert IdealLight.stormSageMask(0xff1f201e)==0;
        Panel ideal=Skipper.ideal();int[][] pal=new int[6][3];for(int i=0;i<6;i++)for(int k=0;k<3;k++)pal[i][k]=ideal.component(i,k);
        int c=0xff91948b,t=ideal.mapped(IdealLight.target(c));assert IdealLight.stormSageTarget(t,c,pal,IdealLight.stormSageMask(c))!=t;
    }
    private static void checkRainLight(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<2)return Ultra.rgb(48+d,53+d,58+d);
                if(band<7)return Ultra.rgb(90+d,116+d,124+d);
                if(band<9)return Ultra.rgb(77+d,98+d,128+d);
                if(band<13)return Ultra.rgb(166+d,143+d,132+d);
                if(band<16)return Ultra.rgb(160+d,110+d,80+d);
                if(band<19)return Ultra.rgb(231+d,205+d,165+d);
                return Ultra.rgb(143+d,140+d,136+d);
            });
            assert IdealLight.acceptsRainLight(src,w,h):"smooth mixed warm/cool material";
            for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<115)src[i]=0xffe0e0e0;
            assert !IdealLight.acceptsRainLight(src,w,h):"high-key negative";
        }
        assert IdealLight.rainBlueMask(0xff486888)>0;
        assert IdealLight.rainBlueMask(0xffa88e70)==0;
        assert IdealLight.rainWarmMask(0xffc4a68b)>0;
        assert IdealLight.rainWarmMask(0xff405078)==0;
    }
    private static void checkMixedSnow(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<4)return Ultra.rgb(46+d,54+d,66+d);
                if(band<7)return Ultra.rgb(57+d,77+d,94+d);
                if(band<10)return Ultra.rgb(60+d,63+d,67+d);
                if(band<15)return Ultra.rgb(124+d,80+d,75+d);
                if(band<18)return Ultra.rgb(106+d,95+d,91+d);
                if(band==18)return Ultra.rgb(214+d,214+d,214+d);
                return Ultra.rgb(83+d,90+d,106+d);
            });
            assert IdealLight.acceptsMixedSnow(src,w,h):"shallow mixed warm/cool light";
            for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<115)src[i]=0xffe0e0e0;
            assert !IdealLight.acceptsMixedSnow(src,w,h):"high-key negative";
        }
        assert IdealLight.mixedSnowBlueMask(0xff405070)>0;
        assert IdealLight.mixedSnowBlueMask(0xff946754)==0;
        assert IdealLight.mixedSnowBlueMask(0xff242424)==0;
    }
    private static void checkSnowDusk(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<2)return Ultra.rgb(19+d,23+d,38+d);
                if(band<4)return Ultra.rgb(30+d,40+d,75+d);
                if(band<6)return Ultra.rgb(170+d,205+d,239+d);
                if(band<12)return Ultra.rgb(84+d,118+d,165+d);
                return Ultra.rgb(100+d,106+d,137+d);
            });
            assert IdealLight.acceptsSnowDusk(src,w,h):"muted blue twilight";
            for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<95)src[i]=0xffe0e0e0;
            assert !IdealLight.acceptsSnowDusk(src,w,h):"high-key negative";
        }
        assert IdealLight.snowDuskMask(0xff405080)>0;
        assert IdealLight.snowDuskMask(0xffeabc50)==0;
        assert IdealLight.snowDuskMask(0xff08080f)==0;
        assert IdealLight.darkDuskCoatMask(0xff202630)>0;
        assert IdealLight.darkDuskCoatMask(0xffeabc50)==0;
    }
    private static void checkRoseGem(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<2)return Ultra.rgb(50+d,30+d,70+d);
                if(band<8)return Ultra.rgb(230+d,226+d,234+d);
                if(band<13)return Ultra.rgb(210+d,145+d,205+d);
                if(band<18)return Ultra.rgb(150+d,70+d,220+d);
                if(band==18)return Ultra.rgb(213+d,130+d,165+d);
                return Ultra.rgb(200+d,100+d,150+d);
            });
            assert IdealGemPortrait.acceptsRoseGem(src,w,0,0,w,h):"rose and violet composition";
            int[] redDominant=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<2)return Ultra.rgb(50+d,30+d,70+d);
                if(band<8)return Ultra.rgb(230+d,226+d,234+d);
                if(band<17)return Ultra.rgb(220+d,110+d,165+d);
                return Ultra.rgb(150+d,70+d,220+d);
            });
            assert !IdealGemPortrait.acceptsRoseGem(redDominant,w,0,0,w,h):"strong red-dominant negative";
            for(int j=0;j<src.length;j++){int c=src[j],r=c>>16&255,g=c>>8&255,b=c&255;if(r-g>15&&b-g>0&&r>=b-10)src[j]=0xff999999;}
            assert !IdealGemPortrait.acceptsRoseGem(src,w,0,0,w,h):"no rose negative";
        }
        assert IdealGemPortrait.roseGemMask(0xffd291cd)>0;
        assert IdealGemPortrait.roseGemMask(0xffeabc50)==0;
        assert IdealGemPortrait.roseGemMask(0xff242d40)==0;
    }
    private static void checkPainterlyCool(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<2)return Ultra.rgb(35+d,41+d,82+d);
                if(band<6)return Ultra.rgb(219+d,222+d,228+d);
                if(band<9)return Ultra.rgb(235+d,188+d,77+d);
                if(band<11)return Ultra.rgb(170+d,130+d,80+d);
                if(band<13)return Ultra.rgb(75+d,132+d,165+d);
                if(band<16)return Ultra.rgb(130+d,120+d,178+d);
                if(band<18)return Ultra.rgb(198+d,178+d,155+d);
                return Ultra.rgb(159+d,151+d,177+d);
            });
            assert IdealGold.acceptsPainterlyCool(src,w,h):"bright gold and violet wash";
            for(int j=0;j<src.length;j++){int c=src[j],r=c>>16&255,g=c>>8&255,b=c&255;if(r-g>4&&b-g>10)src[j]=0xff999999;}
            assert !IdealGold.acceptsPainterlyCool(src,w,h):"no violet negative";
        }
        assert IdealGold.painterlyCoolMask(0xff8290c0)>0;
        assert IdealGold.painterlyCoolMask(0xffeabc50)==0;
        assert IdealGold.painterlyCoolMask(0xff242d40)==0;
    }
    private static void checkCoolCloth(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<3)return Ultra.rgb(40+d,48+d,78+d);
                if(band<9)return Ultra.rgb(220+d,224+d,229+d);
                if(band<13)return Ultra.rgb(80+d,115+d,145+d);
                if(band<17)return Ultra.rgb(120+d,130+d,155+d);
                if(band<19)return Ultra.rgb(155+d,157+d,160+d);
                return Ultra.rgb(210+d,180+d,150+d);
            });
            assert IdealLight.acceptsCoolCloth(src,w,h):"shallow blue cloth scene";
            for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<100)src[i]=0xff303030;
            assert !IdealLight.acceptsCoolCloth(src,w,h):"no cool shadow negative";
        }
    }
    private static void checkFestiveCyan(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band==0)return Ultra.rgb(30+d,40+d,65+d);
                if(band==1)return Ultra.rgb(60+d,45+d,40+d);
                if(band<4)return Ultra.rgb(70+d,155+d,190+d);
                if(band<11)return Ultra.rgb(225+d,228+d,234+d);
                if(band<16)return Ultra.rgb(185+d,125+d,80+d);
                return Ultra.rgb(185+d,155+d,135+d);
            });
            assert IdealFestive.acceptsFestiveCyan(src,w,h):"warm bright scene with cyan accents";
            int[] darkCyan=src.clone();
            for(int i=0;i<src.length;i++)if(IdealFestive.festiveCyanMask(src[i])>.2f){
                darkCyan[i]=0xff2a646b;
                src[i]=0xffaaaaaa;
            }
            assert !IdealFestive.acceptsFestiveCyan(darkCyan,w,h):"dark cyan negative";
            assert !IdealFestive.acceptsFestiveCyan(src,w,h):"no cyan negative";
        }
        assert IdealFestive.festiveCyanMask(0xff469bbe)>0;
        assert IdealFestive.festiveCyanMask(0xffb97d50)==0;
        assert IdealFestive.festiveCyanMask(0xffe1e4ea)==0;
        assert IdealFestive.festiveCyanMask(0xff203040)==0;
    }
    private static void checkSnowCloth(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<5)return Ultra.rgb(60+d,130+d,153+d);
                if(band<12)return Ultra.rgb(225+d,228+d,234+d);
                if(band<16)return Ultra.rgb(176+d,155+d,148+d);
                if(band<18)return Ultra.rgb(180+d,140+d,159+d);
                if(band==18)return Ultra.rgb(190+d,140+d,110+d);
                return Ultra.rgb(62+d,55+d,50+d);
            });
            assert IdealBrightMixed.acceptsSnowCloth(src,w,h):"mixed neutral and cyan";
            for(int i=0;i<src.length;i++)if(IdealBrightMixed.snowIceMask(src[i])>.2f)src[i]=0xffaaaaaa;
            assert !IdealBrightMixed.acceptsSnowCloth(src,w,h):"no cyan negative";
        }
        assert IdealBrightMixed.snowPaleMask(0xffc8c8c8)>0;
        assert IdealBrightMixed.snowPaleMask(0xff4090b0)==0;
        assert IdealBrightMixed.snowWarmLight(0xffd8a6a0)>0;
        assert IdealBrightMixed.snowWarmLight(0xffc8c8c8)==0;
        assert IdealBrightMixed.snowPaleMask(0xffd8a6a0)==0;
        assert IdealBrightMixed.snowIceMask(0xff408299)>0;
    }
    private static void checkCyan(){
        for(int w:new int[]{120,150,300,600,1200})
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int actual=IdealTone.cyanLift(cyanFixture(w,phase,horizontal,0),w,0,0,w,h);
                assert actual>=16&&actual<=20:"cyan gradient "+actual;
                for(int neg=1;neg<=4;neg++)
                    assert IdealTone.cyanLift(cyanFixture(w,phase,horizontal,neg),w,0,0,w,h)==0:"cyan negative "+neg;
            }
        for(int c:new int[]{0xff000000,0xffffffff,0xff606060,0xff229922,0xffaa5530,0xff17232b})
            assert IdealTone.cyanTargetInput(c,20)==c:"unrelated color frame changed";
        assert IdealTone.cyanTargetInput(0xff237c88,20)!=0xff237c88;
        Panel ideal=Skipper.ideal();
        int slot=SpectraLooks.slot(Skipper.IDEAL),w=120,h=160;
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        int[] src=cyanFixture(w,0,false,0);
        src[0]=0xff000000;src[1]=0xffffffff;
        Look q=look(slot,SkipperHybrid.BALANCED);
        q.configureNeonScene(src,0,0,w,h,bank);
        byte[] tuned=q.renderColor(src.clone(),bank,Studio.PAPER),plain=ideal.raster(src.clone(),100,0);
        assert !Arrays.equals(tuned,plain);
        assert Vision.ink(tuned,0)==0&&Vision.ink(tuned,1)==1;
        for(int k=0;k<src.length;k++)
            if(Quality.luma(src[k])<64)assert Vision.ink(tuned,k)!=1:"white in shadow";
        q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(plain,q.renderColor(src.clone(),bank,Studio.PAPER));
    }
    private static void checkAqua(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int[] src=cyanFixture(w,phase,horizontal,0);
                assert IdealAqua.accepts(src,w,0,0,w,h);
                for(int neg:new int[]{1,2,3,4})
                    assert !IdealAqua.accepts(cyanFixture(w,phase,horizontal,neg),w,0,0,w,h);
            }
        }
        for(int c:new int[]{0xff000000,0xffffffff,0xff606060,0xffdd4422,0xff33cc22,0xff0a1930})
            assert IdealAqua.target(0xffa09080,c,100,210)==0xffa09080;
        assert IdealAqua.target(0xffa09080,0xff257d99,100,210)!=0xffa09080;
        int w=120,h=160;Panel ideal=Skipper.ideal();
        int[] src=cyanFixture(w,0,false,0);src[0]=0xff000000;src[1]=0xffffffff;
        int scene=IdealTone.scene(src,w,0,0,w,h)>>>8;
        byte[] actual=IdealAqua.raster(src.clone(),ideal,scene);
        assert !Arrays.equals(actual,IdealTone.raster(src.clone(),ideal,scene<<8));
        assert Vision.ink(actual,0)==0&&Vision.ink(actual,1)==1;
        for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<64)
            assert Vision.ink(actual,i)!=1;
    }
    private static void checkSunset(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;int[] src=new int[w*h];
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                SceneFixture.bands(src,w,h,phase,horizontal,(band,d)->{
                    int r,g,b;
                    if(band<6){r=57;g=44;b=30;}
                    else if(band<12){r=171;g=120;b=76;}
                    else if(band<18){r=116;g=104;b=92;}
                    else{r=48;g=64;b=76;}
                    return Ultra.rgb(r+d,g+d,b+d);
                });
                assert IdealSunset.accepts(src,w,0,0,w,h);
                int[] neg=src.clone();Arrays.fill(neg,0xff907070);
                assert !IdealSunset.accepts(neg,w,0,0,w,h);
            }
        }
        Panel ideal=Skipper.ideal();int[][] pal=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xff606060,0xff33cc22})
            assert IdealSunset.target(0xffa09080,c,pal)==0xffa09080;
        assert IdealSunset.target(0xffa09080,0xffb58343,pal)!=0xffa09080;
    }
    private static void checkSpringCel(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;int[] src=new int[w*h];
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                SceneFixture.bands(src,w,h,phase,horizontal,(band,d)->{
                    int r,g,b;
                    if(band<5){r=120;g=202;b=244;}
                    else if(band<9){r=248;g=209;b=180;}
                    else if(band<12){r=235;g=214;b=175;}
                    else if(band<18){r=244;g=243;b=241;}
                    else{r=220;g=176;b=222;}
                    return Ultra.rgb(r+d,g+d,b+d);
                });
                assert IdealSpringCel.accepts(src,w,0,0,w,h);
                int[] neg=src.clone();Arrays.fill(neg,0xfff0f0f0);
                assert !IdealSpringCel.accepts(neg,w,0,0,w,h);
            }
        }
        int[][] pal=new int[6][3];Panel ideal=Skipper.ideal();
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xff606060,0xff33cc22})
            assert IdealSpringCel.target(0xffa09080,c,pal)==0xffa09080;
        assert IdealSpringCel.target(0xffa09080,0xffffca90,pal)!=0xffa09080;
        assert IdealSpringCel.target(0xffa09080,0xff6abbdc,pal)!=0xffa09080;
    }
    private static void checkAurora(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;int[] src=new int[w*h];
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                SceneFixture.bands(src,w,h,phase,horizontal,(band,d)->{
                    int r,g,b;
                    if(band<10){r=55;g=130;b=177;}
                    else if(band<14){r=96;g=215;b=245;}
                    else if(band<18){r=42;g=105;b=150;}
                    else{r=16;g=40;b=70;}
                    return Ultra.rgb(r+d,g+d,b+d);
                });
                assert IdealAurora.accepts(src,w,0,0,w,h);
                int[] neg=src.clone();Arrays.fill(neg,0xff358535);
                assert !IdealAurora.accepts(neg,w,0,0,w,h);
            }
        }
        for(int c:new int[]{0xff000000,0xffffffff,0xff606060,0xff33cc22})
            assert IdealAurora.target(0xffa09080,c,100,210)==0xffa09080;
        assert IdealAurora.target(0xffa09080,0xff3488ad,100,210)!=0xffa09080;
    }
    private static void checkScarletGoldMaterial(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})
            for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                    if(band<3)return Ultra.rgb(48+d,48+d,57+d);
                    if(band<7)return Ultra.rgb(202+d,143+d,88+d);
                    if(band<9)return Ultra.rgb(190+d,115+d,137+d);
                    if(band<12)return Ultra.rgb(186+d,82+d,74+d);
                    if(band<14)return Ultra.rgb(228+d,194+d,179+d);
                    if(band<18)return Ultra.rgb(226+d,222+d,218+d);
                    return Ultra.rgb(125+d,121+d,120+d);
                });
                assert IdealGold.acceptsScarletGold(src,w,h):"scarlet gold family";
                assert !IdealGold.acceptsFestivalRoseGold(src,w,h):"existing rose family remains separate";
                if(w==120){
                    Panel ideal=Skipper.ideal();
                    for(int route:new int[]{2,4}){
                        byte[] a=IdealGold.raster(src.clone(),ideal,true,route);
                        assert Arrays.equals(a,IdealGold.raster(src.clone(),ideal,true,route));
                        for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<64)assert Vision.ink(a,i)!=1;
                    }
                }
                Arrays.fill(src,0xff5788c0);assert !IdealGold.acceptsScarletGold(src,w,h);
            }
    }
    private static void checkMixedDimMaterials(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})
            for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int[] dim=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                    if(band<11)return Ultra.rgb(30+d,47+d,66+d);
                    if(band<16)return Ultra.rgb(90+d,117+d,139+d);
                    if(band<19)return Ultra.rgb(145+d,155+d,165+d);
                    return Ultra.rgb(170+d,140+d,133+d);
                });
                assert IdealLight.acceptsDimCoolMaterial(dim,w,h):"dim cool family";
                int[] lamp=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                    if(band<3)return Ultra.rgb(35+d,50+d,72+d);
                    if(band<7)return Ultra.rgb(85+d,110+d,151+d);
                    if(band<9)return Ultra.rgb(49+d,49+d,49+d);
                    if(band<12)return Ultra.rgb(200+d,166+d,151+d);
                    if(band<14)return Ultra.rgb(205+d,147+d,151+d);
                    if(band<16)return Ultra.rgb(229+d,229+d,229+d);
                    return Ultra.rgb(110+d,114+d,119+d);
                });
                assert IdealLight.acceptsMixedLampPortrait(lamp,w,h):"mixed lamp family";
                if(w==120){
                    Panel ideal=Skipper.ideal();
                    for(int[] src:new int[][]{dim,lamp}){
                        byte[] a=IdealLight.mixedDimRaster(src.clone(),ideal,w,h);
                        assert Arrays.equals(a,IdealLight.mixedDimRaster(src.clone(),ideal,w,h));
                        for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<64)assert Vision.ink(a,i)!=1;
                    }
                }
                Arrays.fill(dim,0xff51402f);Arrays.fill(lamp,0xffdedede);
                assert !IdealLight.acceptsDimCoolMaterial(dim,w,h);
                assert !IdealLight.acceptsMixedLampPortrait(lamp,w,h);
            }
    }
    private static void checkPaintedBluePortrait(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})
            for(int phase=0;phase<4;phase++){
                int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));
                int[] src=new int[w*h];
                // Coarse blue pigment/luminance family, interleaved local
                // variations ensure the texture criterion is meaningful.
                int[] blues={0xff203454,0xff4e78b5,0xff73a3d8};
                for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                    int band=horizontal?(y+phase)%h*20/h:(x+phase)%w*20/w;
                    int shade=(x/step+y/step+phase)%3;
                    src[y*w+x]=band<11?blues[shade]:band<16?0xffe8c7bb:0xffe0e0e0;
                }
                assert IdealBrightMixed.acceptsBluePortrait(src,w,h):"blue portrait family";
                if(w==120){
                    Panel ideal=Skipper.ideal();
                    byte[] a=IdealBrightMixed.rasterBluePortrait(src.clone(),ideal);
                    assert Arrays.equals(a,IdealBrightMixed.rasterBluePortrait(src.clone(),ideal));
                    for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<64)assert Vision.ink(a,i)!=1;
                }
                for(int i=0;i<src.length;i++)if((src[i]&255)>(src[i]>>16&255)+15)src[i]=0xff6b9a53;
                assert !IdealBrightMixed.acceptsBluePortrait(src,w,h):"green family excluded";
            }
        assert IdealBrightMixed.paintedBlueMask(0xff3050a0)>.5f;
        assert IdealBrightMixed.paintedBlueMask(0xffe8c7b5)==0;
        assert IdealBrightMixed.paintedBlueMask(0xffe0e0e0)==0;
    }
    private static void checkAmberAtmosphere(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})
            for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                    if(band<6)return Ultra.rgb(64+d,49+d,36+d);
                    if(band<11)return Ultra.rgb(99+d,85+d,69+d);
                    if(band<18)return Ultra.rgb(171+d,120+d,76+d);
                    return Ultra.rgb(235+d,210+d,160+d);
                });
                assert IdealSunset.route(src,w,0,0,w,h)==3:"amber atmosphere";
                if(w==120){
                    Panel ideal=Skipper.ideal();
                    byte[] a=IdealSunset.raster(src.clone(),ideal,true,3);
                    byte[] b=IdealSunset.raster(src.clone(),ideal,true,3);
                    assert Arrays.equals(a,b):"deterministic threshold";
                    assert !Arrays.equals(a,IdealSunset.raster(src.clone(),ideal,true,1));
                    for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<64)assert Vision.ink(a,i)!=1;
                }
                for(int i=0;i<src.length;i++)if((src[i]>>16&255)>200)src[i]=0xff508ca8;
                assert IdealSunset.route(src,w,0,0,w,h)!=3:"mixed cool light";
            }
    }
    private static void checkBrightWarm(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;int[] src=new int[w*h];
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                SceneFixture.bands(src,w,h,phase,horizontal,(band,d)->{
                    int r,g,b;
                    if(band<6){r=57;g=44;b=30;}
                    else if(band<12){r=171;g=120;b=76;}
                    else if(band<16){r=231;g=228;b=226;}
                    else{r=115;g=111;b=109;}
                    return Ultra.rgb(r+d,g+d,b+d);
                });
                assert IdealSunset.route(src,w,0,0,w,h)==2;
            }
        }
        Panel ideal=Skipper.ideal();int[][] pal=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xff606060,0xff33cc22})
            assert IdealSunset.brightTarget(0xffa09080,c,pal)==0xffa09080;
        assert IdealSunset.brightTarget(0xffa09080,0xffb58343,pal)!=0xffa09080;
    }
    private static void checkPastelFestive(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;int[] src=new int[w*h];
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                SceneFixture.bands(src,w,h,phase,horizontal,(band,d)->{
                    int r,g,b;
                    if(band<4){r=246;g=193;b=157;}
                    else if(band<6){r=248;g=216;b=192;}
                    else if(band<12){r=242;g=158;b=182;}
                    else if(band<15){r=145;g=205;b=236;}
                    else{r=245;g=242;b=240;}
                    return Ultra.rgb(r+d,g+d,b+d);
                });
                assert IdealFestive.pastel(src,w,0,0,w,h);
                int[] neg=src.clone();Arrays.fill(neg,0xfff0f0f0);
                assert !IdealFestive.pastel(neg,w,0,0,w,h);
            }
        }
        Panel ideal=Skipper.ideal();int[][] pal=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xff606060,0xff33cc22})
            assert IdealFestive.pastelTarget(0xffa09080,c,pal)==0xffa09080;
        assert IdealFestive.pastelTarget(0xffa09080,0xffee82ab,pal)!=0xffa09080;
    }
    private static void checkJade(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;int[] src=new int[w*h];
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                SceneFixture.bands(src,w,h,phase,horizontal,(band,d)->{
                    int r,g,b;
                    if(band<7){r=99;g=145;b=65;}
                    else if(band<11){r=156;g=180;b=140;}
                    else if(band<14){r=53;g=128;b=126;}
                    else if(band<17){r=223;g=230;b=213;}
                    else{r=31;g=45;b=33;}
                    return Ultra.rgb(r+d,g+d,b+d);
                });
                assert IdealJade.accepts(src,w,0,0,w,h);
                int[] neg=src.clone();Arrays.fill(neg,0xff90a090);
                assert !IdealJade.accepts(neg,w,0,0,w,h);
            }
        }
        Panel ideal=Skipper.ideal();int[][] pal=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xff606060,0xffcc4422})
            assert IdealJade.target(0xffa09080,c,pal)==0xffa09080;
        assert IdealJade.target(0xffa09080,0xff61913f,pal)!=0xffa09080;
        assert IdealJade.target(0xffa09080,0xff358080,pal)!=0xffa09080;
    }
    private static void checkRoseSnow(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;int[] src=new int[w*h];
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                SceneFixture.bands(src,w,h,phase,horizontal,(band,d)->{
                    int r,g,b;
                    if(band<9){r=226;g=198;b=210;}
                    else if(band<17){r=244;g=243;b=244;}
                    else{r=172;g=140;b=162;}
                    return Ultra.rgb(r+d,g+d,b+d);
                });
                assert IdealRoseSnow.accepts(src,w,0,0,w,h);
                int[] neg=src.clone();Arrays.fill(neg,0xffe0e0e0);
                assert !IdealRoseSnow.accepts(neg,w,0,0,w,h);
            }
        }
        Panel ideal=Skipper.ideal();int[][] pal=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xff606060,0xff33cc22})
            assert IdealRoseSnow.target(0xffa09080,c,pal)==0xffa09080;
        assert IdealRoseSnow.target(0xffa09080,0xffeea8bf,pal)!=0xffa09080;
    }
    private static void checkBaseLight(){
        int prev=0;
        for(int y=0;y<=255;y++){
            int c=Ultra.rgb(y,y,y),t=IdealLight.target(c);
            int v=t&255;
            assert v>=prev:"base Ideal luminance must stay monotone";
            assert v>=y:"base Ideal luminance should not darken";
            if(y<=75||y==255)assert t==c;
            if(y<=253)assert v<=254:"highlight prematurely clips";
            prev=v;
        }
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int c:new int[]{0xff15151b,0xfff8e3af,0xff9f2720,0xff209a25}){
                Arrays.fill(art,c);
                assert !IdealLight.accepts(art,w,0,0,w,h):"protected palette " + Integer.toHexString(c);
            }
            Arrays.fill(art,0xffa4a0af);
            assert IdealLight.accepts(art,w,0,0,w,h);
        }
        for(int c:new int[]{0xff000000,0xff112233,0xff306020,0xff224466,0xffffffff})
            if(Quality.luma(c)<=75||c==0xffffffff)assert IdealLight.target(c)==c;
        for(int c:new int[]{0xffbea078,0xff9776cb,0xff65b9c7,0xffdf996f}){
            int a=IdealLight.target(c);
            int r=c>>16&255,g=c>>8&255,b=c&255;
            int rr=a>>16&255,gg=a>>8&255,bb=a&255;
            assert rr>=r&&gg>=g&&bb>=b;
            assert Math.signum(r-g)==Math.signum(rr-gg)||rr==gg;
            assert Math.signum(b-g)==Math.signum(bb-gg)||bb==gg;
        }
    }
    private static void checkShadowTransport(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int c:new int[]{0xff08080b,0xff666666,0xff202080,0xff92b0d0}){
                Arrays.fill(art,c);
                assert IdealShadow.route(art,w,0,0,w,h)==0:"protected shadow palette";
            }
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int a=x*64/(w-1)+4,b=y*14/(h-1);
                art[y*w+x]=y<3*h/4?Ultra.rgb(a/2,a*3/4,a+b+15):Ultra.rgb(170+a,160+a/2,150+a/3);
            }
            int route=IdealShadow.route(art,w,0,0,w,h);assert route>0;
            byte[] plain=ideal.raster(art.clone(),100,0),shadow=IdealShadow.raster(art.clone(),ideal,false,route);
            int before=0,after=0;
            for(int i=0;i<art.length;i++)if(Quality.luma(art[i])<64){
                if(Vision.ink(plain,i)==1)before++;
                if(Vision.ink(shadow,i)==1)after++;
            }
            assert before>after:"shadow grain must improve";
        }
    }
    private static void checkMixedLightShadowCoverage(){
        // The same warm shadow region remains visible when a cool, bright
        // background occupies most of the image. Check both crop axes.
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true}){
                for(int negative=0;negative<4;negative++){
                    int[] art=new int[w*h];
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w);
                        int d=(x+y)%5;
                        int c=band<17?(negative==3?Ultra.rgb(14+d,12+d,10+d):Ultra.rgb(61+d,42+d,25+d))
                            :band<47?(negative==1?Ultra.rgb(153+d,120+d,100+d):Ultra.rgb(47+d,128+d,179+d))
                            :band<87?(negative==2?Ultra.rgb(160+d,145+d,133+d):Ultra.rgb(220+d,215+d,210+d))
                            :Ultra.rgb(167+d,103+d,107+d);
                        art[y*w+x]=c;
                    }
                    int route=IdealShadow.route(art,w,0,0,w,h);
                    assert (route>0)==(negative==0):"mixed-light shadow coverage "+negative+" "+w+" "+route;
                }
            }
        }
    }
    private static void checkPastelFillShadows(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));
            for(boolean horizontal:new boolean[]{false,true}){
                for(int negative=0;negative<5;negative++){
                    int[] art=new int[w*h];
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w);
                        int d=negative==2?(((x/step+y/step)&1)==0?15:-15):0;
                        art[y*w+x]=band<65?(negative==1?Ultra.rgb(209,209,209):
                            negative==3?Ultra.rgb(173,151,144):Ultra.rgb(224+d,198+d,190+d))
                            :band<85?(negative==4?Ultra.rgb(115,119,120):Ultra.rgb(40,43,46))
                            :negative==4?Ultra.rgb(190,100,95):Ultra.rgb(130,40,45);
                    }
                    int route=IdealShadow.route(art,w,0,0,w,h);
                    assert (route==4)==(negative==0):"pastel fill shadow route "+negative+" "+w+" "+route;
                    if(negative==0&&w==120){
                        art[0]=0xff000000;art[art.length-1]=0xffffffff;
                        byte[] tuned=IdealShadow.raster(art.clone(),ideal,true,route);
                        assert Vision.ink(tuned,0)==0&&Vision.ink(tuned,art.length-1)==1;
                    }
                }
            }
        }
    }
    private static void checkStageShadow(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true}){
                for(int negative=0;negative<3;negative++){
                    int[] art=new int[w*h];
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w), d=(x+y)%5;
                        int c=band<58?(negative==1?Ultra.rgb(8+d,21+d,76+d):Ultra.rgb(18+d,19+d,21+d))
                            :band<76?Ultra.rgb(59+d,39+d,24+d)
                            :band<94?Ultra.rgb(124+d,109+d,91+d)
                            :negative==2?Ultra.rgb(115+d,100+d,85+d):Ultra.rgb(224+d,216+d,206+d);
                        art[y*w+x]=c;
                    }
                    int route=IdealShadow.route(art,w,0,0,w,h);
                    assert (route==3)==(negative==0):"stage shadow route "+negative+" "+w+" "+route;
                    if(negative==0&&w==120){
                        art[0]=0xff000000;art[art.length-1]=0xffffffff;
                        byte[] tuned=IdealShadow.raster(art.clone(),ideal,false,route);
                        assert Vision.ink(tuned,0)==0&&Vision.ink(tuned,art.length-1)==1:"preserve stage glints";
                    }
                }
            }
        }
    }
    private static void checkDaylightSky(){
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));
            for(boolean horizontal:new boolean[]{false,true}){
                for(int negative=0;negative<5;negative++){
                    int[] art=new int[w*h];
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w);
                        int d=negative==4?0:((x/step+y/step)&1)==0?18:-18;
                        int c=band<45?(negative==1?Ultra.rgb(154+d,109+d,80+d):Ultra.rgb(52+d,143+d,190+d))
                            :band<80?(negative==2?Ultra.rgb(140,138,135):Ultra.rgb(224,221,216))
                            :band<90?(negative==3?Ultra.rgb(91,92,94):Ultra.rgb(46,48,52))
                            :Ultra.rgb(124+d,125+d,128+d);
                        art[y*w+x]=c;
                    }
                    int route=IdealDaylightSky.route(art,w,0,0,w,h,0);
                    assert route==(negative==0?4:0):"daylight texture guard "+negative+" "+w+" "+route;
                    if(negative==0){
                        assert IdealDaylightSky.route(art,w,0,0,w,h,12<<8)==12:"existing cyan strength";
                        assert IdealDaylightSky.route(art,w,0,0,w,h,12)==0:"preserve violet route";
                        if(w==120){
                            Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
                            Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
                            Look q=look(slot,SkipperHybrid.BALANCED);
                            q.configureNeonScene(art,0,0,w,h,bank);
                            assert Arrays.equals(IdealDaylightSky.raster(art.clone(),ideal,4),q.renderColor(art.clone(),bank,Studio.PAPER));
                            Look.frameDefault(q,true);
                            q.profile=Profile.ANIME;q.auto=false;q.mode=SkipperHybrid.BALANCED;q.selectTable(slot);q.finishControls(0,false);
                            assert Arrays.equals(ideal.raster(art.clone(),100,0),q.renderColor(art.clone(),bank,Studio.PAPER)):"sky route leaked across reset";
                        }
                    }
                }
            }
        }
    }
    private static void checkBlueSnow(){
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true}){
                for(int negative=0;negative<4;negative++){
                    int[] art=new int[w*h];
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w);
                        art[y*w+x]=band<68?(negative==1?Ultra.rgb(125,50,180):Ultra.rgb(64,73,160))
                            :band<90?(negative==2?Ultra.rgb(225,195,125):Ultra.rgb(236,239,243))
                            :negative==3?Ultra.rgb(110,110,110):Ultra.rgb(20,32,90);
                    }
                    assert IdealBlueSnow.accepts(art,w,0,0,w,h)==(negative==0):"blue snow route "+negative+" "+w;
                    if(negative==0&&w==120){
                        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
                        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
                        Look q=look(slot,SkipperHybrid.BALANCED);art[0]=0xff000000;art[1]=0xffffffff;
                        q.configureNeonScene(art,0,0,w,h,bank);
                        byte[] expected=IdealBlueSnow.raster(art.clone(),ideal,0);
                        assert Vision.ink(expected,0)==0&&Vision.ink(expected,1)==1;
                        assert Arrays.equals(expected,q.renderColor(art.clone(),bank,Studio.PAPER));
                        Look.frameDefault(q,true);
                        q.profile=Profile.ANIME;q.auto=false;q.mode=SkipperHybrid.BALANCED;q.selectTable(slot);q.finishControls(0,false);
                        assert Arrays.equals(ideal.raster(art.clone(),100,0),q.renderColor(art.clone(),bank,Studio.PAPER)):"blue snow leaked across reset";
                    }
                }
            }
        }
        int m=Ultra.rgb(100,100,100),blue=IdealBlueSnow.target(m,Ultra.rgb(64,100,180),0,89);
        assert (blue>>16&255)>(m>>16&255)&&(blue>>8&255)<(m>>8&255);
        for(int c:new int[]{0xff000000,0xffffffff,0xff8d8d8d,0xffd0a080,0xff68a87d,0xff10104c})
            assert IdealBlueSnow.target(m,c,0,89)==m:"preserve neutral/dark/other hue";
    }
    private static void checkClearCyan(){
        int sky=Ultra.rgb(75,160,215),grass=Ultra.rgb(90,185,50),white=Ultra.rgb(230,232,235);
        assert IdealLight.clearCyanMask(sky)>.8f&&IdealLight.clearGreenMask(sky)==0;
        assert IdealLight.clearGreenMask(grass)>.8f&&IdealLight.clearCyanMask(grass)==0;
        int[] beam=new int[64*64];Arrays.fill(beam,sky);
        assert IdealLight.clearHighlightMask(beam,64,64,30,30,6,sky,Quality.luma(sky))==0:"flat sky no highlight boost";
        for(int y=0;y<64;y++)beam[y*64+30]=white;
        assert IdealLight.clearHighlightMask(beam,64,64,30,30,6,white,Quality.luma(white))>.7f:"preserve real luminous tower";

        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true})for(int scene=0;scene<5;scene++){
                int[] art=new int[w*h];
                for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                    int band=100*(horizontal?y:x)/(horizontal?h:w);
                    int c=scene==1?Ultra.rgb(20,40,60):scene==2?grass:scene==3?Ultra.rgb(140,70,170):sky;
                    if(scene==4){int step=Math.max(1,Math.round(w*4/1200f));c=((x/step+y/step)&1)==0?Ultra.rgb(45,120,200):Ultra.rgb(120,205,245);}
                    art[y*w+x]=band<75?c:band<90?grass:white;
                }
                assert IdealLight.acceptsClearCyan(art,w,h)==(scene==0):"clear cyan gate "+scene+" "+w;
                if(scene==0&&w==120){
                    Panel ideal=Skipper.ideal();int[] src=art.clone(),original=art.clone();
                    byte[] raw=IdealLight.clearCyanRaster(src,ideal,w,h);
                    for(int k=0;k<original.length;k++)original[k]=IdealLight.target(original[k]);
                    byte[] prior=ideal.raster(original,100,0);int beforeSky=0,afterSky=0,beforeGrass=0,afterGrass=0;
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int i=y*w+x,band=100*(horizontal?y:x)/(horizontal?h:w);
                        assert src[i]==Photo.palette[Vision.ink(raw,i)];
                        if(band>5&&band<65){if(Vision.ink(prior,i)==5)beforeSky++;if(Vision.ink(raw,i)==5)afterSky++;}
                        if(band>77&&band<88){if(Vision.ink(prior,i)==5)beforeGrass++;if(Vision.ink(raw,i)==5)afterGrass++;}
                    }
                    assert afterSky<beforeSky:"reduce false green in cyan";
                    assert afterGrass>=beforeGrass/2:"preserve true green grass";
                    assert Arrays.equals(raw,IdealLight.clearCyanRaster(art.clone(),ideal,w,h)):"clear cyan deterministic";
                }
            }
        }
    }
    private static void checkStarryDusk(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true})for(int scene=0;scene<4;scene++){
                int[] art=new int[w*h];
                for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                    int band=100*(horizontal?y:x)/(horizontal?h:w);
                    int shade=Ultra.rgb(30,54,110),mid=Ultra.rgb(65,95,170);
                    if(scene==1)shade=Ultra.rgb(5,10,20);
                    if(scene==2){shade=Ultra.rgb(20,59,63);mid=Ultra.rgb(50,135,160);}
                    if(scene==3)shade=Ultra.rgb(60,50,45);
                    art[y*w+x]=band<55?shade:band<75?mid:band<92?Ultra.rgb(105,75,140):Ultra.rgb(215,210,220);
                }
                assert IdealLight.acceptsStarryDusk(art,w,h)==(scene==0):"starry dusk gate "+scene+" "+w;
                if(scene==0&&w==120){
                    Panel ideal=Skipper.ideal();
                    int[] src=art.clone();byte[] raw=IdealLight.coolLanternRaster(src,ideal,w,h,true,true);
                    for(int k=0;k<src.length;k++){assert src[k]==Photo.palette[Vision.ink(raw,k)];if(Quality.luma(art[k])<64)assert Vision.ink(raw,k)!=1;}
                    assert Arrays.equals(raw,IdealLight.coolLanternRaster(art.clone(),ideal,w,h,true,true)):"starry dusk determinism";
                    int[] prior=art.clone(),same=art.clone();
                    assert Arrays.equals(IdealLight.coolLanternRaster(prior,ideal,w,h,true),IdealLight.coolLanternRaster(same,ideal,w,h,true,false)):"prior dusk route";
                }
            }
        }
    }
    private static void checkPaleStreakGuard(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true})for(int scene=0;scene<3;scene++){
                int[] art=new int[w*h];
                for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                    int band=100*(horizontal?y:x)/(horizontal?h:w);
                    art[y*w+x]=band<60?(scene==1?Ultra.rgb(40,45,60):Ultra.rgb(210,207,231))
                        :band<88?(scene==2?Ultra.rgb(190,205,212):Ultra.rgb(190,177,212))
                        :Ultra.rgb(228,215,218);
                }
                assert IdealHighKeySilk.paleSmoothScene(art,w,h)==(scene==0):"pale streak scene "+scene+" "+w;
            }
        }
        int w=16,h=16,x=10,y=8,i=y*w+x;
        Panel ideal=Skipper.ideal();int[][]pal=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        float[] rgb=new float[3];for(int k=0;k<3;k++)rgb[k]=(pal[1][k]+pal[4][k])*.5f;
        byte[]raw=new byte[w*h/2];
        for(int j:new int[]{i-2,i-4})raw[j/2]|=(byte)(Photo.codes[4]<<((j&1)==0?4:0));
        assert IdealHighKeySilk.streakGuard(4,raw,x,y,1,w,1,rgb,pal)!=4:"repeat should break near choice tie";
        assert IdealHighKeySilk.streakGuard(4,raw,x,y,1,w,0,rgb,pal)==4:"edge guard";
        assert IdealHighKeySilk.streakGuard(1,raw,x,y,1,w,1,rgb,pal)==1:"white must not be penalized";
        assert IdealHighKeySilk.streakGuard(4,new byte[raw.length],x,y,1,w,1,rgb,pal)==4:"no repeat";
    }
    private static void checkStoneShade(){
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true}){
                for(int scene=0;scene<4;scene++){
                    int[] art=new int[w*h];
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w);
                        int neutral=Ultra.rgb(96,90,94),warm=Ultra.rgb(180,105,115),light=Ultra.rgb(230,215,210);
                        if(scene==1)warm=Ultra.rgb(115,112,116);
                        if(scene==2)neutral=Ultra.rgb(25,25,30);
                        if(scene==3)neutral=Ultra.rgb(70,120,180);
                        art[y*w+x]=band<65?neutral:band<85?warm:light;
                    }
                    assert IdealLight.acceptsStoneShade(art,w,h)==(scene==0):"stone shade scene "+scene+" "+w;
                    if(scene==0&&w==120){
                        Panel ideal=Skipper.ideal();int[] src=art.clone(),original=art.clone();
                        byte[] out=IdealLight.stoneRaster(src,ideal,w,h,false);
                        for(int k=0;k<original.length;k++)original[k]=IdealLight.target(original[k]);
                        byte[] baseline=ideal.raster(original,100,0);
                        int before=0,after=0;
                        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                            int k=y*w+x,band=100*(horizontal?y:x)/(horizontal?h:w);
                            if(band>5&&band<55){
                                int b=Vision.ink(baseline,k),a=Vision.ink(out,k);
                                if(b<=2)before++;if(a<=2)after++;
                            }
                            assert src[k]==Photo.palette[Vision.ink(out,k)];
                        }
                        assert after<before/2:"stone shade retains too many high-contrast dots";
                        assert Arrays.equals(out,IdealLight.stoneRaster(art.clone(),ideal,w,h,false)):"stone shade nondeterministic";
                    }
                }
            }
        }
        float[] weights=new float[6];
        for(int r:new int[]{48,64,80,96,112,144,176,224})for(int g:new int[]{48,80,112,144,176,224})for(int b:new int[]{48,80,112,144,176,224}){
            IdealLight.stoneWeights(Ultra.rgb(r,g,b),weights,0);float sum=0;
            for(float x:weights){assert x>=-1e-6&&x<=1.000001;sum+=x;}
            assert Math.abs(sum-1)<1e-5&&weights[2]==0:"stone pigment simplex";
        }
        IdealLight.stoneWeights(Ultra.rgb(16,16,16),weights,0);
        assert weights[0]>.99f:"stone shade must preserve black floor";
        assert IdealLight.stoneMask(0xff000000)==0&&IdealLight.stoneMask(0xffffffff)==0;
    }
    private static void checkHighKeySilk(){
        // High-key cool material can use a local pigment ray; overwhelmingly
        // cyan fields and neutral or warm-only scenes must keep the prior path.
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true}){
                for(int scene=0;scene<4;scene++){
                    int[] art=new int[w*h];
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w);
                        art[y*w+x]=band<(scene==1?65:scene==3?40:30)
                            ?(scene==2?Ultra.rgb(220,195,175):scene==3?Ultra.rgb(175,220,240):Ultra.rgb(100,160,210))
                            :Ultra.rgb(232,220,225);
                    }
                    assert IdealHighKeySilk.fabricScene(art,w,h)==(scene==0):"silk material gate "+scene+" "+w;
                }
            }
        }
        assert IdealHighKeySilk.coolMask(Ultra.rgb(70,105,165))>.8f;
        assert IdealHighKeySilk.warmMask(Ultra.rgb(170,90,135))>.8f;
        for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xff8eb778}){
            assert IdealHighKeySilk.coolMask(c)==0&&IdealHighKeySilk.warmMask(c)==0:"silk preserve neutral/green";
        }
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true}){
                for(int negative=0;negative<5;negative++){
                    int[] art=new int[w*h];
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w);
                        art[y*w+x]=band<60?(negative==3?Ultra.rgb(150,145,150):negative==4?Ultra.rgb(15,15,30):Ultra.rgb(235,232,235))
                            :band<75?(negative==1?Ultra.rgb(150,150,150):Ultra.rgb(105,160,210))
                            :band<90?(negative==2?Ultra.rgb(150,150,150):Ultra.rgb(210,160,190))
                            :Ultra.rgb(190,155,205);
                    }
                    assert IdealHighKeySilk.accepts(art,w,0,0,w,h)==(negative==0):"high-key silk route "+negative+" "+w;
                    if(negative==0&&w==120){
                        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
                        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
                        Look q=look(slot,SkipperHybrid.BALANCED);
                        art[0]=0xff000000;art[1]=0xffffffff;
                        q.configureNeonScene(art,0,0,w,h,bank);
                        byte[] expected=IdealHighKeySilk.raster(art.clone(),ideal);
                        assert Vision.ink(expected,0)==0&&Vision.ink(expected,1)==1;
                        assert Arrays.equals(expected,q.renderColor(art.clone(),bank,Studio.PAPER));
                        Look.frameDefault(q,true);
                        q.profile=Profile.ANIME;q.auto=false;q.mode=SkipperHybrid.BALANCED;q.selectTable(slot);q.finishControls(0,false);
                        assert Arrays.equals(ideal.raster(art.clone(),100,0),q.renderColor(art.clone(),bank,Studio.PAPER)):"silk leaked across reset";
                    }
                }
            }
        }
        int m=Ultra.rgb(120,100,115),blue=IdealHighKeySilk.target(m,Ultra.rgb(105,160,210),0,89);
        assert (blue>>16&255)>(m>>16&255)&&(blue>>8&255)<(m>>8&255);
        int pink=IdealHighKeySilk.target(m,Ultra.rgb(210,160,190),0,89);
        assert (pink>>16&255)>(m>>16&255)&&(pink&255)>(m&255);
        for(int c:new int[]{0xff000000,0xffffffff,0xff8d8d8d,0xffd0a080,0xff68a87d})
            assert IdealHighKeySilk.target(m,c,0,89)==m:"silk protect unrelated hues";
    }
    private static void checkPaleViolet(){
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true}){
                for(int negative=0;negative<5;negative++){
                    int[] art=new int[w*h];
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w);
                        art[y*w+x]=band<30?(negative==4?Ultra.rgb(120,120,120):Ultra.rgb(14,15,34))
                            :band<55?(negative==1?Ultra.rgb(100,40,220):negative==2?Ultra.rgb(145,145,145):Ultra.rgb(183,167,195))
                            :band<80?(negative==1?Ultra.rgb(230,40,80):negative==2?Ultra.rgb(145,145,145):negative==3?Ultra.rgb(173,150,162):Ultra.rgb(203,180,192))
                            :negative==3?Ultra.rgb(135,130,131):Ultra.rgb(228,224,229);
                    }
                    assert IdealPaleViolet.accepts(art,w,0,0,w,h)==(negative==0):"pale violet route "+negative+" "+w;
                    if(negative==0&&w==120){
                        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
                        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
                        Look q=look(slot,SkipperHybrid.BALANCED);
                        art[0]=0xff000000;art[1]=0xffffffff;
                        q.configureNeonScene(art,0,0,w,h,bank);
                        byte[] expected=IdealPaleViolet.raster(art.clone(),ideal);
                        assert Vision.ink(expected,0)==0&&Vision.ink(expected,1)==1;
                        assert Arrays.equals(expected,q.renderColor(art.clone(),bank,Studio.PAPER));
                        Look.frameDefault(q,true);
                        q.profile=Profile.ANIME;q.auto=false;q.mode=SkipperHybrid.BALANCED;q.selectTable(slot);q.finishControls(0,false);
                        assert Arrays.equals(ideal.raster(art.clone(),100,0),q.renderColor(art.clone(),bank,Studio.PAPER)):"pale violet leaked across reset";
                    }
                }
            }
        }
        int m=Ultra.rgb(120,100,115),t=IdealPaleViolet.target(m,Ultra.rgb(183,167,195),0,89);
        assert (t>>16&255)>(m>>16&255)&&(t>>8&255)<(m>>8&255);
        for(int c:new int[]{0xff000000,0xffffffff,0xff8d8d8d,0xffd0a080,0xff68a87d})
            assert IdealPaleViolet.target(m,c,0,89)==m:"protect unrelated hues";
    }
    private static void checkMixedGoldWater(){
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;
            for(boolean horizontal:new boolean[]{false,true}){
                int[] art=new int[w*h];
                for(int negative=0;negative<3;negative++){
                    for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                        int band=100*(horizontal?y:x)/(horizontal?h:w);
                        art[y*w+x]=band<25?Ultra.rgb(235,199,100)
                            :band<55?(negative==2?Ultra.rgb(250,205,150):Ultra.rgb(230,225,220))
                            :band<75&&negative!=1?(negative==2?Ultra.rgb(20,130,175):Ultra.rgb(85,113,115)):(negative==2?Ultra.rgb(210,80,70):Ultra.rgb(140,135,115));
                    }
                    int route=IdealGold.route(art,w,0,0,w,h);
                    assert route==(negative==0?4:2):"mixed gold-water route "+route;
                }
            }
        }
        int mapped=Ultra.rgb(98,110,60),water=IdealGold.mixedTarget(mapped,Ultra.rgb(85,113,115),0,89);
        assert (water>>16&255)>(mapped>>16&255)&&(water>>8&255)<(mapped>>8&255)&&(water&255)>(mapped&255);
        int sage=IdealGold.mixedTarget(mapped,Ultra.rgb(140,135,115),0,89);
        assert (sage>>16&255)>(mapped>>16&255)&&(sage&65535)==(mapped&65535);
        for(int c:new int[]{0xff000000,0xffffffff,0xff858585,0xfff3d580,0xffd7a08a,0xff317c38})
            assert IdealGold.mixedTarget(mapped,c,0,89)==mapped:"unrelated mixed-gold target";
    }
    private static void checkWarmMidtoneGold(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<10)return Ultra.rgb(199+d,149+d,81+d);
                if(band<13)return Ultra.rgb(220+d,208+d,146+d);
                if(band<16)return Ultra.rgb(140+d,126+d,119+d);
                if(band<19)return Ultra.rgb(72+d,58+d,49+d);
                return Ultra.rgb(98+d,139+d,147+d);
            });
            assert IdealGold.route(src,w,0,0,w,h)==IdealGold.WARM_MIDTONE:"mixed warm midtone";
            Arrays.fill(src,0xffc86815);assert IdealGold.route(src,w,0,0,w,h)!=IdealGold.WARM_MIDTONE:"saturated orange negative";
        }
        int c=0xffc99152;
        assert IdealGold.midWarmMask(c)>0;
        assert IdealGold.midWarmMask(0xff4a99ac)==0;
        assert IdealGold.midWarmMask(0xff131313)==0;
        Panel ideal=Skipper.ideal();int mapped=ideal.mapped(IdealLight.target(c));
        assert IdealGold.midWarmTarget(mapped,c,ideal.component(2,1),ideal.component(2,2),IdealGold.midWarmMask(c))!=mapped;
    }
    private static void checkGoldenHue(){
        for(int w:new int[]{120,150,300,600,1200}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int c:new int[]{0xff000000,0xffffffff,0xffa8b750,0xff4f86aa,0xffaa5966}){
                Arrays.fill(art,c);assert IdealGold.route(art,w,0,0,w,h)==0;
            }
            Arrays.fill(art,0xfff3d580);
            assert IdealGold.route(art,w,0,0,w,h)>0;
        }
        int m=Ultra.rgb(160,145,150),yellowY=255,yellowZ=70;
        for(int c:new int[]{0xff000000,0xffffffff,0xffa8b750,0xff4f86aa,0xffaa5966})
            assert IdealGold.target(m,c,6,yellowY,yellowZ)==m;
        int c=0xfff3d580,t=IdealGold.target(m,c,6,yellowY,yellowZ);
        assert (t>>8&255)>(m>>8&255)&&(t>>8&255)<=yellowY;
        assert (t&255)<(m&255)&&(t&255)>=yellowZ;
        assert (t>>16&255)>=(m>>16&255);
    }
    private static void checkWarmWater(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int n=y*100/h;
                art[y*w+x]=n<28?0xff2d1e0f:n<43?0xffe6e6d7:n<55?0xffcdb46e
                    :n<75?0xff7d96a0:n<90?0xffa05f50:0xffbeaa9b;
            }
            assert IdealWarmWater.accepts(art,w,0,0,w,h):"mixed warm/cool material";
            assert IdealShadow.route(art,w,0,0,w,h)==1;
            for(int col:new int[]{0xff7d96a0,0xffa05f50,0xffcdb46e}){
                int[] neg=art.clone();
                for(int i=0;i<neg.length;i++)if(neg[i]==col)neg[i]=0xff909090;
                assert !IdealWarmWater.accepts(neg,w,0,0,w,h);
            }
            art[0]=0xff000000;art[1]=0xffffffff;
            byte[] raw=IdealWarmWater.raster(art.clone(),ideal);
            assert Vision.ink(raw,0)==0&&Vision.ink(raw,1)==1;
        }
        int m=Ultra.rgb(150,145,145);
        assert IdealWarmWater.target(m,0xff808080,230,50,50,230)==m;
        assert IdealWarmWater.target(m,0xffffffff,230,50,50,230)==m;
        int gold=IdealWarmWater.target(m,0xffcdb46e,230,50,50,230);
        int blue=IdealWarmWater.target(m,0xff7d96a0,230,50,50,230);
        assert (gold>>8&255)>145&&(gold&255)<145;
        assert (blue>>8&255)<145&&(blue&255)>145;
    }
    private static void checkFirelight(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int n=y*100/h;
                art[y*w+x]=n<33?0xff322314:n<41?0xffded7c6:n<61?0xffcd9e64
                    :n<81?0xff527073:n<95?0xffa04b37:0xff909090;
            }
            assert IdealFirelight.accepts(art,w,0,0,w,h):"mixed firelight";
            assert IdealShadow.route(art,w,0,0,w,h)==1;
            for(int col:new int[]{0xff527073,0xffcd9e64,0xff322314}){
                int[] neg=art.clone();
                for(int i=0;i<neg.length;i++)if(neg[i]==col)neg[i]=0xff909090;
                assert !IdealFirelight.accepts(neg,w,0,0,w,h);
            }
            art[0]=0xff000000;art[1]=0xffffffff;
            byte[] raw=IdealFirelight.raster(art.clone(),ideal);
            assert Vision.ink(raw,0)==0&&Vision.ink(raw,1)==1;
        }
        int m=Ultra.rgb(150,145,145);
        assert IdealFirelight.target(m,0xff808080,230,50,50,230)==m;
        assert IdealFirelight.target(m,0xffffffff,230,50,50,230)==m;
        int gold=IdealFirelight.target(m,0xffcd9e64,230,50,50,230);
        int blue=IdealFirelight.target(m,0xff527073,230,50,50,230);
        assert (gold>>8&255)>145&&(gold&255)<145;
        assert (blue>>8&255)<145&&(blue&255)>145;
    }
    private static void checkMist(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int n=y*100/h;
                art[y*w+x]=n<4?0xff282a2c:n<37?0xffddddda:n<62?0xff72828f
                    :n<95?0xffb7b5b3:0xffd0a5a0;
            }
            int route=IdealMist.route(art,w,0,0,w,h);
            assert route==1:"mid-key mist";
            int[] deep=art.clone();
            for(int y=h*4/100;y<h*10/100;y++)for(int x=0;x<w;x++)deep[y*w+x]=0xff282a2c;
            assert IdealMist.route(deep,w,0,0,w,h)==7:"shadowed mist";
            for(int col:new int[]{0xff72828f,0xffddddda}){
                int[] neg=art.clone();
                for(int i=0;i<neg.length;i++)if(neg[i]==col)neg[i]=0xff909090;
                assert IdealMist.route(neg,w,0,0,w,h)==0;
            }
            art[0]=0xff000000;art[1]=0xffffffff;
            byte[] raw=IdealMist.raster(art.clone(),ideal,route);
            assert Vision.ink(raw,0)==0&&Vision.ink(raw,1)==1;
        }
        int m=Ultra.rgb(150,145,145);
        assert IdealMist.target(m,0xff808080,50,230,6)==m;
        assert IdealMist.target(m,0xffffffff,50,230,6)==m;
        int cool=IdealMist.target(m,0xff72828f,50,230,6);
        assert (cool>>8&255)<145&&(cool&255)>145;
    }
    private static void checkGemPortrait(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int n=y*100/h;
                art[y*w+x]=n<25?0xff281955:n<40?0xff643c96:n<60?0xffac7d6e
                    :n<75?0xffdcdcdc:0xff96afcd;
            }
            assert IdealGemPortrait.accepts(art,w,0,0,w,h):"gem-like violet warm composition";
            for(int mode=0;mode<3;mode++){
                int[] neg=art.clone();
                for(int i=0;i<neg.length;i++){
                    int c=neg[i];
                    if(mode==0&&(c==0xff281955||c==0xff643c96||c==0xff96afcd)
                      ||mode==1&&c==0xffac7d6e||mode==2&&c==0xffdcdcdc)neg[i]=0xff909090;
                }
                assert !IdealGemPortrait.accepts(neg,w,0,0,w,h);
            }
            art[0]=0xff000000;art[1]=0xffffffff;
            byte[] raw=IdealGemPortrait.raster(art.clone(),ideal);
            assert Vision.ink(raw,0)==0&&Vision.ink(raw,1)==1;
        }
        int m=Ultra.rgb(150,145,145);
        assert IdealGemPortrait.target(m,0xff808080,230,50,50,230)==m;
        assert IdealGemPortrait.target(m,0xffffffff,230,50,50,230)==m;
        int violet=IdealGemPortrait.target(m,0xff643c96,230,50,50,230);
        assert (violet>>8&255)<145&&(violet&255)>145;
    }
    private static void checkFestive(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int n=y*100/h;
                art[y*w+x]=n<22?0xffbe2d28:n<47?0xffe6b464:n<57?0xffebcdbb
                    :n<67?0xff91becd:0xfff1f1f1;
            }
            assert IdealFestive.route(art,w,0,0,w,h,2)==21;
            assert IdealFestive.route(art,w,0,0,w,h,4)==11;
            assert IdealFestive.route(art,w,0,0,w,h,6)==0;
            for(int col:new int[]{0xff91becd,0xffe6b464}){
                int[] neg=art.clone();
                for(int i=0;i<neg.length;i++)if(neg[i]==col)neg[i]=0xff909090;
                assert IdealFestive.route(neg,w,0,0,w,h,2)==0;
            }
            art[0]=0xff000000;art[1]=0xffffffff;
            byte[] raw=IdealFestive.raster(art.clone(),ideal,2,21);
            assert Vision.ink(raw,0)==0&&Vision.ink(raw,1)==1;
        }
        int m=Ultra.rgb(150,145,145);
        assert IdealFestive.target(m,0xff808080,50,230,21)==m;
        assert IdealFestive.target(m,0xffffffff,50,230,21)==m;
        int cool=IdealFestive.target(m,0xff91becd,50,230,21);
        assert (cool>>8&255)<145&&(cool&255)>145;
    }
    private static void checkWarmWood(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int n=y*100/h;
                art[y*w+x]=n<10?0xff2d2319:n<45?0xffeaeaea:n<65?0xffd2be9b
                    :n<90?0xff9b917d:0xff909090;
            }
            assert IdealWarmWood.accepts(art,w,0,0,w,h):"muted warm highlights";
            int[] neg=art.clone();
            for(int i=0;i<neg.length;i++)if(neg[i]==0xffd2be9b||neg[i]==0xff9b917d)neg[i]=0xff909090;
            assert !IdealWarmWood.accepts(neg,w,0,0,w,h);
            neg=art.clone();for(int i=0;i<neg.length;i++)if(neg[i]==0xffeaeaea)neg[i]=0xff101010;
            assert !IdealWarmWood.accepts(neg,w,0,0,w,h);
            art[0]=0xff000000;art[1]=0xffffffff;
            byte[] raw=IdealWarmWood.raster(art.clone(),ideal,0);
            assert Vision.ink(raw,0)==0&&Vision.ink(raw,1)==1;
        }
        int m=Ultra.rgb(150,145,145);
        assert IdealWarmWood.target(m,0xff808080,230,50,50,230)==m;
        assert IdealWarmWood.target(m,0xffffffff,230,50,50,230)==m;
        int tan=IdealWarmWood.target(m,0xffd2be9b,230,50,50,230);
        assert (tan>>8&255)>145&&(tan&255)<145;
    }
    private static void checkNeonGlow(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int n=y*100/h;
                art[y*w+x]=n<45?0xff3c0f7d:n<75?0xff7828dc:n<90?0xfff6f6f6:0xffc8309a;
            }
            assert IdealNeonGlow.accepts(art,w,0,0,w,h):"neon mixed violet";
            int[] neg=art.clone();
            for(int i=0;i<neg.length;i++)if(neg[i]==0xfff6f6f6)neg[i]=0xff909090;
            assert !IdealNeonGlow.accepts(neg,w,0,0,w,h);
            neg=art.clone();
            for(int i=0;i<neg.length;i++)if(neg[i]==0xff3c0f7d||neg[i]==0xff7828dc)neg[i]=0xff909090;
            assert !IdealNeonGlow.accepts(neg,w,0,0,w,h);
            art[0]=0xff000000;art[1]=0xffffffff;
            byte[] raw=IdealNeonGlow.raster(art.clone(),ideal);
            assert Vision.ink(raw,0)==0&&Vision.ink(raw,1)==1;
            for(int i=0;i<art.length;i++)if(Quality.luma(art[i])<64)assert Vision.ink(raw,i)!=1;
        }
    }
    private static void checkMoonlight(){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int n=y*100/h;
                art[y*w+x]=n<22?0xff323755:n<47?0xffeeeeee:n<63?0xffa8a0ba
                    :n<75?0xffaf8fa0:n<87?0xffb46478:0xff909090;
            }
            assert IdealMoonlight.accepts(art,w,0,0,w,h):"muted lavender and navy";
            for(int col:new int[]{0xff323755,0xffb46478,0xffeeeeee}){
                int[] neg=art.clone();
                for(int i=0;i<neg.length;i++)if(neg[i]==col)neg[i]=0xff909090;
                assert !IdealMoonlight.accepts(neg,w,0,0,w,h);
            }
            art[0]=0xff000000;art[1]=0xffffffff;
            byte[] raw=IdealMoonlight.raster(art.clone(),ideal);
            assert Vision.ink(raw,0)==0&&Vision.ink(raw,1)==1;
        }
        int m=Ultra.rgb(150,145,145);
        assert IdealMoonlight.target(m,0xff808080,50,230,230,50)==m;
        assert IdealMoonlight.target(m,0xffffffff,50,230,230,50)==m;
        int navy=IdealMoonlight.target(m,0xff323755,50,230,230,50);
        assert (navy>>8&255)<145&&(navy&255)>145;
    }
    private static void checkVioletSky(){
        int prev=0;
        for(int y=0;y<=255;y++){
            int transformed=IdealVioletSky.target(Ultra.rgb(y,y,y))&255;
            assert transformed>=prev:"monotone sky shoulder";
            if(y<=55||y==255)assert transformed==y;
            prev=transformed;
        }
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,150,300,600}){
            int h=w*4/3;int[] art=new int[w*h];
            for(int c:new int[]{0xff08080b,0xff666666,0xff202080,0xffe5b45d,0xff92b0d0}){
                Arrays.fill(art,c);assert IdealVioletSky.route(art,w,0,0,w,h)==0;
            }
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                int step=x*15/w;
                art[y*w+x]=y<h*3/4?Ultra.rgb(110+step,70+step,220):Ultra.rgb(215,185+step,250);
            }
            int route=IdealVioletSky.route(art,w,0,0,w,h);assert route>0;
            int glint=(h/4)*w+w/2;art[glint]=0xffffffff;art[0]=0xff000000;
            byte[] result=IdealVioletSky.raster(art.clone(),ideal,route);
            assert Vision.ink(result,glint)==1&&Vision.ink(result,0)==0;
        }
    }
    private static void checkUniform(){
        int w=120,h=160;int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int band=x/12;
            src[y*w+x]=band<3?(band==0?0xffaaaaaa:0xffdedede):band<5?0xffd4b99a:band<7?0xfff3c86d:band==7?0xff435a91:band==8?0xff85c3e0:0xff9ea0a2;
        }
        assert IdealUniform.accepts(src,w,0,0,w,h);
        int[][] pal=new int[6][3];Panel ideal=Skipper.ideal();
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        int t=0xff807f7f;
        for(int route:new int[]{2,4}){
            for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xffddbb99})
                assert IdealUniform.target(t,c,pal,route)==t;
            assert IdealUniform.target(t,0xff435a91,pal,route)!=t;
            assert IdealUniform.target(t,0xff85c3e0,pal,route)!=t;
        }
        Arrays.fill(src,0xff808080);
        assert !IdealUniform.accepts(src,w,0,0,w,h);
    }
    private static void checkCloudSky(){
        int w=120,h=160;int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int band=x/12;
            src[y*w+x]=band<5?0xff245caa:band<7?0xff8cb9ec:band<9?0xffc9e2f8:0xff317830;
        }
        assert IdealCloudSky.accepts(src,w,0,0,w,h);
        int t=0xff807f7f;
        for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xffddbb99,0xff317830})
            assert IdealCloudSky.target(t,c)==t;
        assert IdealCloudSky.target(t,0xff245caa)!=t;
        assert (IdealCloudSky.target(t,0xffc9e2f8)&0xff0000)>(t&0xff0000);
        Arrays.fill(src,0xff24417a);
        assert !IdealCloudSky.accepts(src,w,0,0,w,h);
    }
    private static void checkPaperPortrait(){
        int w=120,h=160;int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int band=x/12;
            src[y*w+x]=band<6?0xfff8f8f8:band<8?0xffcbd2df:band==8?0xffeed8d5:0xffb9b9b9;
        }
        assert IdealPaperPortrait.route(src,w,0,0,w,h)==2;
        int[][] pal=new int[6][3];Panel ideal=Skipper.ideal();
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        int t=0xffb07880;
        for(int route:new int[]{1,2}){
            for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xfff8f8f8})
                assert IdealPaperPortrait.target(t,c,pal,route)==t;
            assert IdealPaperPortrait.target(t,0xffcbd2df,pal,route)!=t;
        }
        Arrays.fill(src,0xfff8f8f8);assert IdealPaperPortrait.route(src,w,0,0,w,h)==0;
    }
    private static void checkOlivePortrait(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<2)return Ultra.rgb(44+d,40+d,35+d);
                if(band<7)return Ultra.rgb(154+d,140+d,65+d);
                if(band<10)return Ultra.rgb(170+d,115+d,105+d);
                if(band<13)return Ultra.rgb(209+d,180+d,157+d);
                if(band<18)return Ultra.rgb(232+d,230+d,228+d);
                return Ultra.rgb(220+d,175+d,182+d);
            });
            assert IdealGold.acceptsOlivePortrait(src,w,h):"warm scene with true olive material";
            for(int i=0;i<src.length;i++)if(IdealGold.olivePortraitMask(src[i])>0)src[i]=0xffd8b08a;
            assert !IdealGold.acceptsOlivePortrait(src,w,h):"no olive negative";
        }
        assert IdealGold.olivePortraitMask(0xff9a8d41)>0;
        assert IdealGold.olivePortraitMask(0xffd8b08a)==0;
        assert IdealGold.olivePortraitMask(0xff285f70)==0;
    }
    private static void checkSnowRim(){
        for(int w:new int[]{120,300,600,1200})for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
            int h=w*4/3;
            int[] src=SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
                if(band<2)return Ultra.rgb(32+d,41+d,52+d);
                if(band<7)return Ultra.rgb(65+d,98+d,137+d);
                if(band<9)return Ultra.rgb(88+d,118+d,123+d);
                if(band<12)return Ultra.rgb(160+d,164+d,169+d);
                if(band<19)return Ultra.rgb(227+d,229+d,231+d);
                return Ultra.rgb(132+d,134+d,139+d);
            });
            assert IdealCoolRim.acceptsSnowRim(src,w,h):"blue material with neutral light";
            for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<185)src[i]=0xffe0e0e0;
            assert !IdealCoolRim.acceptsSnowRim(src,w,h):"very high-key negative";
        }
        assert IdealCoolRim.snowRimBlueMask(0xff3668a0)>0;
        assert IdealCoolRim.snowRimBlueMask(0xffb7ad94)==0;
        assert IdealCoolRim.snowRimNeutralMask(0xffccced2)>0;
        assert IdealCoolRim.snowRimNeutralMask(0xff376bb0)==0;
    }
    private static void checkCoolRim(){
        int w=120,h=160;int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int band=x/12;
            src[y*w+x]=band<2?0xff30383c:band<4?0xffebeced:band<6?0xffa3b7c7:band==6?0xffaab4bd:band<9?0xff43759b:0xffb0b0b0;
        }
        assert IdealCoolRim.route(src,w,0,0,w,h)==1;
        int[][] pal=new int[6][3];Panel ideal=Skipper.ideal();
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        int t=0xff807f7f;
        for(int route:new int[]{1,2}){
            for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xffddbb99})
                assert IdealCoolRim.target(t,c,pal,route)==t;
            assert IdealCoolRim.target(t,0xff43759b,pal,route)!=t;
        }
        Arrays.fill(src,0xff808080);assert IdealCoolRim.route(src,w,0,0,w,h)==0;
    }
    private static void checkWarmCoolCity(){
        int w=120,h=160;int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int band=x/12;
            src[y*w+x]=band<2?0xff173c80:band<7?0xff2876ac:band==7?0xff85d8f0:band==8?0xffe88a34:0xff704428;
        }
        assert IdealWarmCoolCity.accepts(src,w,0,0,w,h);
        int[][] pal=new int[6][3];Panel ideal=Skipper.ideal();
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        int t=0xff807f7f;
        for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xff307530})
            assert IdealWarmCoolCity.target(t,c,pal)==t;
        assert IdealWarmCoolCity.target(t,0xff2876ac,pal)!=t;
        assert IdealWarmCoolCity.target(t,0xffe88a34,pal)!=t;
        Arrays.fill(src,0xff2876ac);assert !IdealWarmCoolCity.accepts(src,w,0,0,w,h);
    }
    private static void checkAutumnLight(){
        int w=120,h=160;int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int band=x/12;
            src[y*w+x]=band==0?0xff292b3d:band<4?0xffefd28d:band<6?0xffd7b79a:band<8?0xffa64c4c:band==8?0xffb0adaa:0xffe7e5cf;
        }
        assert IdealAutumnLight.accepts(src,w,0,0,w,h);
        int[][] pal=new int[6][3];Panel ideal=Skipper.ideal();
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        int t=0xff807f7f;
        for(int route:new int[]{2,4,6}){
            for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xff307530})
                assert IdealAutumnLight.target(t,c,pal,route)==t;
            assert IdealAutumnLight.target(t,0xffefd28d,pal,route)!=t;
        }
        // Predominantly crimson art should keep its existing transport.
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)src[y*w+x]=x<66?0xffa64c4c:x<78?0xff292b3d:x<108?0xffefd28d:0xffd7b79a;
        assert !IdealAutumnLight.accepts(src,w,0,0,w,h);
        Arrays.fill(src,0xffefd28d);assert !IdealAutumnLight.accepts(src,w,0,0,w,h);
    }
    private static void checkAquaGold(){
        int w=120,h=160;int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int band=x/12;
            src[y*w+x]=band<4?0xff95d1ed:band<6?0xff4198dd:band<8?0xffebcd76:band==8?0xffcf433d:0xffe8e7de;
        }
        assert IdealAquaGold.route(src,w,0,0,w,h,2)==2;
        assert IdealAquaGold.route(src,w,0,0,w,h,4)==3;
        int[][] pal=new int[6][3];Panel ideal=Skipper.ideal();
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        int t=0xff807f7f;
        for(int mode:new int[]{1,2,3}){
            for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xffcf433d,0xffebcd76})
                assert IdealAquaGold.target(t,c,pal,mode)==t;
            assert IdealAquaGold.target(t,0xff79c4d8,pal,mode)!=t;
        }
        Arrays.fill(src,0xff79c4d8);assert IdealAquaGold.route(src,w,0,0,w,h,2)==0;
    }
    private static void checkVioletReflection(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff30343d,0xffe0e1e7,0xffe0e1e7,0xff4b6eab,0xff4b6eab,0xff4b6eab,0xff9284c4,0xff9284c4,0xff587ab9,0xffa0a0a0};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealVioletReflection.accepts(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealVioletReflection.accepts(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xffac7651}){
            int t=ideal.mapped(IdealLight.target(c));
            assert IdealVioletReflection.target(t,c,palette)==t;
        }
        for(int c:new int[]{0xff4b6eab,0xff9284c4}){
            int t=ideal.mapped(IdealLight.target(c));
            assert IdealVioletReflection.target(t,c,palette)!=t;
        }
    }
    private static void checkMixedContrast(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff632831,0xff373c43,0xffe0dfe3,0xffe0dfe3,0xff4393c3,0xff4393c3,0xff5274b8,0xffa4784a,0xff9a9a9a,0xff7b758c};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealShadow.mixedContrast(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealShadow.mixedContrast(pixels,w,0,0,w,h);
    }
    private static void checkSunlitLavender(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xffdfdce3,0xffdfdce3,0xffdfdce3,0xffe4d1c1,0xffc39d76,0xffd1b188,0xffd8bca2,0xff9d8bc8,0xff8399bd,0xffa9a7a8};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealSunlitLavender.accepts(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealSunlitLavender.accepts(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xffd1b188}){
            int t=ideal.mapped(IdealLight.target(c));
            assert IdealSunlitLavender.tune(t,c,palette)==t;
        }
        int c=0xff9d8bc8,t=ideal.mapped(IdealLight.target(c));
        assert IdealSunlitLavender.tune(t,c,palette)!=t;
    }
    private static void checkNeutralWash(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xffb8b8b8,0xffd0d0d0,0xffe0e0e0,0xff9e9f9d,0xffa5a6a4,0xffa5b1b9,0xffb0b7c2,0xff989f8e,0xff8b958b,0xffc2c4bf};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealNeutralWash.accepts(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealNeutralWash.accepts(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xffa51b13,0xff3048dd}){
            int t=ideal.mapped(IdealLight.target(c));
            assert IdealNeutralWash.target(t,c,palette)==t;
        }
        int c=0xffa5b1b9,t=ideal.mapped(IdealLight.target(c));
        assert IdealNeutralWash.target(t,c,palette)!=t;
    }
    private static void checkCoolShadowInk(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff141e29,0xff243646,0xff7d91a3,0xff8496a8,0xffe8e7e8,0xffd0d0cf,0xffefddd7,0xffd9c1bf,0xffbfc2c8,0xffaaa9ab};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealCoolShadowInk.accepts(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealCoolShadowInk.accepts(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xffe5bd3a,0xfff6e8db,0xffffd050}){
            assert IdealCoolShadowInk.mask(c)==0;
            float[] coords={palette[2][0],palette[2][1],palette[2][2]};
            assert IdealCoolShadowInk.choose(2,c,coords,palette,0)==2;
        }
        int c=0xff253b51;
        float[] coords={palette[2][0],palette[2][1],palette[2][2]};
        assert IdealCoolShadowInk.choose(2,c,coords,palette,IdealCoolShadowInk.mask(c))!=2;
    }
    private static void checkLowCoolInk(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff20323f,0xff20323f,0xff324657,0xff4c7185,0xff5c7b89,0xff6e8493,0xffa6a9ac,0xff888989,0xff9c9d9f,0xffc7d6dc};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealCoolShadowInk.acceptsLow(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealCoolShadowInk.acceptsLow(pixels,w,0,0,w,h);
    }
    private static void checkNeutralPigment(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xffa7a5a8,0xffbbb8bb,0xffd8d1d3,0xffede8eb,0xffa8b1bb,0xff737b81,0xffc4bfc0,0xffbdb1a4,0xffa3a9af,0xffc0c4c8};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealNeutralPigment.accepts(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealNeutralPigment.accepts(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xffe1a634,0xffd73d33,0xff5891e3}){
            assert IdealNeutralPigment.mask(c)==0;
            int v=ideal.mapped(IdealLight.target(c));
            assert IdealNeutralPigment.target(v,c,palette,0)==v;
        }
        int c=0xffa7a5a8,v=ideal.mapped(IdealLight.target(c));
        assert IdealNeutralPigment.mask(c)>0;
        assert IdealNeutralPigment.target(v,c,palette,IdealNeutralPigment.mask(c))!=v;
    }
    private static void checkExtendedNeutralPigment(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff34363b,0xff303a46,0xff252a39,0xff74777b,0xff828b95,0xff999b9b,0xffa1a4a8,0xffa3a5a8,0xffa5a7a9,0xffd1d0d4};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealNeutralPigment.acceptsExtended(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealNeutralPigment.acceptsExtended(pixels,w,0,0,w,h);
        // Textured neutral fabric with light and midtone structure.
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)
            pixels[y*w+x]=y<36?(((x+y)&1)==0?0xff9b9cae:0xffc5c5c5):y<72?0xffdedee0:0xff9296a4;
        assert IdealNeutralPigment.acceptsExtended(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xffe8b49c);
        assert !IdealNeutralPigment.acceptsExtended(pixels,w,0,0,w,h);
    }
    private static void checkWhiteGuard(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff15212d,0xff26333b,0xff34353e,0xff414448,0xffa5a6a9,0xff939597,0xff7b7f82,0xffb8b6b7,0xffd4d2d5,0xffe4dfe1};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealShadow.acceptsWhiteGuard(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealShadow.acceptsWhiteGuard(pixels,w,0,0,w,h);
    }
    private static void checkCoolNightInk(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff162639,0xff203044,0xff283f57,0xff385d79,0xff447685,0xff386d8c,0xff59899c,0xff6c587f,0xff777483,0xffdce0e8};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealShadow.acceptsCoolNight(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xffaa803a);
        assert !IdealShadow.acceptsCoolNight(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xffffffff,0xffe5c7ac,0xffe1a634,0xffd73d33}){
            assert IdealShadow.coolNightMask(c)==0;
            int v=ideal.mapped(IdealLight.target(c));
            assert IdealShadow.coolNightTarget(v,c,palette,0)==v;
            assert IdealShadow.protectCoolNight(1,c,new float[]{palette[1][0],palette[1][1],palette[1][2]},palette,0)==1;
        }
        int c=0xff203044;float m=IdealShadow.coolNightMask(c);
        assert m>0;
        assert IdealShadow.protectCoolNight(2,c,new float[]{(palette[2][0]+palette[4][0])*.5f,(palette[2][1]+palette[4][1])*.5f,(palette[2][2]+palette[4][2])*.5f},palette,m)!=2;
    }
    private static void checkDeepNavyInk(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff101423,0xff172034,0xff14213a,0xff1a253d,0xff202c42,0xff26324b,0xff30415d,0xff455073,0xff606a89,0xffc3c6d0};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealShadow.acceptsDeepNavy(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff116b75);
        assert !IdealShadow.acceptsDeepNavy(pixels,w,0,0,w,h);
        assert IdealShadow.deepNavyMask(0xff203044)>IdealShadow.deepNavyMask(0xff1e6065);
        assert IdealShadow.deepNavyMask(0xffffffff)==0;
        assert IdealShadow.deepNavyMask(0xffe4b03a)==0;
    }
    private static void checkRichFestiveGold(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xffe5a34d,0xffeaa957,0xffe69243,0xffdf9a45,0xffd64d43,0xffd84e52,0xfff5d0bb,0xfff3cab7,0xff8fc9e1,0xffe8edf3};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealFestive.richGold(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xffbbaaba);
        assert !IdealFestive.richGold(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xffffffff,0xffd45451,0xff76bbdd,0xff24232b}){
            assert IdealFestive.richGoldMask(c)==0;
            int t=ideal.mapped(IdealLight.target(c));
            assert IdealFestive.richGoldTarget(t,c,palette)==t;
        }
        int c=0xffeca546,t=ideal.mapped(IdealLight.target(c));
        assert IdealFestive.richGoldMask(c)>0;
        assert IdealFestive.richGoldTarget(t,c,palette)!=t;
        assert IdealWarmToneInk.mask(c)==0;
        // Warm gradient: the rich-festive refinement should reduce conspicuous dark and cool
        // pigment without affecting neutral, cool or high-saturation controls.
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int l=y*65/h+141;
            pixels[y*w+x]=Ultra.rgb(l+31,l,l-13);
        }
        byte[] base=IdealFestive.raster(pixels.clone(),ideal,2,21,false,false);
        byte[] tuned=IdealFestive.raster(pixels.clone(),ideal,2,21,false,true);
        int baseDark=0,tunedDark=0,baseSpecks=0,tunedSpecks=0;
        for(int i=0;i<pixels.length;i++){
            int a=Vision.ink(base,i),b=Vision.ink(tuned,i);
            if(a==0)baseDark++;
            if(b==0)tunedDark++;
            if(a==0||a==4||a==5)baseSpecks++;
            if(b==0||b==4||b==5)tunedSpecks++;
        }
        assert baseDark>0&&tunedDark<baseDark&&tunedSpecks<baseSpecks;
        for(int control:new int[]{0xff202226,0xff808080,0xffffffff,0xff659abc,0xffd23435}){
            Arrays.fill(pixels,control);
            assert Arrays.equals(IdealFestive.raster(pixels.clone(),ideal,2,21,false,false),
                IdealFestive.raster(pixels.clone(),ideal,2,21,false,true));
        }
    }
    private static void checkSaturatedBlue(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff2d6eac,0xff3379b6,0xff367bb0,0xff4e99dd,0xff3c75c0,0xff436ad0,0xff526ec3,0xff3f58ac,0xffa6d5f5,0xffd8e9f4};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealTone.saturatedBlue(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff338a94);
        assert !IdealTone.saturatedBlue(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xffffffff,0xffe5ae3a,0xffd43b42,0xff50aa42}){
            assert IdealTone.saturatedBlueMask(c)==0;
            int t=ideal.mapped(c);
            assert IdealTone.saturatedBlueTarget(t,c,palette,0)==t;
        }
        int c=0xff386ebc,t=ideal.mapped(c);float m=IdealTone.saturatedBlueMask(c);
        assert m>0;
        assert IdealTone.saturatedBlueTarget(t,c,palette,m)!=t;
    }
    private static void checkWarmBeamInk(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff15283d,0xff203c5a,0xff24435f,0xff2c5777,0xff547aa2,0xff697aa6,0xffa55a37,0xffd9a85f,0xffedc88a,0xffe8e0d0};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealShadow.acceptsWarmBeam(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff508b55);
        assert !IdealShadow.acceptsWarmBeam(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xffffffff,0xffd43b42,0xff304f83,0xff308848}){
            assert IdealShadow.warmBeamGoldMask(c)==0;
        }
        int c=0xffe8bc76,t=ideal.mapped(c);
        assert IdealShadow.warmBeamGoldMask(c)>0;
        assert IdealShadow.warmBeamTarget(t,c,palette,0)!=t;
    }
    private static void checkSunlitDay(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xffe7c393,0xffe4c2a6,0xffb5c76e,0xff89c8e2,0xffa8e0f2,0xffd9e1d6,0xffdbe3dd,0xff9ea7ab,0xffe0c5af,0xffbfaf9e};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealSunlitDay.accepts(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff80a944);
        assert !IdealSunlitDay.accepts(pixels,w,0,0,w,h);
    }
    private static void checkWaterShadowInk(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xff31414e,0xff293a48,0xff24313c,0xff202e40,0xff273943,0xff293d49,0xff32522c,0xff697e4c,0xff8ba477,0xffc8d8d0};
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int c=bands[y/12];
            if(y>=36&&y<60&&((x+y)&1)==0)c=0xff566c7a;
            pixels[y*w+x]=c;
        }
        assert IdealWaterShadowInk.accepts(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff80a944);
        assert !IdealWaterShadowInk.accepts(pixels,w,0,0,w,h);
        assert IdealWaterShadowInk.mask(0xff203044)>IdealWaterShadowInk.mask(0xff32522c);
        assert IdealWaterShadowInk.mask(0xffffffff)==0;
    }
    private static void checkSatinMidtone(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xff141c2f,0xff151d31,0xff121a2f,0xff161e34,0xff171f36,0xff283347,0xff585970,0xff616279,0xff536386,0xffd8b9b0};
        for(int y=0;y<h;y++)Arrays.fill(src,y*w,(y+1)*w,bands[y*10/h]);
        assert IdealShadow.acceptsSatinMidtone(src,w,0,0,w,h);
        assert IdealShadow.satinMask(0xff111821,0)==0;
        assert IdealShadow.satinMask(0xffffffff,0)==0;
        assert IdealShadow.satinMask(0xffb89b87,0)==0;
        assert IdealShadow.satinMask(0xff616279,0)>IdealShadow.satinMask(0xff616279,32);
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        Look q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(src,0,0,w,h,bank);
        byte[] old=IdealShadow.raster(src.clone(),ideal,false,2,false,false,true,false);
        byte[] expected=IdealShadow.raster(src.clone(),ideal,false,2,false,false,true,false,false,false,true);
        assert Arrays.equals(expected,q.renderColor(src.clone(),bank,Studio.PAPER)):"satin midtone route";
        int priorBlack=0,afterBlack=0;
        for(int y=h*7/10+4;y<h*8/10-4;y++)for(int x=4;x<w-4;x++){
            int i=y*w+x;if(Vision.ink(old,i)==0)priorBlack++;if(Vision.ink(expected,i)==0)afterBlack++;
            assert Vision.ink(expected,i)!=2;
        }
        assert afterBlack<priorBlack:"satin black ink";
        q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
    }
    private static void checkBlueTwilight(){
        int w=120,h=160;
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        int[] bands={0xff101a2c,0xff152438,0xff24305a,0xff263c68,0xff30456e,0xff405b86,0xff4762a7,0xff5365a5,0xff2d3b6f,0xff12192b};
        for(int parent:new int[]{0,2}){
            int[] src=new int[w*h];
            int[] colors=bands.clone();
            if(parent==2){colors[2]=0xff26324b;colors[3]=0xff30405a;}
            for(int y=0;y<h;y++)Arrays.fill(src,y*w,(y+1)*w,colors[y*10/h]);
            assert IdealShadow.acceptsBlueTwilight(src,w,0,0,w,h);
            assert IdealShadow.route(src,w,0,0,w,h)==parent;
            byte[] old=IdealShadow.raster(src.clone(),ideal,true,parent);
            byte[] tuned=IdealShadow.raster(src.clone(),ideal,true,parent==2?6:7);
            int beforeBlue=0,afterBlue=0,beforeStray=0,afterStray=0;
            for(int i=0;i<src.length;i++){
                int a=Vision.ink(old,i),b=Vision.ink(tuned,i);
                if(a==4)beforeBlue++;if(b==4)afterBlue++;
                if(a==2||a==3||a==5)beforeStray++;
                if(b==2||b==3||b==5)afterStray++;
                if(Quality.luma(src[i])<64)assert b!=1;
            }
            assert afterBlue>beforeBlue&&afterStray<beforeStray;
            Look q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(src,0,0,w,h,bank);
            assert Arrays.equals(tuned,q.renderColor(src.clone(),bank,Studio.PAPER));
            q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
            assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
            for(int color:new int[]{0xff104e54,0xff34b5b8,0xffeaca80,0xffeeefef,0xff202020,0xff452532}){
                int[] neg=src.clone();Arrays.fill(neg,color);
                assert !IdealShadow.acceptsBlueTwilight(neg,w,0,0,w,h);
                assert IdealShadow.blueTwilightMask(color)==0;
            }
        }
    }
    private static void checkBrightNeutralPigment(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xff26303a,0xff8794a8,0xffbac3cc,0xffd9dbdc,0xffe9eaeb,
            0xfff1f1f1,0xffececec,0xfffafafa,0xffefcec2,0xffd9d9d9};
        for(int y=0;y<h;y++)Arrays.fill(src,y*w,(y+1)*w,bands[y*10/h]);
        src[0]=0xff000000;src[1]=0xffffffff;
        assert IdealNeutralPigment.accepts(src,w,0,0,w,h);
        assert IdealNeutralPigment.acceptsBrightNeutral(src,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        byte[] old=IdealNeutralPigment.raster(src.clone(),ideal);
        byte[] tuned=IdealNeutralPigment.raster(src.clone(),ideal,true);
        int beforeBlack=0,afterBlack=0,beforeBlue=0,afterBlue=0,beforeYellow=0,afterYellow=0;
        for(int i=0;i<src.length;i++){
            int c=src[i],a=Vision.ink(old,i),b=Vision.ink(tuned,i);
            if(Quality.luma(c)<64)assert b!=1;
            if((c&255)-(c>>16&255)<20)continue;
            if(a==0)beforeBlack++;if(b==0)afterBlack++;
            if(a==4)beforeBlue++;if(b==4)afterBlue++;
            if(a==2)beforeYellow++;if(b==2)afterYellow++;
        }
        assert afterBlack<beforeBlack&&afterBlue>beforeBlue&&afterYellow<beforeYellow;
        assert Vision.ink(tuned,0)==0&&Vision.ink(tuned,1)==1;
        Look q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(tuned,q.renderColor(src.clone(),bank,Studio.PAPER));
        q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
        for(int color:new int[]{0xff203044,0xffd75833,0xff285c84,0xffb7a3cb,0xffffffff}){
            int[] neg=src.clone();Arrays.fill(neg,color);
            assert !IdealNeutralPigment.acceptsBrightNeutral(neg,w,0,0,w,h);
        }
        for(int c:new int[]{0xff000000,0xffffffff,0xffe5c7ae,0xffdc6250})
            assert IdealNeutralPigment.brightCoolMask(c)==0;
    }
    private static void checkFestivalNight(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xff14182a,0xff20273b,0xff33334a,0xff465d9c,0xff5751a7,
            0xff9ca2da,0xff56547c,0xffa84945,0xfff1be78,0xff7f697c};
        for(int y=0;y<h;y++)Arrays.fill(src,y*w,(y+1)*w,bands[y*10/h]);
        assert IdealGemPortrait.acceptsFestivalNight(src,w,0,0,w,h);
        assert IdealGemPortrait.nightBlueMask(0xff465d9c)>.2f;
        assert IdealGemPortrait.nightBlueMask(0xfff1be78)==0;
        assert IdealGemPortrait.nightGoldMask(0xfff1be78)>.2f;
        assert IdealGemPortrait.nightGoldMask(0xff465d9c)==0;
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        byte[] a=IdealShadow.raster(src.clone(),ideal,true,1,false,false,false,false,false,false,false,false,false,true);
        byte[] b=IdealGemPortrait.raster(src.clone(),ideal,true);
        for(int i=0;i<src.length;i++){
            if(Quality.luma(src[i])<64){assert Vision.ink(a,i)!=1;assert Vision.ink(b,i)!=1;}
            if(IdealGemPortrait.nightBlueMask(src[i])>.6f){assert Vision.ink(a,i)!=2;assert Vision.ink(b,i)!=2;}
        }
        Look q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
        for(int color:new int[]{0xff000000,0xfff1e8dd,0xff465d9c,0xffe7b6a0,0xff60813b}){
            Arrays.fill(src,color);assert !IdealGemPortrait.acceptsFestivalNight(src,w,0,0,w,h);
        }
    }
    private static void checkBacklitBlue(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xffedefef,0xffeceeef,0xffebeef1,0xffcdd5df,0xffa7bbcb,
            0xff647b98,0xff6f779a,0xff858da9,0xffa0b4cb,0xff8d9aa3};
        for(int y=0;y<h;y++)Arrays.fill(src,y*w,(y+1)*w,bands[y*10/h]);
        assert IdealMist.acceptsBacklitBlue(src,w,0,0,w,h);
        assert IdealMist.backlitBlueMask(0xff647b98,0)>.1f;
        assert IdealMist.backlitBlueMask(0xff647b98,60)==0;
        assert IdealMist.backlitBlueMask(0xffe7b6a0,0)==0;
        assert IdealMist.backlitBlueMask(0xffffffff,0)==0;
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        for(int route:new int[]{0,7}){
            byte[] old=route==0?IdealLight.raster(src.clone(),ideal):IdealMist.raster(src.clone(),ideal,route);
            byte[] tuned=IdealMist.raster(src.clone(),ideal,route,true);
            int beforeBlack=0,afterBlack=0,beforeYellow=0,afterYellow=0;
            for(int i=0;i<src.length;i++)if(IdealMist.backlitBlueMask(src[i],0)>.25f){
                int a=Vision.ink(old,i),b=Vision.ink(tuned,i);
                if(a==0)beforeBlack++;if(b==0)afterBlack++;
                if(a==2)beforeYellow++;if(b==2)afterYellow++;
            }
            assert afterBlack<beforeBlack;
            assert afterYellow<=beforeYellow;
        }
        Look q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
        for(int color:new int[]{0xff000000,0xfff1e8dd,0xff647b98,0xffe7b6a0,0xff60813b}){
            Arrays.fill(src,color);assert !IdealMist.acceptsBacklitBlue(src,w,0,0,w,h);
        }
    }
    private static void checkFestivalViolet(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xfff7f7f7,0xfff7f7f7,0xffedccde,0xffedccde,0xffd7badf,
            0xffd7badf,0xffe8b98c,0xffb55247,0xff9863ce,0xff333139};
        for(int y=0;y<h;y++)Arrays.fill(src,y*w,(y+1)*w,bands[y*10/h]);
        assert IdealBrightMixed.acceptsFestivalViolet(src,w,0,0,w,h);
        assert IdealBrightMixed.festivalVioletMask(0xff9863ce)>.5f;
        assert IdealBrightMixed.festivalVioletMask(0xffe8b98c)==0;
        assert IdealBrightMixed.festivalVioletMask(0xffb55247)==0;
        assert IdealBrightMixed.festivalVioletMask(0xffffffff)==0;
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        for(boolean baseOnly:new boolean[]{false,true}){
            byte[] old=baseOnly?IdealLight.raster(src.clone(),ideal):IdealBrightMixed.raster(src.clone(),ideal);
            byte[] tuned=IdealBrightMixed.raster(src.clone(),ideal,false,true,baseOnly);
            assert !Arrays.equals(old,tuned);
            int a=0,b=0;
            for(int i=0;i<src.length;i++){
                if(Quality.luma(src[i])<64)assert Vision.ink(tuned,i)!=1;
                if(IdealBrightMixed.festivalVioletMask(src[i])>.1f){
                    int oi=Vision.ink(old,i),ti=Vision.ink(tuned,i);
                    if(oi==2||oi==5)a++;if(ti==2||ti==5)b++;
                }
            }
            assert b<=a;
        }
        Look q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
        for(int color:new int[]{0xff000000,0xfff1e8dd,0xffbcb4ca,0xffe7b6a0,0xff60813b}){
            Arrays.fill(src,color);assert !IdealBrightMixed.acceptsFestivalViolet(src,w,0,0,w,h);
        }
    }
    private static void checkPaleFabric(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xff252c32,0xff292335,0xff45301e,0xffad9ab9,0xff9590ad,
            0xffcfbed7,0xffece8ec,0xffdcd5e2,0xffe7b6a0,0xffb3a897};
        for(int y=0;y<h;y++)Arrays.fill(src,y*w,(y+1)*w,bands[y*10/h]);
        assert IdealShadow.acceptsPaleFabric(src,w,0,0,w,h);
        assert IdealShadow.paleFabricMask(0xff9590ad,0)>0.7f;
        assert IdealShadow.paleFabricMask(0xff9590ad,42)==0;
        assert IdealShadow.paleFabricMask(0xffe7b6a0,0)==0;
        assert IdealShadow.paleFabricMask(0xff252c32,0)==0;
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        for(boolean forest:new boolean[]{false,true}){
            byte[] old=IdealShadow.raster(src.clone(),ideal,true,1,false,false,false,false,false,forest);
            byte[] tuned=IdealShadow.raster(src.clone(),ideal,true,1,false,false,false,false,false,forest,false,false,true);
            int before=0,after=0;
            for(int i=0;i<src.length;i++){
                if(Quality.luma(src[i])<64)assert Vision.ink(tuned,i)!=1;
                if(IdealShadow.paleFabricMask(src[i],0)>.6f){if(Vision.ink(old,i)==0)before++;if(Vision.ink(tuned,i)==0)after++;}
            }
            assert after<before:"pale fabric black ink";
        }
        Look q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
        for(int color:new int[]{0xff000000,0xfff1e8dd,0xff9590ad,0xffc5bdc0,0xffe7b6a0}){
            Arrays.fill(src,color);assert !IdealShadow.acceptsPaleFabric(src,w,0,0,w,h);
        }
    }
    private static void checkShadedFoliage(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xff20272d,0xff303438,0xff453a29,0xff59462b,0xff5e8648,
            0xffbd823e,0xffb36d38,0xffba8741,0xff958d7d,0xffb6aa98};
        int[] accents={0xff343b41,0xff484c50,0xff282218,0xff786242,0xff41632f,
            0xffd79e56,0xff965322,0xffc4a858,0xffb6ae9e,0xff958977};
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int n=y*10/h;src[y*w+x]=((x+y)&1)==0?bands[n]:accents[n];
        }
        assert IdealShadow.acceptsShadedFoliage(src,w,0,0,w,h);
        assert IdealShadow.route(src,w,0,0,w,h)==1;
        assert IdealShadow.shadedLeafMask(0xff5e8648)>0.5f;
        assert IdealShadow.shadedLeafMask(0xff46618e)==0;
        assert IdealShadow.shadedRustMask(0xffbd823e)>0.5f;
        assert IdealShadow.shadedRustMask(0xff737373)==0;
        assert IdealShadow.shadedLeafMask(0xffffffff)==0;
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        byte[] a=IdealShadow.raster(src.clone(),ideal,true,1,false,false,false,false,false,false,false,true);
        byte[] b=IdealSunset.raster(src.clone(),ideal,true,1,true);
        for(int i=0;i<src.length;i++)if(Quality.luma(src[i])<64){
            assert Vision.ink(a,i)!=1;assert Vision.ink(b,i)!=1;
        }
        Look q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(a,q.renderColor(src.clone(),bank,Studio.PAPER));
        accents[4]=0xffc4a858;bands[9]=0xffb6b1a7;
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){int n=y*10/h;src[y*w+x]=((x+y)&1)==0?bands[n]:accents[n];}
        assert IdealShadow.acceptsShadedFoliage(src,w,0,0,w,h);
        assert IdealSunset.route(src,w,0,0,w,h)==1;
        q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(IdealSunset.raster(src.clone(),ideal,true,1,true),q.renderColor(src.clone(),bank,Studio.PAPER));
        q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
        for(int color:new int[]{0xff181818,0xff779c46,0xffb97d46,0xffadd4e8,0xfff5f5f5}){
            Arrays.fill(src,color);assert !IdealShadow.acceptsShadedFoliage(src,w,0,0,w,h);
        }
    }
    private static void checkWarmVioletMaterial(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xff25313a,0xff352c36,0xffe9be75,0xffc99150,0xffc99150,
            0xffc99150,0xffcfb479,0xffe8cb80,0xffead0c2,0xffecd3c4,0xff676099,
            0xff77708a,0xffba5044,0xfff6f5ef,0xfff7f6ef,0xfff7f7ef,0xffe7e4de,
            0xfff9f9f9,0xffe2e1de,0xffeceae5};
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        for(boolean festive:new boolean[]{false,true}){
            int[] colors=bands.clone();
            if(festive){colors[1]=0xffdae2e4;colors[7]=0xff87b2c5;}
            for(int y=0;y<h;y++)Arrays.fill(src,y*w,(y+1)*w,colors[y*20/h]);
            src[0]=0xff000000;src[1]=0xffffffff;
            assert IdealGold.acceptsWarmViolet(src,w,0,0,w,h);
            int route=IdealGold.route(src,w,0,0,w,h),f=IdealFestive.route(src,w,0,0,w,h,route);
            assert festive?f>0&& !IdealFestive.richGold(src,w,0,0,w,h):f==0&&IdealAutumnLight.accepts(src,w,0,0,w,h);
            byte[] old=festive?IdealFestive.raster(src.clone(),ideal,route,f):IdealAutumnLight.raster(src.clone(),ideal,route);
            byte[] tuned=festive?IdealFestive.raster(src.clone(),ideal,route,f,false,false,true):IdealAutumnLight.raster(src.clone(),ideal,route,true);
            int beforeBlue=0,afterBlue=0,beforeStray=0,afterStray=0;
            for(int i=0;i<src.length;i++){
                int a=Vision.ink(old,i),b=Vision.ink(tuned,i);
                if(Quality.luma(src[i])<64)assert b!=1;
                if(IdealGold.warmVioletMask(src[i])<=.1f)continue;
                if(a==4)beforeBlue++;if(b==4)afterBlue++;
                if(a==2||a==5)beforeStray++;if(b==2||b==5)afterStray++;
            }
            assert afterBlue>beforeBlue&&afterStray<beforeStray;
            assert Vision.ink(tuned,0)==0&&Vision.ink(tuned,1)==1;
            Look q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(src,0,0,w,h,bank);
            assert Arrays.equals(tuned,q.renderColor(src.clone(),bank,Studio.PAPER));
            q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
            assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
        }
        for(int color:new int[]{0xff000000,0xffffffff,0xffe5bc70,0xffe7cbb4,0xff329ab1,0xff7d9f45}){
            Arrays.fill(src,color);
            assert !IdealGold.acceptsWarmViolet(src,w,0,0,w,h);
            assert IdealGold.warmVioletMask(color)==0;
        }
    }
    private static void checkCoolFabric(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xff45556b,0xff445268,0xff6e9eb0,0xffc7ae47,0xffbd5c43,0xffc96b49,0xffbca59d,0xffe7ded8,0xff9fa8b3,0xff817075};
        int[] alt={0xff4b6178,0xff445268,0xff6e9eb0,0xffc7ae47,0xffe8785c,0xffa95333,0xffbca59d,0xffe7ded8,0xff9fa8b3,0xff817075};
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int n=y*10/h;src[y*w+x]=((x+y)&1)==0?bands[n]:alt[n];
        }
        assert IdealBrightMixed.acceptsCoolFabric(src,w,0,0,w,h);
        int[] neg=src.clone();Arrays.fill(neg,0xffcfa23e);
        assert !IdealBrightMixed.acceptsCoolFabric(neg,w,0,0,w,h);
        Arrays.fill(neg,0xff3455a3);assert !IdealBrightMixed.acceptsCoolFabric(neg,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        src[0]=0xff000000;src[1]=0xffffffff;
        byte[] tuned=IdealBrightMixed.raster(src.clone(),ideal,true);
        assert Vision.ink(tuned,0)==0&&Vision.ink(tuned,1)==1;
        Look q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
    }
    private static void checkBrightMixed(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xff3b343c,0xffb65435,0xffaf5250,0xffbfa44c,0xff54c7d6,0xff487daf,0xffcba89a,0xffe7e5e3,0xfff5eeee,0xffd9d0cb};
        int[] alternates={0xff555051,0xffcf6538,0xffc55b49,0xffdfc065,0xff75dce4,0xff628bc5,0xffcba89a,0xffe7e5e3,0xfff5eeee,0xffd9d0cb};
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int n=y*10/h;src[y*w+x]=((x+y)&1)==0?bands[n]:alternates[n];
        }
        assert IdealBrightMixed.accepts(src,w,0,0,w,h);
        int[] neg=src.clone();Arrays.fill(neg,0xff8dad57);
        assert !IdealBrightMixed.accepts(neg,w,0,0,w,h);
        Arrays.fill(neg,0xff343d80);assert !IdealBrightMixed.accepts(neg,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        src[0]=0xff000000;src[1]=0xffffffff;
        byte[] tuned=IdealBrightMixed.raster(src.clone(),ideal);
        assert Vision.ink(tuned,0)==0&&Vision.ink(tuned,1)==1;
        for(int i=0;i<src.length;i++)assert Vision.ink(tuned,i)>=0&&Vision.ink(tuned,i)<6;
        Look q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
    }
    private static void checkMixedViolet(){
        int w=120,h=160;int[] src=new int[w*h];
        Arrays.fill(src,0xffc9a58d);
        for(int y=0;y<h/3;y++)for(int x=0;x<w;x++)src[y*w+x]=0xff9579b2;
        assert IdealBrightMixed.acceptsMixedViolet(src,w,h):"substantial mixed violet";
        int[] neg=src.clone();Arrays.fill(neg,0xffc9a58d);
        for(int x=0;x<w;x++)neg[x+w]=0xff9579b2;
        assert !IdealBrightMixed.acceptsMixedViolet(neg,w,h):"sparse violet accent";
        Arrays.fill(neg,0xff809bc8);assert !IdealBrightMixed.acceptsMixedViolet(neg,w,h):"blue without violet";
        Panel ideal=Skipper.ideal();int[][] pal=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
        int c=0xff9580b2,t=ideal.mapped(IdealLight.target(c));
        assert IdealBrightMixed.mixedVioletTarget(t,c,pal,IdealBrightMixed.formalVioletMask(c))!=t;
        src[0]=0xff000000;src[1]=0xffffffff;
        byte[] a=IdealBrightMixed.raster(src.clone(),ideal),b=IdealBrightMixed.raster(src.clone(),ideal);
        assert Arrays.equals(a,b):"deterministic compact transport";
        assert Vision.ink(a,0)==0&&Vision.ink(a,1)==1;
        int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        Look q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
    }
    private static void checkForestTexture(){
        int w=120,h=160;int[] src=new int[w*h];
        int[] bands={0xff302d25,0xff37342a,0xff514436,0xff4d5d3e,0xff627252,0xff716048,0xff7a6957,0xff9b9a91,0xffc9c8bf,0xffa0aaa1};
        int[] alt={0xff3b3730,0xff554e42,0xff302a22,0xff2c3a25,0xff435335,0xff514735,0xff7a6957,0xff9b9a91,0xffc9c8bf,0xffa0aaa1};
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int n=y*10/h;src[y*w+x]=((x+y)&1)==0?bands[n]:alt[n];
        }
        assert IdealShadow.acceptsForestTexture(src,w,0,0,w,h);
        int[] neg=src.clone();Arrays.fill(neg,0xff689b32);
        assert !IdealShadow.acceptsForestTexture(neg,w,0,0,w,h);
        Arrays.fill(neg,0xff344e88);assert !IdealShadow.acceptsForestTexture(neg,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int slot=SpectraLooks.slot(Skipper.IDEAL);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        src[0]=0xff000000;src[1]=0xffffffff;
        byte[] expected=IdealShadow.raster(src.clone(),ideal,true,1,false,false,false,false,false,true);
        assert Vision.ink(expected,0)==0&&Vision.ink(expected,1)==1;
        Look q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(expected,q.renderColor(src.clone(),bank,Studio.PAPER)):"forest texture route";
        q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
    }
    private static void checkWarmFabricInk(){
        int w=120,h=160;int[] pixels=new int[w*h];
        int[] bands={0xff201b19,0xff211f21,0xff333035,0xff373336,0xff4b3930,0xff843b27,0xffa64b30,0xffbb947f,0xffcaa696,0xfff1e3d9};
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int c=bands[y*10/h];
            if(y>=32&&y<80&&((x+y)&1)==0)c=0xff51382e;
            pixels[y*w+x]=c;
        }
        assert IdealShadow.acceptsWarmFabric(pixels,w,0,0,w,h);
        int[] outside=pixels.clone();Arrays.fill(outside,0xff3455a3);
        assert !IdealShadow.acceptsWarmFabric(outside,w,0,0,w,h);
        Arrays.fill(outside,0xffe6a83a);
        assert !IdealShadow.acceptsWarmFabric(outside,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int ink=0;ink<6;ink++){
            float[] rgb={palette[ink][0],palette[ink][1],palette[ink][2]};
            assert IdealShadow.protectWarmFabric(ink,0xffffffff,rgb,palette)==ink;
        }
        float[] yellow={palette[2][0],palette[2][1],palette[2][2]};
        assert IdealShadow.protectWarmFabric(2,0xffd9a234,yellow,palette)==2;
        float[] mixed={(palette[2][0]+palette[0][0])*.5f,(palette[2][1]+palette[0][1])*.5f,(palette[2][2]+palette[0][2])*.5f};
        assert IdealShadow.protectWarmFabric(2,0xff263344,mixed,palette)!=2;
        int slot=SpectraLooks.slot(Skipper.IDEAL);Panel[] bank=new Panel[slot+1];bank[slot]=ideal;
        Look q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(pixels,0,0,w,h,bank);
        byte[] tuned=q.renderColor(pixels.clone(),bank,Studio.PAPER);
        byte[] expected=IdealShadow.raster(pixels.clone(),ideal,true,1,false,false,false,false,true);
        assert Arrays.equals(tuned,expected):"warm fabric route";
    }
    private static void checkWarmToneInk(){
        int w=120,h=120;int[] pixels=new int[w*h];
        int[] bands={0xffe3cabc,0xffe3cabc,0xffd6bcb4,0xffbf9c94,0xffb9a3a1,0xffd9d6d6,0xffadadad,0xff938e90,0xff53636c,0xff45454b};
        for(int y=0;y<h;y++)Arrays.fill(pixels,y*w,(y+1)*w,bands[y/12]);
        assert IdealWarmToneInk.accepts(pixels,w,0,0,w,h);
        Arrays.fill(pixels,0xff808080);
        assert !IdealWarmToneInk.accepts(pixels,w,0,0,w,h);
        Panel ideal=Skipper.ideal();int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        for(int c:new int[]{0xff000000,0xffffffff,0xff808080,0xffe2b836,0xff4266a3}){
            assert IdealWarmToneInk.mask(c)==0;
            int v=ideal.mapped(IdealLight.target(c));
            assert IdealWarmToneInk.target(v,c,palette,0)==v;
        }
        int c=0xffd6bcb4,v=ideal.mapped(IdealLight.target(c));
        assert IdealWarmToneInk.mask(c)>0;
        assert IdealWarmToneInk.target(v,c,palette,IdealWarmToneInk.mask(c))!=v;
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int lift=IdealTone.lift(fixture(w,phase,horizontal,0),w,0,0,w,h);
                assert lift>=16&&lift<=24:"mixed violet and warm light "+lift;
                for(int neg=1;neg<=4;neg++)
                    assert IdealTone.lift(fixture(w,phase,horizontal,neg),w,0,0,w,h)==0:"negative "+neg;
            }
        int before=0;
        for(int y=0;y<=255;y++){
            int c=Ultra.rgb(y,y,y),t=IdealTone.targetInput(c,24);
            int v=t&255;
            assert v>=before:"non-monotone neutral ramp "+y;
            if(y<=66||y>=248)assert c==t;
            before=v;
        }
        Panel ideal=Skipper.ideal(),camera=Skipper.table();
        int slot=SpectraLooks.slot(Skipper.IDEAL),cameraSlot=SpectraLooks.slot(Skipper.ID);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;bank[cameraSlot]=camera;
        int w=120,h=160;int[] src=fixture(w,0,false,0);
        src[0]=0xff000000;src[1]=0xffffffff;
        Look q=look(slot,SkipperHybrid.BALANCED);
        q.configureNeonScene(src,0,0,w,h,bank);
        byte[] tuned=q.renderColor(src.clone(),bank,Studio.PAPER),plain=ideal.raster(src.clone(),100,0);
        assert !Arrays.equals(tuned,plain);
        assert Vision.ink(tuned,0)==0&&Vision.ink(tuned,1)==1;
        for(int i=0;i<src.length;i++)
            if(Quality.luma(src[i])<64)assert Vision.ink(tuned,i)!=1;
        // Official keeps the calibrated baseline. Manual finishes must
        // honour their own method, even on a scene that qualifies for Ideal.
        q=look(slot,Look.OFFICIAL);q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(plain,q.renderColor(src.clone(),bank,Studio.PAPER));
        byte[] previous=plain;
        for(int mode:new int[]{Look.ORDERED,ExperimentalDither.FIRST}){
            q=look(slot,mode);q.configureNeonScene(src,0,0,w,h,bank);
            byte[] manual=q.renderColor(src.clone(),bank,Studio.PAPER);
            assert !Arrays.equals(plain,manual)&&!Arrays.equals(tuned,manual);
            assert !Arrays.equals(previous,manual);
            assert Arrays.equals(manual,q.renderColor(src.clone(),bank,Studio.PAPER));
            previous=manual;
        }
        q=look(slot,SkipperHybrid.BALANCED);q.tableBrightness=5;
        q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.brightness(5).raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
        int[] control=fixture(w,0,false,1);
        q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(control,0,0,w,h,bank);
        assert IdealTone.scene(control,w,0,0,w,h)==0;
        int shadow=IdealShadow.route(control,w,0,0,w,h);
        boolean base=IdealLight.accepts(control,w,0,0,w,h);
        assert Arrays.equals(shadow>0?IdealShadow.raster(control.clone(),ideal,base,shadow):base?IdealLight.raster(control.clone(),ideal):ideal.raster(control.clone(),100,0),q.renderColor(control.clone(),bank,Studio.PAPER));
        checkAqua();
        checkSunset();
        checkSpringCel();
        checkAurora();
        checkBrightWarm();
        checkPastelFestive();
        checkJade();
        checkRoseSnow();
        checkBaseLight();
        checkShadowTransport();
        checkMixedLightShadowCoverage();
        checkStageShadow();
        checkPastelFillShadows();
        checkDaylightSky();
        checkGoldenHue();
        checkWarmMidtoneGold();
        checkMixedGoldWater();
        checkPaleViolet();
        checkHighKeySilk();
        checkStoneShade();
        checkPaleStreakGuard();
        checkStarryDusk();
        checkClearCyan();
        checkBlueSnow();
        checkWarmWater();
        checkFirelight();
        checkMist();
        checkGemPortrait();
        checkFestive();
        checkWarmWood();
        checkUniform();
        checkCloudSky();
        checkPaperPortrait();
        checkCoolRim();
        checkSnowRim();
        checkOlivePortrait();
        checkWarmCoolCity();
        checkAutumnLight();
        checkAquaGold();
        checkNeonGlow();
        checkMoonlight();
        checkVioletSky();
        checkVioletReflection();
        checkMixedContrast();
        checkSunlitLavender();
        checkNeutralWash();
        checkCoolShadowInk();
        checkLowCoolInk();
        checkNeutralPigment();
        checkExtendedNeutralPigment();
        checkWhiteGuard();
        checkWarmToneInk();
        checkCoolNightInk();
        checkDeepNavyInk();
        checkRichFestiveGold();
        checkSaturatedBlue();
        checkWarmBeamInk();
        checkSunlitDay();
        checkWaterShadowInk();
        checkWarmFabricInk();
        checkBrightMixed();
        checkMixedViolet();
        checkForestTexture();
        checkCoolFabric();
        checkSatinMidtone();
        checkBlueTwilight();
        checkBrightNeutralPigment();
        checkWarmVioletMaterial();
        checkShadedFoliage();
        checkAmberAtmosphere();
        checkPaintedBluePortrait();
        checkMixedDimMaterials();
        checkScarletGoldMaterial();
        checkPaleFabric();
        checkFestivalViolet();
        checkBacklitBlue();
        checkFestivalNight();
        checkDarkVioletNeutral();
        checkCoolLantern();
        checkFormalRoseViolet();
        checkBlueDusk();
        checkEveningBlue();
        checkSnowCloth();
        checkFestiveCyan();
        checkCoolCloth();
        checkPainterlyCool();
        checkRoseGem();
        checkSnowDusk();
        checkMixedSnow();
        checkRainLight();
        checkStormMix();
        checkNeutralStone();
        checkStellarCyan();
        checkRubyPortrait();
        checkVioletSunset();
        checkGoldenJade();
        checkFestivalRoseGold();
        checkCyan();
        System.out.println("Ideal mixed illumination and cyan gradients: 400 palette fixtures, monotonic tone, shadow white guard, glints and native bypass");
    }
}
