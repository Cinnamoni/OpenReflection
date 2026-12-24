// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Broad muted-sage regions need different ink handling in warm
 * lamplight, a cool charcoal portrait, bright pastel illustrations,
 * and scenes with both warm and cool pigments under mixed illumination. */
final class SageScene {
    static final int NONE=0,WARM_LIGHT=1,PALE_SAGE=2,CHARCOAL=3,MIXED_LIGHT=4,ROSE_LIGHT=5,NAVY_DUSK=6,PASTEL_LANDSCAPE=7,STARLIGHT=8,GOLDEN_CITY=9,DEEP_OCEAN=10,MINT_FILL=11,BLUE_DAYLIGHT=12,COASTAL_PORTRAIT=13,SUNFLOWER_DAYLIGHT=14,PASTEL_PORTRAIT=15,FIRE_DUSK=16,AUTUMN_BLUE=17,WARM_FABRIC=18,CRIMSON_SPACE=19,BLOSSOM_GARDEN=20,SUNLIT_LIBRARY=21,BACKLIT_ARMOUR=22,WILDFLOWER_FOREST=23,COOL_SUNRISE=24,SOLAR_EMBERS=25,SNOW_WATERCOLOR=26,RAIN_HYDRANGEA=27,MUTED_ARMOUR=28,CEL_GREEN_LANDSCAPE=29,DESERT_LIGHT=30,SPECTRAL_PRISM=31,GOLD_CHARCOAL=32,FESTIVAL_VIOLET=33,PARCHMENT_ART=34,DUAL_LIGHT_ROOM=35,WINTER_CRIMSON=36,SKY_CREW=37,TEAL_STARFIELD=38,LAVENDER_BLOOM=39,FIRELIGHT_VIGNETTE=40,OLIVE_CHARCOAL=41,AMBER_CHARCOAL=42,NIGHT_LANTERN=43,GOLDEN_SHADOW=44,SPECTRAL_GOLD=45,COOL_LOW_KEY=46,MUTED_NEUTRAL=47,LUMINOUS_GOLD=48,LOW_KEY_VIOLET=49,PASTEL_ROSE=50,COOL_SPECTRAL=51,WARM_GOLD=52,MAGENTA_NIGHT=53,MAGENTA_GLOW=54,MUTED_SAGE_MATERIAL=55,TEAL_WARM_MATERIAL=56,GOLD_SAGE_MATERIAL=57,BRIGHT_SAGE_MATERIAL=58,WARM_NEUTRAL_MATERIAL=59,DARK_BLUE_ACCENT=60,CYAN_SKY_CITY=61,WARM_GOLD_ENSEMBLE=62,VIVID_WARM_CHARCOAL=63,VIVID_WARM=64,HIGH_KEY_MIXED=65,COOL_VIOLET_GREEN=66,DARK_VIOLET_RELIEF=67,VIOLET_PAPER=68,LOW_VIOLET_PAPER=69,CYAN_NEUTRAL_LIGHT=70,SHADED_ROSE=71,MUTED_SHADED_ROSE=72,BRIGHT_COASTAL_LIGHT=73,FOREST_MOSS_MIST=74,FOREST_TEAL_MIST=75;
    static int classify(int[] source,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f));
        PaletteCounts counts=new PaletteCounts();
        for(int y=top,row=0;y<bottom;y+=step,row++){
            FrameTools.checkpoint(y);
            int ySpan=Math.min(step,bottom-y),xPhase=row%step,yPhase=(2*row)%ySpan;
            for(int x=left,col=0;x<right;x+=step,col++){
                // Stratify each sample cell across checker phases instead of
                // always selecting its upper left pixel. Preserve the sample
                // budget and cover all horizontal/vertical phases over the crop.
                int sx=x+(right-x>=step?xPhase:(row+col)%(right-x)),sy=y+yPhase;
                if(++xPhase==step)xPhase=0;
                if(++yPhase==ySpan)yPhase=0;
                int s=source[sy*w+sx],r=s>>16&255,g=s>>8&255,b=s&255,l=Quality.luma(s),span=Cartoon.spread(r,g,b);
                counts.accept(r,g,b,l,span);
            }
        }
        return counts.choose();
    }
    /** Per-classification counters. Split the independent palette tests into
     * small compiled helpers, preserving the exact stratified sampling and
     * priority of scene gates. This avoids the runtime's huge-method limit.
     */
    private static final class PaletteCounts {
        int total,warm,deep,dark,bright,sage,pale,blue;
        int teal,red,mauve,pink,violet,copper,gold,navy;
        int dim,glint,pinkCloud,blueSky,warmField,purpleShadow,coolMid,sunGold;
        int sunSky,olive,deepBlue,midBlue,lightCyan,whiteGlint,cyanSea,warmPortrait;
        int leafShade,goldDay,blueDay,deep50,fireOrange,fireRed,amberGold,sapphire;
        int warmCharcoal,below55,darkNeutral,spaceBlue,crimson,brightGold,blossom,mintWater;
        int lilacFlower,highKey,warmOrange,warmDark,clothBlue,backlitBlue,backlitRose,backlitWarm;
        int forestLeaf,forestTeal,forestOlive,sunriseSky,sunriseViolet,sunriseNavy,solarGold,solarRose;
        int solarNavy,snowBlue,snowNeutral,snowSun,rainViolet,rainCyan,rainNavy,rainPink;
        int mutedViolet,mutedNeutral,mutedWarm,celSky,celField,celWhite,celForest,desertSky;
        int desertGold,desertMauve,desertOrange,desertDeep,prismBlue,prismViolet,prismCyan,prismWarm;
        int prismBright,coatNeutral,coatGold,coatSkin,festivalViolet,festivalCyan,festivalDarkViolet,festivalNavy;
        int festivalWarm,ivory,parchWarm,parchDark,parchBlue,roomGreen,roomBright,roomBlue;
        int roomDark,roomCyan,roomWood,winterRed,winterWarm,winterPink,winterDarkNeutral,crewSky;
        int crewViolet,crewPink,crewWarm,crewNavy,crewDark,starDark,starCloud,starCyan;
        int starWarm,lavender,lavenderPale,lavenderRose,fireVignette,tealVignette,neutralVignette,lightVignette;
        int goldVignette,officeOlive,officeCharcoal,officeLilac,officeWarm,officeBright,officeDark,officeBrown;
        int officeNeutral,amberPortraitWarm,amberPortraitRed,amberPortraitCharcoal,amberPortraitDark,amberPortraitNeutral,amberPortraitBright,amberPortraitCool;
        int nightDark,nightNavy,nightWarm,nightGold,nightGreen,nightBright,forestShadeNeutral,forestChromatic;
        int forestGreenMid,silverPalette,paleNeutral,warmGold,spectralBlue,spectralCyan,spectralGold,lowKeyBlue;
        int vividWarm,lowKeyTeal,mutedBroad,mutedMid,mutedEarth,mutedWarmSurface,lowKeyRoseViolet,litRose,deepVioletNight;
        void accept(int r,int g,int b,int l,int span){
            total++;
            sample0(r,g,b,l,span);
            sample1(r,g,b,l,span);
            sample2(r,g,b,l,span);
            sample3(r,g,b,l,span);
            sample4(r,g,b,l,span);
        }
        private void sample0(int r,int g,int b,int l,int span){
            if(r-g>9&&b-g>0&&r-b>4&&l>125&&l<240)litRose++;
            if(r-g>10&&b-g>10&&l>35&&l<145)lowKeyRoseViolet++;
            if(l<65&&r-g>8&&b-g>10&&Math.abs(r-b)<25)deepVioletNight++;
            if(r>=g-8&&g>=b-5&&r-b>130)vividWarm++;
            if(span<35)mutedBroad++;
            if(span<35&&l>65&&l<200)mutedMid++;
            if(r-g>5&&g-b>3&&l>45&&l<180)mutedEarth++;
            if(r-g>7&&r-b>7&&l>65&&l<225)mutedWarmSurface++;
            if(b-r>10&&b-g>8&&l<140)lowKeyBlue++;
            if(b-r>5&&g-r>5&&l<140)lowKeyTeal++;
            if(b-r>20&&b-g>12&&l>35)spectralBlue++;
            if(g-r>12&&b-r>12&&l>70)spectralCyan++;
            if(r-g>5&&g-b>15&&l>110)spectralGold++;
            if(l<65&&span<30)forestShadeNeutral++;
            if((g-r>5&&g-b>10&&l>40)||(g-r>5&&b-r>5&&l>35&&l<160))forestChromatic++;
            if(g-r>4&&g-b>8&&l>65)forestGreenMid++;
            if(r-g>1&&b-g>1&&Math.abs(r-b)<40&&span<55&&l>100&&l<245)silverPalette++;
            if(span<45&&l>145)paleNeutral++;
            if(r-g>5&&g-b>12&&l>125)warmGold++;
            if(l<65)nightDark++;
            if(b-r>10&&b-g>10&&l<65)nightNavy++;
            if(r-g>25&&r-b>25&&l>30)nightWarm++;
            if(r-g>5&&g-b>10&&l>80)nightGold++;
            if(g-r>8&&g-b>15&&l>70)nightGreen++;
            if(l>185)nightBright++;
            if(r-g>7&&r-b>7&&l>105&&l<235)amberPortraitWarm++;
            if(r-g>20&&g-b>4&&l>60&&l<180)amberPortraitRed++;
            if(span<35&&l<90)amberPortraitCharcoal++;
            if(l<65)amberPortraitDark++;
            if(span<25&&l<65)amberPortraitNeutral++;
            if(l>185)amberPortraitBright++;
            if(g-r>6&&b-r>6&&l>70)amberPortraitCool++;
            if(Math.abs(r-g)<15&&g-b>4&&r-b>3&&l>65&&l<230&&span<60)officeOlive++;
            if(span<40&&l<90)officeCharcoal++;
            if(b-g>2&&r-g>2&&Math.abs(r-b)<35&&span<50&&l>95&&l<235)officeLilac++;
            if(r-g>7&&r-b>7&&l>105&&l<235)officeWarm++;
        }
        private void sample1(int r,int g,int b,int l,int span){
            if(l>185)officeBright++;
            if(l<65)officeDark++;
            if(r-g>8&&g-b>6&&l<100)officeBrown++;
            if(span<25&&l<65)officeNeutral++;
            if(r-g>25&&g-b>10&&l>60&&l<180)fireVignette++;
            if(g-r>6&&b-r>6&&l>70)tealVignette++;
            if(l<65&&span<35)neutralVignette++;
            if(l>200&&span<35)lightVignette++;
            if(r-g>5&&g-b>20&&l>170)goldVignette++;
            if(r-g>5&&b-g>10&&b-r>5&&l>60&&l<235)lavender++;
            if(r-g>1&&b-g>5&&b-r>5&&l>145&&l<240)lavenderPale++;
            if(r-g>5&&b-g>10&&r-b>2&&l>60&&l<235)lavenderRose++;
            if(l<65)starDark++;
            if(b-r>10&&g-r>8&&l>20&&l<95)starCloud++;
            if(g-r>15&&b-r>15&&l>110)starCyan++;
            if(r-g>12&&g-b>4)starWarm++;
            if(b-r>25&&b-g>10&&g-r>5&&l>80&&l<210)crewSky++;
            if(r-g>4&&b-g>10&&l>35&&l<200)crewViolet++;
            if(r-g>15&&b-g>0&&l>110&&l<230)crewPink++;
            if(r-g>10&&g-b>6&&l>95&&l<230)crewWarm++;
            if(b-r>12&&b-g>10&&l<95)crewNavy++;
            if(l<65)crewDark++;
            if(r-g>30&&r-b>28&&l>60&&l<180)winterRed++;
            if(r-g>15&&g-b>6&&l>75&&l<225)winterWarm++;
            if(r-g>8&&b-g>5&&l>100&&l<220)winterPink++;
            if(span<40&&l<100)winterDarkNeutral++;
            if(g-r>8&&g-b>15&&l>70)roomGreen++;
            if(span<36&&l>160)roomBright++;
            if(b-r>13&&b-g>12&&l<100)roomBlue++;
            if(l<70)roomDark++;
            if(g-r>12&&b-r>20&&l>70&&l<220)roomCyan++;
            if(r-g>7&&g-b>4&&l>80&&l<200)roomWood++;
            if(r-b>12&&g-b>10&&r-g<22&&l>211&&span<65)ivory++;
            if(r-g>8&&g-b>5&&l>65&&l<205)parchWarm++;
        }
        private void sample2(int r,int g,int b,int l,int span){
            if(l<70)parchDark++;
            if(b-r>8&&b-g>10&&l<85)parchBlue++;
            if(r-g>10&&b-g>15&&l>45&&l<220)festivalViolet++;
            if(g-r>15&&b-r>20&&l>90)festivalCyan++;
            if(r-g>6&&b-g>12&&l<65)festivalDarkViolet++;
            if(b-r>20&&b-g>15&&l<90)festivalNavy++;
            if(r-g>10&&r-b>8&&l>95&&l<230)festivalWarm++;
            if(l>15&&l<100&&span<26)coatNeutral++;
            if(r-b>15&&g-b>12&&l>145&&l<250&&r-g<55)coatGold++;
            if(r-g>8&&r-g<55&&g-b>-4&&g-b<30&&l>120&&l<235)coatSkin++;
            if(b-r>20&&b-g>15&&l>25&&l<165)prismBlue++;
            if(r-g>3&&b-g>10&&l>30&&l<190)prismViolet++;
            if(g-r>12&&b-r>12&&l>40&&l<210)prismCyan++;
            if(r-g>20&&g-b>14&&l>85)prismWarm++;
            if(l>175)prismBright++;
            if(g-r>20&&b-r>40&&b-g>5&&l>65&&l<185)desertSky++;
            if(r-g>8&&g-b>8&&l>155&&l<247)desertGold++;
            if(r-g>6&&r-g<65&&b-g>3&&l>85&&l<190)desertMauve++;
            if(r-g>30&&g-b>20&&l>85)desertOrange++;
            if(l<65)desertDeep++;
            if(b-r>45&&g-r>15&&b-g>10&&l>65&&l<190)celSky++;
            if(g-r>8&&r-b>20&&g-b>40&&l>85)celField++;
            if(l>215&&span<35)celWhite++;
            if(g-r>10&&g-b>10&&l<115)celForest++;
            if(r-g>2&&b-g>3&&l>50&&l<175)mutedViolet++;
            if(span<22&&l>35&&l<145)mutedNeutral++;
            if(r-g>8&&r-g<55&&g-b>-4&&g-b<30&&l>80&&l<230)mutedWarm++;
            if(b-g>15&&r-g>2&&l>50&&l<210)rainViolet++;
            if(g-r>20&&b-r>20&&l>50&&l<210)rainCyan++;
            if(b-r>12&&b-g>10&&l>17&&l<100)rainNavy++;
            if(r-g>8&&b-g>4&&l>140&&l<235)rainPink++;
            if(l>95&&l<220&&b-r>8&&b-g>4&&span<80)snowBlue++;
            if(l>155&&span<13)snowNeutral++;
            if(l>150&&l<245&&r-b>6&&g-b>6&&span<70)snowSun++;
        }
        private void sample3(int r,int g,int b,int l,int span){
            if(r-g>10&&g-b>20&&l>160)solarGold++;
            if(r-g>20&&b-g>5&&l>75&&l<185)solarRose++;
            if(b-r>12&&b-g>10&&l>17&&l<100)solarNavy++;
            if(l>100&&l<230&&b-r>15&&b-g>8&&g-r>4)sunriseSky++;
            if(r-g>2&&b-g>5&&l>50&&l<175)sunriseViolet++;
            if(b-r>12&&b-g>10&&l>17&&l<100)sunriseNavy++;
            if(g-r>5&&g-b>5&&l>20&&l<140)forestLeaf++;
            if(l<70&&g-r>3&&b-r>1)forestTeal++;
            if(l>40&&l<155&&g-r>0&&r-b>10&&g-b>18)forestOlive++;
            if(b-r>8&&b-g>6&&l>14&&l<120)backlitBlue++;
            if(r-g>8&&b-g>3&&l>65&&l<165)backlitRose++;
            if(r-g>20&&g-b>8&&l>95&&l<225)backlitWarm++;
            if(r-g>35&&g-b>20&&l>75&&l<210)warmOrange++;
            if(r-g>8&&r-g<65&&g-b>0&&g-b<30&&l<95)warmDark++;
            if(b-r>35&&b-g>15&&l>30&&l<150)clothBlue++;
            if(r-g>16&&r>b&&b>g&&l>130&&l<238)blossom++;
            if(g-r>16&&b-r>12&&g-b<28&&l>125)mintWater++;
            if(b-r>15&&b-g>12&&l>75&&l<200)lilacFlower++;
            if(l>190)highKey++;
            if(l<48&&span<26)darkNeutral++;
            if(l<65&&b-r>8&&b-g>4)spaceBlue++;
            if(r-g>38&&r-b>30&&l<150)crimson++;
            if(r-g>4&&g-b>25&&l>140)brightGold++;
            if(l<55)below55++;
            if(l>22&&l<105&&r-g>=2&&r-g<=18&&g-b>=1&&g-b<=15&&span<=30)warmCharcoal++;
            if(r-g>10&&g-b>35&&l>120)amberGold++;
            if(b-r>45&&b-g>20&&g-r>5&&l>20)sapphire++;
            if(l<40)dark++;
            if(r-g>40&&g-b>18&&l>55)fireOrange++;
            if(r-g>40&&r-b>35&&l>55)fireRed++;
            if(g-r>15&&b-r>15&&Math.abs(b-g)<35&&l>75&&l<220)cyanSea++;
            if(r-g>8&&r-g<55&&g-b>-4&&g-b<30&&l>120&&l<230)warmPortrait++;
            if(g-r>12&&g-b>10&&l>50&&l<150)leafShade++;
            if(r-g>3&&g-b>30&&l>100)goldDay++;
        }
        private void sample4(int r,int g,int b,int l,int span){
            if(g-r>10&&b-r>20&&b-g>5&&l>60&&l<170)blueDay++;
            if(l<50)deep50++;
            if(l<65&&b-r>25&&b-g>12)deepBlue++;
            if(l>=65&&l<150&&b-r>20&&b-g>10)midBlue++;
            if(l>140&&g-r>5&&b-r>8&&b-g<30)lightCyan++;
            if(l>205&&span<45)whiteGlint++;
            if(r-g>4&&g-b>30&&l>90)sunGold++;
            if(g-r>7&&b-r>12&&l>100&&l<225)sunSky++;
            if(g-b>12&&r-b>12&&Math.abs(r-g)<18&&l>35&&l<120)olive++;
            if(r-g>2&&b-g>7&&l<95)purpleShadow++;
            if(b-r>6&&b-g>6&&l<170)coolMid++;
            if(r-g>5&&b-g>3&&l>165&&l<249&&span<80)pinkCloud++;
            if(b-r>10&&b-g>8&&l>115&&l<240&&span<125)blueSky++;
            if(r-g>14&&g-b>-8&&g-b<30&&l>45&&l<151&&r-g<79)warmField++;
            if(l<82)dim++;
            if(l>=180)glint++;
            if(l>=10&&l<82&&b-r>9&&b-g>6&&g-r>2&&span<76)navy++;
            if(r-g>5&&r-g<45&&b-g>1&&b-g<40&&l>90&&l<205)mauve++;
            if(r-g>25&&b-g>6&&r>b&&l>65&&l<180)pink++;
            if(b-r>8&&b-g>8&&span<85&&l>45&&l<180)violet++;
            if(r-g>12&&r-g<70&&b-g>-9&&b-g<12&&l>55&&l<160)copper++;
            if(r-g>10&&g-b>12&&l>165)gold++;
            if(l<110&&g-r>8&&b-r>8)teal++;
            if(l>25&&r-g>35&&r-b>35)red++;
            if(l>=5&&l<40&&span<25)deep++;
            if(l>=10&&l<110&&r-g>4&&g>=b)warm++;
            if(l>=200)bright++;
            if(l<55&&b-r>=5&&b-g>=2&&span<35)blue++;
            if(l>=75&&l<235&&g-r>=2&&g-b>=2&&span<65)sage++;
            if(l>=165&&l<235&&g-r>=2&&g-b>=2&&span<45)pale++;
        }
        int choose(){
            int base=chooseBase();
            // The ordinary mist route is already robust for charcoal woods.
            // A distinctly green, mossy forest with both shadow and diffuse
            // light benefits from preserving native sage targets and
            // separate teal and warm-green hue corrections.
            if(base==DUAL_LIGHT_ROOM&&forestChromatic*100L>=75L*total&&forestGreenMid*100L>=35L*total&&
                nightDark*100L>=15L*total&&nightDark*100L<55L*total&&nightBright*100L>=3L*total&&nightBright*100L<20L*total&&
                sage*100L>=30L*total&&lowKeyTeal*100L>=30L*total)
                return lowKeyTeal*100L>=50L*total?FOREST_TEAL_MIST:FOREST_MOSS_MIST;
            // Mixed golden illumination and substantial cool structural
            // shadows must not inherit the basket's blue-free shadow mix.
            // Use the calibrated warm-gold targets instead, while preserving
            // every previously specialized scene and genuinely warm wicker.
            if(base==NONE&&nightGold*100L>=15L*total&&nightDark*100L>=10L*total&&nightDark*100L<45L*total&&
                coolMid*100L>=20L*total&&officeCharcoal*100L>=20L*total&&nightWarm*100L>=12L*total&&spectralBlue*100L>=10L*total)
                return WARM_GOLD;
            // Pale sunlit material with substantial cyan/azure reflection.
            // Leave pure saturated sea/sky and previously specialized
            // palettes alone, including the night and vivid-neon paths.
            if((base==NONE||base==MUTED_NEUTRAL)&&nightBright*100L>=50L*total&&spectralCyan*100L>=20L*total&&
                spectralCyan*100L<60L*total&&blueSky*100L>=10L*total&&
                spectralBlue*100L>=8L*total&&paleNeutral*100L>=35L*total&&nightDark*100L<20L*total)
                return BRIGHT_COASTAL_LIGHT;
            // A substantial shaded rose/violet material range benefits from
            // a small luminance/chroma correction. High-key pink or nearly
            // monochrome magenta is not the same material.
            boolean litGold=base==ROSE_LIGHT&&brightGold*100L>=9L*total;
            boolean compatible=base==PASTEL_ROSE||!litGold&&nightDark*100L<15L*total&&
                (base==NONE||base==ROSE_LIGHT||base==PASTEL_LANDSCAPE||base==PASTEL_PORTRAIT||
                    base==LAVENDER_BLOOM||base==MUTED_NEUTRAL);
            // Keep an already-correct pastel route when the broad material
            // is luminous rose or strongly cool-violet rather than shaded
            // muted textile. Extra chroma would harm these fills.
            boolean alreadyVivid=base==PASTEL_ROSE&&(litRose*100L>=40L*total||
                crewViolet*100L>=50L*total&&mutedBroad*100L<45L*total);
            if(compatible&&!alreadyVivid&&mutedViolet*100L>=25L*total&&lowKeyRoseViolet*100L>=12L*total
                &&pink*100L>=10L*total&&mauve*100L>=10L*total&&mauve*100L<45L*total)
                return mutedBroad*100L>=50L*total?MUTED_SHADED_ROSE:SHADED_ROSE;
            return base;
        }
        private int chooseBase(){
            if(total==0)return NONE;
            if(darkVioletRelief())return DARK_VIOLET_RELIEF;
            if(violetPaperNight())return nightBright*100L>=5L*total?VIOLET_PAPER:LOW_VIOLET_PAPER;
            // Fiery sunset with substantial violet shadows and cool accents.
            // Exclude ordinary golden daylight and neon/violet portraits.
            if(fireOrange*100L>=8L*total&&fireRed*100L>=25L*total&&purpleShadow*100L>=20L*total&&coolMid*100L>=10L*total&&deep50*100L>=15L*total){
                // Saturated fire and gold glints with broad rose and navy detail.
                if(solarGold*100L>=10L*total&&solarRose*100L>=8L*total&&solarNavy*100L>=8L*total)return SOLAR_EMBERS;
                return FIRE_DUSK;
            }
            // A broad low-contrast mint fill may contain little paper-white.
            if(pale*100L>=30L*total&&sage*100L>=35L*total&&bright*100L<16L*total)return MINT_FILL;
            // Wide blue fields in daylight, or ocean foam beside warm skin,
            // need diffusion and a cool mix rather than warm wicker recovery.
            if(blueDay*100L>=45L*total&&deep50*100L<15L*total&&bright*100L>=5L*total)
                return coolBlueTonalRange()?SKY_CREW:BLUE_DAYLIGHT;
            if(cyanSea*100L>=30L*total&&warmPortrait*100L>=10L*total&&deep50*100L<10L*total&&leafShade*100L<5L*total) return paleBlueWarmMaterial()?SPECTRAL_GOLD:COASTAL_PORTRAIT;
            if(goldDay*100L>=10L*total&&leafShade*100L>=5L*total&&warmPortrait*100L>=20L*total&&blueDay*100L>=8L*total&&deep50*100L<15L*total) return SUNFLOWER_DAYLIGHT;
            // Predominantly blue underwater lighting, with luminous cyan and
            // pale glints. Exclude red-heavy neon/Violet scenes.
            if(deepBlue*100L>=25L*total&&midBlue*100L>=20L*total&&lightCyan*100L>=7L*total&&whiteGlint*100L>=2L*total&&red*100L<=3L*total)return DEEP_OCEAN;
            // Strong gold sunlight, blue sky and olive foliage suggest a mixed
            // outdoor scene, not the blue-free wicker recovery from warm interiors.
            if(sunGold*100L>=10L*total&&sunSky*100L>=10L*total&&olive*100L>=10L*total&&dim*100L>=25L*total)return GOLDEN_CITY;
            // Mixed dim violet and blue illustration with bright glints, but not
            // predominantly red/neon art. The warm wicker pass is inappropriate.
            if(purpleShadow*100L>=20L*total&&coolMid*100L>=35L*total&&dim*100L>=40L*total&&red*100L<=10L*total&&glint*100L>=3L*total)
                return blueNeutralLight()?MUTED_NEUTRAL:mutedCoolPortrait()?LOW_KEY_VIOLET:STARLIGHT;
            // Nearly the entire visible canvas is a low-light blue gradient.
            // Do not classify ordinary nighttime portraits or storm scenes.
            if(navy*100L>=75L*total&&dim*100L>=90L*total&&glint*100L<=2L*total)return NAVY_DUSK;
            if(dark*100L>=40L*total&&deep*100L>=30L*total&&warm*100L>=25L*total&&sage*100L>=4L*total&&bright*100L>=2L*total)return WARM_LIGHT;
            // A predominantly near-black blue/teal palette with real blue
            // illumination is different from a neutral diffused spotlight.
            // Use the established night-sky ink targets rather than the beam
            // mixture, which can overpopulate green and add grain to flat fills.
            if(nightDark*100L>=75L*total&&dark*100L>=50L*total&&lowKeyBlue*100L>=12L*total&&
                lowKeyTeal*100L>=30L*total&&starWarm*100L<4L*total&&
                forestGreenMid*100L<3L*total)return COOL_LOW_KEY;
            if(dark*100L>=42L*total&&deep*100L>=35L*total&&blue*100L>=30L*total&&sage*100L>=3L*total&&bright*100L>=4L*total)return CHARCOAL;
            // A broad warm background can surround cool garments without being
            // the mostly dark warm-light portrait classified above.
            if(warm*100L>=30L*total&&sage*100L>=3L*total&&teal*100L>=4L*total&&red*100L>=6L*total&&dark*100L>=15L*total&&bright*100L>=2L*total)return MIXED_LIGHT;
            // Copper and rose midtones under violet/gold illumination are
            // not blue-free wicker shadows. Avoid altering true night scenes.
            if(mauve*100L>=10L*total&&pink*100L>=10L*total&&violet*100L>=8L*total&&copper*100L>=12L*total&&gold*100L>=3L*total&&dark*100L<15L*total)return subduedRoseMaterial()||paleRoseVioletMaterial()?PASTEL_ROSE:ROSE_LIGHT;
            // Pastel skies over warm midtones should not inherit the
            // blue-free wicker recovery. Preserve actual grass/foliage hues.
            // Pink cloud/blossom scenes with substantial warm skin differ
            // from pure pastel landscapes.
            if(pinkCloud*100L>=20L*total&&warmPortrait*100L>=15L*total&&dark*100L<=6L*total)return brightWarmPinkMaterial()?SPECTRAL_GOLD:PASTEL_PORTRAIT;
            if(pinkCloud*100L>=20L*total&&blueSky*100L>=10L*total&&warmField*100L>=10L*total&&bright*100L>=25L*total&&dark*100L<=5L*total)return PASTEL_LANDSCAPE;
            // Strong muted sage with broad neutral light and a dark clothing
            // component. Preserve the lighter sage target while recovering
            // fabric shadows. Also covers moderate exposure/crop changes.
            if(brightSageMaterial())return BRIGHT_SAGE_MATERIAL;
            if(pale*100L>=15L*total&&sage*100L>=20L*total&&bright*100L>=16L*total)return coolVioletGreenDaylight()?COOL_VIOLET_GREEN:PALE_SAGE;
            // Warm maple foliage above saturated blue water: preserve real gold and blue.
            if(amberGold*100L>=25L*total&&sapphire*100L>=25L*total&&fireOrange*100L>=20L*total)return AUTUMN_BLUE;
            // Broad low-chroma warm cloth and sage highlights: use the cool/neutral
            // shadow mixture rather than the blue-free wicker mix.
            boolean warmFabric=warmCharcoal*100L>=10L*total&&bright*100L>=8L*total&&below55*100L>=10L*total&&below55*100L<45L*total;
            boolean sunlitFabric=warmCharcoal*100L>=4L*total&&bright*100L>=18L*total&&below55*100L>=4L*total&&below55*100L<15L*total;
            if(sage*100L>=8L*total&&(warmFabric||sunlitFabric))return WARM_FABRIC;
            // Dark neutral/cool space with a vivid red overlay and gold glints.
            if(darkNeutral*100L>=23L*total&&spaceBlue*100L>=10L*total&&crimson*100L>=10L*total&&brightGold*100L>=3L*total&&whiteGlint*100L>=4L*total)return CRIMSON_SPACE;
            // High-key floral landscape: separate pastel reflections and
            // saturated foreground pigments without bleaching cool water.
            if(blossom*100L>=10L*total&&mintWater*100L>=1L*total&&lilacFlower*100L>=1L*total&&highKey*100L>=38L*total&&dark*100L<4L*total&&goldDay*100L>=10L*total)return BLOSSOM_GARDEN;
            // Sunlit wood and copper-gold highlights alongside saturated blue cloth.
            if(warmOrange*100L>=18L*total&&warmDark*100L>=15L*total&&dark*100L>=15L*total&&bright*100L>=5L*total&&clothBlue*200L>=3L*total)return SUNLIT_LIBRARY;
            // Cold steel-blue shadows, rose haze and warm backlighting.
            if(backlitBlue*100L>=12L*total&&backlitRose*100L>=4L*total&&backlitWarm*100L>=12L*total&&bright*100L>=5L*total&&below55*100L>=18L*total)return BACKLIT_ARMOUR;
            // Low-key blue-green canopy above a dense sunlit olive meadow.
            if(forestLeaf*100L>=45L*total&&forestTeal*100L>=12L*total&&forestOlive*100L>=35L*total&&below55*100L>=18L*total&&bright*100L>=2L*total)return WILDFLOWER_FOREST;
            // Pale blue sky, violet/red architecture and cool navy garments.
            if(sunriseSky*100L>=25L*total&&sunriseViolet*100L>=12L*total&&sunriseNavy*100L>=10L*total&&whiteGlint*100L>=15L*total&&deep50*100L<15L*total)return COOL_SUNRISE;
            // Muted blue snow, near-neutral paper and a pale warm sun.
            if(snowBlue*100L>=30L*total&&snowNeutral*100L>=30L*total&&snowSun*100L>=5L*total&&bright*100L>=25L*total&&dark*100L<8L*total)return SNOW_WATERCOLOR;
            // Mixed saturated blue-green foliage, violet and pale pink petals.
            if(rainCyan*100L>=30L*total&&rainViolet*100L>=15L*total&&rainNavy*100L>=18L*total&&rainPink*100L>=8L*total&&below55*100L>=8L*total&&bright*100L>=8L*total)return RAIN_HYDRANGEA;
            // Low-chroma violet and steel beside muted warm skin, with bright glints.
            // Keep deeply shadowed violet and saturated scenes on earlier gates.
            if(mutedViolet*100L>=30L*total&&mutedNeutral*100L>=25L*total&&mutedWarm*100L>=10L*total&&bright*100L>=10L*total&&below55*100L<15L*total)
                return warmRoseWindow()?LOW_KEY_VIOLET:mutedCoolPortrait()?LOW_KEY_VIOLET:MUTED_ARMOUR;
            // Broad strong blue sky, lime fields, dark tree masses and pale clouds.
            if(celSky*100L>=15L*total&&celField*100L>=20L*total&&celWhite*100L>=8L*total&&celForest*100L>=3L*total&&below55*100L<8L*total)return CEL_GREEN_LANDSCAPE;
            // Sunlit peach and gold high-key clouds over a strong cyan sky,
            // with warm sandstone and cool mauve cloud shadows.
            if(desertSky*100L>=15L*total&&desertGold*100L>=25L*total&&desertMauve*100L>=5L*total&&desertOrange*100L>=9L*total&&desertDeep*100L<10L*total&&bright*100L>=22L*total)return DESERT_LIGHT;
            // Prismatic violet and blue with cyan accents and bright glints,
            // distinct from predominantly dark neon, underwater and pastel scenes.
            if(prismBlue*100L>=35L*total&&prismViolet*1000L>=185L*total&&prismCyan*100L>=15L*total&&prismWarm*100L<10L*total&&deep50*100L>=10L*total&&deep50*100L<28L*total&&prismBright*100L>=4L*total&&prismBright*100L<20L*total)return SPECTRAL_PRISM;
            // Bright golden apparel and skin beside broad near-neutral dark
            // hair and fabric, rather than sage or low-key portrait lighting.
            if(coatNeutral*100L>=28L*total&&coatGold*100L>=22L*total&&coatSkin*100L>=8L*total&&below55*100L>=5L*total&&below55*100L<27L*total&&bright*100L>=20L*total)return mutedWarmBuiltMaterial()?WARM_GOLD_ENSEMBLE:GOLD_CHARCOAL;
            // Luminous cyan and violet in a mid-key image with intact warm
            // skin, deep violet hair and dark blue shadows.
            if(festivalViolet*100L>=40L*total&&festivalCyan*100L>=8L*total&&festivalDarkViolet*100L>=4L*total&&festivalNavy*100L>=7L*total&&bright*100L>=9L*total&&bright*100L<55L*total&&festivalWarm*100L>=10L*total)return FESTIVAL_VIOLET;
            // Dominant light ivory background with warm inked figures and deep cool details.
            if(ivory*100L>=32L*total&&ivory*100L<75L*total&&parchWarm*100L>=12L*total&&parchDark*100L>=10L*total&&parchBlue*100L>=2L*total&&bright*100L>=40L*total)return PARCHMENT_ART;
            // Bright foliage and neutral surfaces coexist with a broad blue-lit dark region.
            if(roomGreen*100L>=6L*total&&roomBright*100L>=18L*total&&roomBlue*100L>=20L*total&&roomDark*100L>=30L*total&&roomDark*100L<65L*total&&roomCyan*100L>=2L*total&&roomWood*100L>=7L*total)return DUAL_LIGHT_ROOM;
            // Crimson clothes, pale violet, warm highlights and broad dark neutral fabric.
            if(winterRed*100L>=28L*total&&winterWarm*100L>=25L*total&&winterPink*100L>=3L*total&&winterDarkNeutral*100L>=22L*total&&below55*100L>=15L*total&&bright*100L>=8L*total)return WINTER_CRIMSON;
            if(crewSky*100L>=16L*total&&crewViolet*100L>=10L*total&&crewPink*100L>=5L*total&&crewWarm*100L>=9L*total&&crewNavy*100L>=10L*total&&crewDark*100L>=12L*total&&bright*100L>=6L*total)return SKY_CREW;
            if(starDark*100L>=20L*total&&starCloud*100L>=25L*total&&starCyan*100L>=10L*total&&starWarm*100L<=4L*total)return cyanNeutralLight()?CYAN_NEUTRAL_LIGHT:TEAL_STARFIELD;
            // Cool-violet gradients with substantial pale lavender; a dominant
            // rose/magenta family keeps its existing warm-pastel calibration.
            if(lavender*100L>=20L*total&&lavenderPale*100L>=15L*total&&
                lavender>=lavenderRose&&bright*100L>=20L*total)return neutralVioletMaterial()?MUTED_NEUTRAL:LAVENDER_BLOOM;
            // Bright warm/cool character lighting with dark trim. Avoid the
            // stronger navy postpass on luminous, predominantly mid/high tones.
            boolean luminousGold=nightBright*100L>=20L*total&&lightVignette*100L>=10L*total&&
                mutedWarmSurface*100L>=25L*total&&coatSkin*100L>=12L*total&&spectralBlue*100L>=10L*total&&
                spectralGold*100L>=6L*total&&nightDark*100L>=5L*total&&
                nightDark*100L<15L*total&&forestGreenMid*100L<4L*total;
            // Complementary luminous blue/violet and gold surfaces. Require
            // real warm/gold material, not a predominantly cyan night scene.
            if(spectralBlue*100L>=18L*total&&crewViolet*100L>=12L*total&&
                spectralCyan*100L>=6L*total&&spectralGold*1000L>=35L*total&&
                amberPortraitWarm*100L>=8L*total&&nightBright*100L>=12L*total&&
                nightDark*100L<35L*total&&forestGreenMid*100L<4L*total)return luminousGold?LUMINOUS_GOLD:SPECTRAL_GOLD;
            // Warm/cool chiaroscuro with luminous gold and neutral white. Preserve
            // the dedicated night-portrait route when golden highlights are absent.
            if(fireVignette*100L>=8L*total&&tealVignette*100L>=5L*total&&
                neutralVignette*100L>=6L*total&&lightVignette*100L>=5L*total&&goldVignette*100L>=5L*total)
                return warmGoldEnsemble()?WARM_GOLD_ENSEMBLE:FIRELIGHT_VIGNETTE;
            // Mixed-lit olive, lilac and charcoal portraits; a substantial
            // dark neutral population and little deep brown protect wicker and wood.
            if(officeOlive*100L>=3L*total&&officeCharcoal*100L>=20L*total&&
                officeLilac*100L>=7L*total&&officeWarm*100L>=12L*total&&officeBright*100L>=4L*total&&officeDark*100L>=15L*total&&officeBrown*100L<5L*total&&officeNeutral*100L>=16L*total)return OLIVE_CHARCOAL;
            // Warm gold and charcoal dominate, with a complementary but not
            // dominant navy component. This distinguishes mixed-lit textiles
            // from lantern landscapes whose shadows need stronger compression.
            if(amberPortraitDark*100L>=55L*total&&amberPortraitCharcoal*100L>=35L*total&&
                amberPortraitRed*100L>=20L*total&&warmGold*100L>=8L*total&&nightNavy*100L>=7L*total&&
                nightNavy*100L<30L*total&&amberPortraitBright*100L<10L*total&&nightGreen*100L<3L*total)return GOLDEN_SHADOW;
            // Amber-lit portraits have warm fabric and hair, deep charcoal
            // and little cool/olive material. Preserve established sage routes.
            if(amberPortraitWarm*100L>=14L*total&&amberPortraitRed*100L>=12L*total&&
                amberPortraitCharcoal*100L>=16L*total&&amberPortraitDark*100L>=18L*total&&
                amberPortraitNeutral*100L>=11L*total&&amberPortraitBright*100L>=5L*total&&
                amberPortraitCool*100L<3L*total&&officeOlive*1000L<35L*total&&sage*100L<3L*total)
                return vividWarmRange()?VIVID_WARM_CHARCOAL:warmPortraitGold()?WARM_GOLD_ENSEMBLE:AMBER_CHARCOAL;
            // Pale cool silver, warm skin, and substantial dark neutral material.
            if(silverPalette*1000L>=55L*total&&paleNeutral*100L>=18L*total&&
                amberPortraitWarm*100L>=20L*total&&amberPortraitDark*100L>=10L*total&&
                amberPortraitCharcoal*100L>=10L*total&&amberPortraitBright*100L>=15L*total&&nightGreen*100L<3L*total)return neutralVioletMaterial()?MUTED_NEUTRAL:LAVENDER_BLOOM;
            // Dark cool scenes with warm local illumination, not ordinary
            // blue daylight, green landscapes, or high-key portrait lighting.
            if(nightDark*100L>=60L*total&&nightNavy*100L>=18L*total&&nightWarm*100L>=6L*total&&nightGold*100L>=2L*total&&nightBright*100L<6L*total&&nightGreen*100L<4L*total)return NIGHT_LANTERN;
            // Low-key foliage and mist: reuse the mixed-light route
            // only when green/teal, deep neutral and lit foliage coexist.
            // Earlier specialized routes keep precedence over this fallback.
            if(forestShadeNeutral*100L>=18L*total&&forestChromatic*100L>=22L*total&&
                forestGreenMid*100L>=6L*total&&nightBright*100L>=2L*total&&nightBright*100L<20L*total&&
                nightNavy*100L<5L*total&&amberPortraitWarm*100L<5L*total)return DUAL_LIGHT_ROOM;
            // Low-chroma pavement, winter cloth and earth tones benefit from
            // the mixed-light targets without the stronger navy/cyan postpass.
            // Existing specialized palette routes retain precedence.
            if(mutedBroad*100L>=75L*total&&mutedMid*100L>=25L*total&&
                mutedEarth*100L>=4L*total&&mutedWarmSurface*100L>=7L*total&&
                lightVignette*100L>=6L*total&&nightDark*100L>=8L*total&&
                forestGreenMid*100L<4L*total&&crewViolet*100L<5L*total)return MUTED_NEUTRAL;
            if(luminousGold)return LUMINOUS_GOLD;
            // Strong red-led magenta night scenes have a different gamut
            // limit from blue-violet shadows or truly red scenery. A small
            // bright-glow population distinguishes luminous windows from
            // dark flat-color dusk, whose fine diffusion should stay intact.
            if(crewViolet*100L>=55L*total&&lowKeyRoseViolet*100L>=55L*total&&
                nightDark*100L>=35L*total&&nightBright*100L<8L*total&&
                lowKeyBlue*100L<15L*total&&deepVioletNight*100L<35L*total&&
                spectralGold*100L<3L*total&&forestGreenMid*100L<4L*total)
                return nightBright*200L>=total?MAGENTA_GLOW:MAGENTA_NIGHT;
            // Dim rose-violet atmospheres over broadly neutral shadows and warm
            // reflected surfaces benefit from mixed-light diffusion, not the
            // default green mixture. Keep earlier specialised routes intact.
            if(nightDark*100L>=30L*total&&nightDark*100L<50L*total&&neutralVignette*100L>=18L*total&&
                crewViolet*100L>=25L*total&&lowKeyRoseViolet*100L>=15L*total&&
                mutedWarmSurface*100L>=6L*total&&nightBright*100L<15L*total&&
                forestGreenMid*100L<4L*total)return LOW_KEY_VIOLET;
            // A pale rose/violet palette with real warm highlights and little
            // gold or green benefits from mixed-light targets. Very high-key
            // artwork requires a broad true-neutral paper area as well.
            if(nightBright*100L>=20L*total&&mutedWarmSurface*100L>=18L*total&&
                crewViolet*100L>=20L*total&&litRose*100L>=12L*total&&
                spectralGold*100L<3L*total&&nightDark*100L<20L*total&&
                forestGreenMid*100L<4L*total&&
                (nightBright*100L<55L*total||lightVignette*100L>=40L*total))return PASTEL_ROSE;
            // In cool backlighting, blue-violet and teal low/mid tones often
            // coexist with a substantial neutral shadow body and bright glints.
            // Protect visible warm/red accents and reuse spectral diffusion, keeping established scenes
            // ahead of this fallback.
            if(lowKeyBlue*100L>=30L*total&&lowKeyTeal*100L>=25L*total&&
                neutralVignette*100L>=14L*total&&nightBright*100L>=5L*total&&
                nightBright*100L<20L*total&&crewViolet*100L>=4L*total&&
                nightWarm*100L<5L*total)return blueNeutralLight()&&paleNeutral*100L>=22L*total?MUTED_NEUTRAL:paleBlueWarmMaterial()?SPECTRAL_GOLD:COOL_SPECTRAL;
            // Gold-dominant warm lighting with real deep neutral folds and red
            // accents. Protect muted olive/sage material; broad gold surfaces need spectral
            // targets and preservation of warm reflected light.
            if(nightWarm*100L>=40L*total&&spectralGold*100L>=25L*total&&
                mutedWarmSurface*100L>=45L*total&&nightDark*100L>=10L*total&&
                nightDark*100L<35L*total&&nightBright*100L>=12L*total&&
                nightBright*100L<35L*total&&neutralVignette*100L>=5L*total&&
                forestGreenMid*100L<10L*total&&lowKeyBlue*100L<10L*total&&
                officeOlive*100L<13L*total)return WARM_GOLD;
            // The same warm illumination in a mixed ensemble includes more
            // cool costume area in wide framing. Preserve the original warm
            // gold route and only extend it to a broader palette envelope.
            if(warmGoldEnsemble())return WARM_GOLD_ENSEMBLE;
            // Mid-key muted sage and cream/blue garments: use neutral mixed
            // diffusion instead of default local green screening. Keep the
            // established warm-fabric and high-key foliage routes ahead.
            if(mutedBroad*100L>=70L*total&&mutedMid*100L>=40L*total&&
                sage*100L>=10L*total&&nightBright*100L>=8L*total&&nightBright*100L<20L*total&&
                mutedWarmSurface*100L>=8L*total&&nightDark*100L>=15L*total&&nightDark*100L<40L*total)
                return MUTED_SAGE_MATERIAL;
            // Deep teal cloth with warm illuminated surfaces; the neutral
            // mixed-light kernel removes olive contamination without crushing
            // folds. Exclude predominantly blue, violet and gold palettes.
            if(mutedBroad*100L>=55L*total&&mutedMid*100L<18L*total&&mutedWarmSurface*100L>=20L*total&&
                nightDark*100L>=35L*total&&nightDark*100L<60L*total&&lowKeyTeal*100L>=15L*total&&
                lowKeyBlue*100L<5L*total&&crewViolet*100L<5L*total&&spectralGold*100L<6L*total&&
                nightBright*100L>=5L*total&&nightBright*100L<16L*total)
                return TEAL_WARM_MATERIAL;
            // Yellow fabric and muted sage under strong sunlight. Preserve
            // source yellow with the existing warm daylight targets rather
            // than adding muted olive or warm orange to the folds.
            if(spectralGold*100L>=18L*total&&sage*100L>=8L*total&&mutedWarmSurface*100L>=40L*total&&
                nightBright*100L>=15L*total&&nightDark*100L<15L*total&&lowKeyBlue*100L<5L*total)
                return GOLD_SAGE_MATERIAL;
            // Bright neutral knit with a smaller sage/olive accent. Keep
            // earlier high-key landscape and portrait palettes intact.
            if(mutedBroad*100L>=70L*total&&sage*100L>=12L*total&&
                lightVignette*100L>=30L*total&&nightBright*100L>=45L*total&&
                nightDark*100L<15L*total&&mutedWarmSurface*100L>=20L*total&&
                spectralGold*100L<15L*total)return BRIGHT_SAGE_MATERIAL;
            // Mid-key warm rose/cream material with muted intermediate tones.
            // The neutral mixed-light diffuser preserves skin and knit relief.
            if(mutedWarmSurface*100L>=60L*total&&mutedMid*100L>=15L*total&&
                amberPortraitWarm*100L>=45L*total&&nightBright*100L>=5L*total&&
                nightBright*100L<25L*total&&nightDark*100L<25L*total&&
                spectralGold*100L<10L*total&&forestGreenMid*100L<3L*total)
                return WARM_NEUTRAL_MATERIAL;
            // Predominantly deep blue light with a minority of warm/rose
            // apparel. The prismatic target works without the cyan postpass,
            // which can coarsen a diffuse light gradient.
            if(nightDark*100L>=60L*total&&lowKeyBlue*100L>=55L*total&&
                mutedWarmSurface*100L>=10L*total&&crewViolet*100L>=8L*total&&
                nightBright*100L<5L*total)return DARK_BLUE_ACCENT;
            // Broad daylight cyan-blue sky with green material or foliage.
            // The calibrated prismatic diffuser breaks repetitive sky
            // patterns and retains richer cyan in a reflective-paper mix.
            if(sunriseSky*100L>=38L*total&&spectralCyan*100L>=50L*total&&
                forestGreenMid*100L>=8L*total&&lowKeyBlue*100L<10L*total&&
                prismCyan*100L>=38L*total)return CYAN_SKY_CITY;
            // Predominantly blue scenes with both low-key blue and pale cool
            // surfaces: keep their tonal separation and avoid muddy teal/grey.
            // Reuse the calibrated sky diffuser only after more specific routes.
            if(coolBlueTonalRange())return SKY_CREW;
            if(vividWarmRange())return VIVID_WARM;
            // Pale daylight interleaved with cool-blue and gold material.
            // More specific snow, sage and pastel routes keep precedence.
            if(nightBright*100L>=38L*total&&paleNeutral*100L>=45L*total&&mutedBroad*100L>=55L*total&&
                snowBlue*100L>=10L*total&&spectralGold*100L>=8L*total&&nightDark*100L<12L*total&&
                forestGreenMid*100L<8L*total)return HIGH_KEY_MIXED;
            // Extend existing calibrated targets to complementary palette
            // families only after the established specialized cases.
            if(mutedWarmTwilight())return LUMINOUS_GOLD;
            if(mutedCoolPortrait())return LOW_KEY_VIOLET;
            if(mutedTealPortrait())return MUTED_NEUTRAL;
            if(darkWarmPortrait())return DUAL_LIGHT_ROOM;
            if(roseWithGold())return PASTEL_ROSE;
            if(warmGoldSurface())return WARM_GOLD_ENSEMBLE;
            if(autumnMixedMaterial())return WARM_GOLD_ENSEMBLE;
            if(blueNeutralLight())return MUTED_NEUTRAL;
            if(paleCoolLight())return paleBlueWarmMaterial()?SPECTRAL_GOLD:COOL_SPECTRAL;
            if(neutralCoolTextile()||violetWarmLowKey())return MUTED_NEUTRAL;
            if(brightSagePortrait())return BRIGHT_SAGE_MATERIAL;
            if(warmPortraitGold())return WARM_GOLD_ENSEMBLE;
            if(complementaryDaylightMaterial())return WARM_GOLD_ENSEMBLE;
            if(warmOliveSky())return PASTEL_ROSE;
            if(paleBlueRedMaterial())return COOL_LOW_KEY;
            if(palePaperWarmInk())return HIGH_KEY_MIXED;
            if(mutedWarmBuiltMaterial())return WARM_GOLD_ENSEMBLE;
            if(coolVioletGreenDaylight())return COOL_VIOLET_GREEN;
            if(neutralVioletMaterial()||paleBlueVioletMaterial())return MUTED_NEUTRAL;
            if(paleRoseVioletMaterial())return PASTEL_ROSE;
            if(darkCrimsonMaterial())return MAGENTA_NIGHT;
            if(mixedTwilightMaterial())return COOL_SPECTRAL;
            if(warmRoseWindow())return LOW_KEY_VIOLET;
            if(brightWarmPinkMaterial())return SPECTRAL_GOLD;
            if(subduedRoseMaterial())return PASTEL_ROSE;
            if(redRimDarkMaterial())return LAVENDER_BLOOM;
            if(brightCyanMaterial())
                return paleNeutral*100L>=40L*total&&(nightBright*100L<60L*total||litRose*100L<4L*total)
                    ?PASTEL_ROSE:TEAL_STARFIELD;
            return NONE;
        }
        // Broad luminous cyan/azure material: calibrated mixed-pigment
        // diffusion restores cyan instead of the default blue/green screen.
        // Separate pale neutral material from chromatic water and high-key
        // rose/cyan light, and retain previously specialised scenes.
        private boolean brightCyanMaterial(){
            return spectralCyan*100L>=48L*total&&spectralBlue*100L>=38L*total&&
                cyanSea*100L>=25L*total&&prismCyan*100L>=33L*total&&
                nightDark*100L<6L*total&&nightBright*100L>=30L*total&&
                forestGreenMid*100L<5L*total&&red*100L<5L*total;
        }
        // Dark surfaces lit by red rims need fine diffusion and neutral
        // shadow separation rather than the ordinary dark-area screen.
        // Distinguish violet/blue fill from warm red-lit charcoal, and
        // do not alter green-lit or isolated vivid red scenes.
        private boolean redRimDarkMaterial(){
            if(nightDark*100L<60L*total||nightBright*100L>=5L*total||
                red*100L<15L*total||spectralBlue*100L>=8L*total||
                spectralCyan*100L>=3L*total||forestGreenMid*100L>=3L*total||
                nightGreen*100L>=3L*total)return false;
            boolean violetFill=nightDark*100L>=70L*total&&below55*100L>=65L*total&&
                prismViolet*100L>=10L*total&&deepVioletNight*100L>=10L*total&&
                nightGold*100L<5L*total&&nightWarm*100L>=15L*total;
            boolean warmChar=nightWarm*100L>=32L*total&&red*100L>=25L*total&&
                mutedBroad*100L>=48L*total&&below55*100L>=45L*total&&nightGold*100L<10L*total;
            return violetFill||warmChar;
        }
        // Pale cool blue textiles and distinctly warm intermediate
        // material; retain the calibrated warm/cool spectral target.
        private boolean paleBlueWarmMaterial(){
            return nightBright*100L>=30L*total&&nightBright*100L<60L*total&&
                nightDark*100L<5L*total&&paleNeutral*100L>=40L*total&&spectralBlue*100L>=35L*total&&
                violet*100L>=25L*total&&mutedWarmSurface*100L>=18L*total&&nightWarm*100L>=8L*total&&forestGreenMid*100L<3L*total;
        }
        // High-key warm pink fabric/skin and paper; retain separate
        // blush tones rather than the broad green screening.
        private boolean brightWarmPinkMaterial(){
            return nightBright*100L>=70L*total&&paleNeutral*100L>=50L*total&&
                nightWarm*100L>=20L*total&&mutedWarmSurface*100L>=35L*total&&red*100L>=10L*total&&
                spectralBlue*100L<5L*total&&spectralCyan*100L<3L*total&&nightDark*100L<5L*total;
        }
        // Rose-violet and warm intermediate material in subdued light.
        // Keep bright gold and the earlier low-key violet/rose cases.
        private boolean subduedRoseMaterial(){
            return nightBright*100L<15L*total&&nightDark*100L<35L*total&&
                mutedWarmSurface*100L>=35L*total&&nightWarm*100L>=15L*total&&red*100L>=6L*total&&
                paleNeutral*100L>=5L*total&&prismViolet*100L>=3L*total&&spectralCyan*100L<3L*total&&forestGreenMid*100L<3L*total&&
                (spectralGold*100L<5L*total||mutedBroad*100L>=50L*total&&nightDark*100L>=12L*total);
        }
        // Very dark violet-dominant materials need tonal separation, not
        // a broad teal ink screen. Retain true black and use fine relief.
        private boolean darkVioletRelief(){
            return nightDark*100L>=50L*total&&nightBright*100L<10L*total&&
                lowKeyBlue*100L>=55L*total&&prismViolet*100L>=25L*total&&
                spectralCyan*100L<5L*total&&red*100L<6L*total&&
                lowKeyTeal*100L<45L*total&&deepVioletNight*100L>=5L*total&&deepVioletNight*100L<27L*total;
        }
        // Violet illumination with real blue/red chroma and midtone
        // surfaces; protect dense, dark violet scenes and bright daylight.
        private boolean violetPaperNight(){
            return violet*100L>=60L*total&&spectralBlue*100L>=60L*total&&
                prismViolet*100L>=50L*total&&mutedBroad*100L<45L*total&&
                nightDark*100L>=15L*total&&nightDark*100L<32L*total;
        }
        // A muted cyan/teal scene with near-neutral intermediate surfaces.
        // Purely chromatic water/sky and bright paper retain their targets.
        private boolean cyanNeutralLight(){
            return nightDark*100L>=25L*total&&nightDark*100L<50L*total&&
                lowKeyTeal*100L>=55L*total&&spectralCyan*100L>=30L*total&&
                mutedBroad*100L>=50L*total&&paleNeutral*100L<15L*total&&
                nightWarm*100L<3L*total&&nightBright*100L<10L*total;
        }
        // Blue/cyan ambience and a separate warm midtone population.
        // Route to spectral diffusion to retain both rather than warming
        // the complete frame or flattening the warm material.
        private boolean mixedTwilightMaterial(){
            return spectralCyan*100L>=25L*total&&spectralBlue*100L>=25L*total&&
                lowKeyTeal*100L>=25L*total&&nightDark*100L>=10L*total&&nightDark*100L<30L*total&&
                warmPortrait*100L>=8L*total&&nightWarm*100L>=5L*total&&
                nightBright*100L<50L*total&&forestGreenMid*100L<5L*total;
        }
        // Muted rose-lit material with violet midtones, not sunny gold.
        private boolean warmRoseWindow(){
            return prismViolet*100L>=15L*total&&nightDark*100L>=10L*total&&nightDark*100L<45L*total&&
                nightBright*100L>=8L*total&&nightBright*100L<26L*total&&mutedWarmSurface*100L>=35L*total&&
                nightWarm*100L>=8L*total&&spectralCyan*100L<5L*total&&spectralBlue*100L<6L*total&&
                paleNeutral*100L>=15L*total;
        }
        // Neutral fabric and ink next to muted violet midtones. Preserve
        // chromatic greens and dark or high-key specialized routes.
        private boolean neutralVioletMaterial(){
            return mutedBroad*100L>=80L*total&&nightDark*100L>=10L*total&&nightDark*100L<60L*total&&
                paleNeutral*100L>=15L*total&&violet*100L>=5L*total&&prismViolet*100L>=3L*total&&red*100L<3L*total&&
                forestGreenMid*100L<2L*total&&nightBright*100L>=5L*total;
        }
        // Cool blue-violet interleaved with substantial pale paper or
        // fabric; suppress broad green screening while retaining folds.
        private boolean paleBlueVioletMaterial(){
            return violet*100L>=30L*total&&spectralBlue*100L>=30L*total&&
                paleNeutral*100L>=33L*total&&nightDark*100L<15L*total&&
                spectralGold*100L<3L*total&&forestGreenMid*100L<3L*total&&nightBright*100L>=10L*total;
        }
        // Substantial warm blush/rose beside pale material and violet mids,
        // rather than a predominantly gold or warm-only portrait.
        private boolean paleRoseVioletMaterial(){
            return nightWarm*100L>=20L*total&&mutedWarmSurface*100L>=30L*total&&
                paleNeutral*100L>=30L*total&&prismViolet*100L>=10L*total&&violet*100L>=5L*total&&
                nightDark*100L<15L*total&&spectralGold*100L<6L*total&&forestGreenMid*100L<8L*total;
        }
        // Deep crimson illumination in neutral black material, with very
        // little blue or paper white. Keep saturated flat-red backgrounds
        // and brighter red portraits on their existing paths.
        private boolean darkCrimsonMaterial(){
            return nightDark*100L>=60L*total&&nightWarm*100L>=25L*total&&red*100L>=20L*total&&
                mutedBroad*100L>=60L*total&&spectralBlue*100L<3L*total&&nightBright*100L<10L*total;
        }
        // Cool violet midtones beside pale neutral light and green material.
        // Use the calibrated cool spectral diffusion rather than shadow
        // recovery or a green screen; keep dark and red-heavy scenes separate.
        private boolean coolVioletGreenDaylight(){
            return nightBright*100L>=25L*total&&nightBright*100L<68L*total&&nightDark*100L<15L*total&&
                paleNeutral*100L>=27L*total&&forestGreenMid*100L>=15L*total&&
                violet*100L>=8L*total&&prismViolet*100L>=5L*total;
        }
        // Moderate warm daylight on muted gold, brown and gray materials.
        // Fine warm-gold diffusion avoids olive contamination in neutral
        // masonry, rails and cast shadows. Keep strongly cyan/green scenes,
        // pale paper and dark night illumination on their established routes.
        private boolean mutedWarmBuiltMaterial(){
            return nightBright*100L>=15L*total&&nightBright*100L<38L*total&&
                nightDark*100L>=8L*total&&nightDark*100L<45L*total&&
                spectralGold*100L>=18L*total&&nightWarm*100L>=12L*total&&
                mutedWarmSurface*100L>=30L*total&&mutedBroad*100L>=45L*total&&
                spectralBlue*100L<12L*total&&spectralCyan*100L<5L*total&&
                olive*100L>=2L*total&&forestGreenMid*100L<5L*total;
        }
        // Pale neutral paper with warm ink, gold and low-chroma details.
        // Prefer fine mixed daylight diffusion so black ink strokes retain
        // neutral separation rather than inheriting the ordered green screen.
        // Strong blue, cyan or dense golden washes keep their earlier routes.
        private boolean palePaperWarmInk(){
            return nightBright*100L>=45L*total&&paleNeutral*100L>=45L*total&&
                mutedBroad*100L>=65L*total&&nightWarm*100L>=10L*total&&
                spectralGold*100L>=5L*total&&spectralGold*100L<25L*total&&
                spectralBlue*100L<8L*total&&spectralCyan*100L<10L*total&&
                parchDark*400L>=total&&nightDark*100L<28L*total;
        }
        // High-key blue/cyan material with warm crimson/rose accents and
        // intermediate cool shadows: preserve the fine teal-starfield diffusion
        // target rather than ordering the green screen across the pale fabric.
        // Strong gold illumination and deep night scenes retain earlier routes.
        private boolean paleBlueRedMaterial(){
            return spectralGold*100L<5L*total&&spectralBlue*100L>=28L*total&&
                spectralCyan*100L>=18L*total&&nightWarm*100L>=15L*total&&
                paleNeutral*100L>=20L*total&&nightBright*100L>=27L*total&&
                nightDark*100L<23L*total&&lowKeyBlue*100L>=12L*total;
        }
        // Sunset light with genuinely warm orange, gold, blue/cyan sky and
        // olive/green material. Reuse the rose-light diffuser to retain the
        // cool railing and vegetation separation without coarse clusters.
        // Do not route merely yellow-blue backlighting or low-warmth foliage.
        private boolean warmOliveSky(){
            return nightWarm*100L>=15L*total&&forestGreenMid*100L>=3L*total&&
                spectralGold*100L>=5L*total&&spectralBlue*100L>=4L*total&&
                spectralCyan*100L>=2L*total&&forestChromatic*100L>=8L*total&&
                olive*100L>=3L*total&&sunGold*100L>=5L*total;
        }
        // Warm-gold and rose material under pale daylight with independent
        // blue and cyan accents. Reuse the warm-gold target for complementary
        // cloth and skin, while leaving night, foliage and neutral scenes alone.
        private boolean complementaryDaylightMaterial(){
            return nightBright*100L>=12L*total&&nightDark*100L<24L*total&&
                paleNeutral*100L>=10L*total&&spectralBlue*100L>=9L*total&&
                spectralCyan*100L>=6L*total&&spectralGold*100L>=13L*total&&
                nightWarm*100L>=25L*total&&mutedWarmSurface*100L>=35L*total&&
                forestGreenMid*100L<6L*total;
        }
        private boolean mutedWarmTwilight(){
            return mutedBroad*100L>=65L*total&&mutedMid*100L>=30L*total&&
                mutedWarmSurface*100L>=30L*total&&amberPortraitWarm*100L>=18L*total&&
                spectralGold*100L>=4L*total&&nightBright*100L<8L*total&&nightDark*100L<55L*total&&
                crewViolet*100L>=8L*total&&lowKeyRoseViolet*100L>=6L*total;
        }
        // Preserve blue-violet fabric/skin separation in cool muted palettes,
        // particularly with broad violet midtones or very deep navy shadows.
        private boolean mutedCoolPortrait(){
            return mutedBroad*100L>=70L*total&&paleNeutral*100L>=4L*total&&
                nightDark*100L>=8L*total&&nightDark*100L<82L*total&&spectralGold*100L<5L*total&&
                nightWarm*100L<15L*total&&forestGreenMid*100L<3L*total&&lowKeyBlue*100L>=30L*total&&
                (crewViolet*100L>=30L*total||nightDark*100L>=65L*total);
        }
        // Teal textiles with a complementary warm skin/fabric population
        // use the mixed-light targets without the extra cyan fractional pass.
        private boolean mutedTealPortrait(){
            return mutedBroad*100L>=65L*total&&paleNeutral*100L>=4L*total&&
                nightDark*100L>=8L*total&&nightDark*100L<82L*total&&spectralGold*100L<5L*total&&
                nightWarm*100L>=5L*total&&nightWarm*100L<15L*total&&forestGreenMid*100L<3L*total&&
                lowKeyTeal*100L>=30L*total&&spectralCyan*100L>=20L*total&&mutedWarmSurface*100L>=15L*total;
        }
        private boolean darkWarmPortrait(){
            return nightDark*100L>=42L*total&&neutralVignette*100L>=40L*total&&mutedBroad*100L>=75L*total&&
                lowKeyBlue*100L<5L*total&&mutedWarmSurface*100L>=18L*total&&spectralGold*100L>=7L*total&&
                nightBright*100L<=10L*total&&red*100L<10L*total;
        }
        private boolean roseWithGold(){
            return litRose*100L>=10L*total&&crewViolet*100L>=20L*total&&mutedWarmSurface*100L>=25L*total&&
                nightBright*100L>=20L*total&&nightDark*100L<15L*total&&spectralGold*100L>=7L*total&&
                spectralGold*100L<15L*total&&forestGreenMid*100L<4L*total;
        }
        // Broad gold material plus warm midtones, rather than white-dominated
        // yellow highlights. Keep cool accents and dark shadows on other routes.
        private boolean warmGoldSurface(){
            return spectralGold*100L>=40L*total&&nightWarm*100L>=25L*total&&
                mutedWarmSurface*100L>=48L*total&&nightBright*100L>=20L*total&&
                nightDark*100L<8L*total&&lowKeyBlue*100L<3L*total&&forestGreenMid*100L<3L*total;
        }
        // Red-orange and gold foliage with a complementary green population
        // and both highlights and shadows: re-use the colour-preserving
        // warm-gold diffuser, without applying it to blue-sky dominant art.
        // Low-key blue material with a substantial pale highlight population:
        // use the mixed-neutral target rather than suppressing the cool colours.
        private boolean blueNeutralLight(){
            return mutedBroad*100L>=22L*total&&paleNeutral*100L>=5L*total&&spectralBlue*100L>=50L*total&&
                lowKeyBlue*100L>=50L*total&&nightDark*100L>=5L*total&&nightDark*100L<37L*total&&
                nightWarm*100L<5L*total&&forestGreenMid*100L<3L*total&&nightBright*100L>=3L*total&&nightBright*100L<25L*total;
        }
        // High-key blue/silver and cool fabrics across the neutral-to-cyan range.
        private boolean paleCoolLight(){
            return paleNeutral*100L>=60L*total&&nightBright*100L>=40L*total&&spectralBlue*100L>=15L*total&&
                nightWarm*100L<5L*total&&lowKeyBlue*100L<20L*total&&lowKeyTeal*100L<20L*total&&forestGreenMid*100L<3L*total;
        }
        private boolean neutralCoolTextile(){
            return mutedBroad*100L>=85L*total&&mutedMid*100L>=45L*total&&paleNeutral*100L>=23L*total&&
                nightDark*100L>=15L*total&&nightDark*100L<45L*total&&nightBright*100L>=4L*total&&nightBright*100L<25L*total&&
                nightWarm*100L<5L*total&&lowKeyBlue*100L>=8L*total&&lowKeyBlue*100L<25L*total&&spectralGold*100L<2L*total&&forestGreenMid*100L<3L*total;
        }
        // Neutral shadow body with warm and violet complementary midtones.
        private boolean violetWarmLowKey(){
            return nightDark*100L>=40L*total&&nightDark*100L<70L*total&&neutralVignette*100L>=33L*total&&
                mutedBroad*100L>=35L*total&&crewViolet*100L>=5L*total&&nightWarm*100L>=15L*total&&nightWarm*100L<70L*total&&
                mutedWarmSurface*100L>=20L*total&&spectralGold*100L<20L*total&&forestGreenMid*100L<3L*total&&
                nightBright*100L<15L*total&&amberPortraitWarm*100L>=15L*total;
        }
        private boolean brightSagePortrait(){
            return sage*100L>=12L*total&&forestGreenMid*100L>=4L*total&&paleNeutral*100L>=65L*total&&
                nightBright*100L>=45L*total&&mutedBroad*100L>=75L*total&&nightWarm*100L<18L*total&&
                lowKeyBlue*100L<10L*total&&nightDark*100L<15L*total;
        }
        // Warm highlights over large softly coloured surfaces, excluding the
        // highly saturated ember and deep charcoal families.
        private boolean warmPortraitGold(){
            return nightWarm*100L>=40L*total&&spectralGold*100L>=20L*total&&mutedWarmSurface*100L>=66L*total&&
                amberPortraitWarm*100L>=45L*total&&mutedBroad*100L>=30L*total&&spectralBlue*100L<3L*total&&
                lowKeyBlue*100L<3L*total&&forestGreenMid*100L<3L*total&&nightBright*100L>=8L*total&&nightDark*100L<35L*total;
        }
        private boolean autumnMixedMaterial(){
            return red*100L>=18L*total&&nightWarm*100L>=20L*total&&
                spectralGold*100L>=9L*total&&fireOrange*100L>=10L*total&&fireRed*100L>=15L*total&&
                spectralBlue*100L<10L*total&&spectralCyan*100L<12L*total&&forestGreenMid*100L>=3L*total&&
                nightDark*100L>=4L*total&&nightBright*100L>=5L*total;
        }
        private boolean vividWarmRange(){
            return vividWarm*100L>=20L*total&&fireRed*100L>=35L*total&&fireOrange*100L>=20L*total&&
                spectralGold*100L>=12L*total&&nightDark*100L>=12L*total&&nightWarm*100L>=55L*total&&
                mutedBroad*100L>=1L*total&&lowKeyBlue*100L<5L*total&&forestGreenMid*100L<5L*total;
        }
        private boolean coolBlueTonalRange(){
            return spectralBlue*100L>=70L*total&&crewSky*100L>=30L*total&&
                snowBlue*100L>=20L*total&&paleNeutral*100L>=3L*total&&
                lowKeyBlue*100L>=30L*total&&forestGreenMid*100L<3L*total&&red*100L<3L*total;
        }
        private boolean warmGoldEnsemble(){
            return nightWarm*100L>=44L*total&&spectralGold*100L>=20L*total&&
                mutedWarmSurface*100L>=45L*total&&nightDark*100L>=10L*total&&nightDark*100L<35L*total&&
                nightBright*100L>=10L*total&&nightBright*100L<35L*total&&neutralVignette*100L>=5L*total&&
                forestGreenMid*100L<10L*total&&lowKeyBlue*100L<15L*total&&officeOlive*100L<13L*total;
        }
        private boolean brightSageMaterial(){
            return sage*100L>=15L*total&&forestGreenMid*100L>=18L*total&&
                nightBright*100L>=20L*total&&nightBright*100L<35L*total&&
                mutedBroad*100L>=70L*total&&nightDark*100L<30L*total&&
                amberPortraitWarm*100L<20L*total&&lightVignette*100L>=10L*total&&red*100L<15L*total;
        }
    }

    private SageScene(){}
}
