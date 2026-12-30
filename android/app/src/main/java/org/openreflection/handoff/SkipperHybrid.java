// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Calibrated serpentine diffusion with flat-only ink-choice jitter. */
final class SkipperHybrid {
    static final int BALANCED=106,STRONGER=107,NIGHT_PORTRAIT=118;
    static final String BALANCED_NAME="Skipper Balanced",STRONGER_NAME="Skipper Stronger Fills",NIGHT_NAME="Skipper Night Portrait";
    private static final int SHADOW_LIMIT=64, EXCLUDE_NEARBY=81, RADIUS=3, CHROMA_FLAG=64;
    private static final int[] DX={1,-1,0,1},DY={0,1,1,1};
    private static final float[] FS={7f/16,3f/16,5f/16,1f/16},APPROX={.5f,.25f,.25f,0};

    static boolean valid(int mode){return mode==BALANCED||mode==STRONGER||mode==NIGHT_PORTRAIT||NeonGamut.valid(mode)||PastelGamut.valid(mode);}
    static String name(int mode){return PastelGamut.valid(mode)?PastelGamut.name(mode):NeonGamut.valid(mode)?NeonGamut.name(mode):mode==NIGHT_PORTRAIT?NIGHT_NAME:mode==STRONGER?STRONGER_NAME:BALANCED_NAME;}
    // Local source-based protection for low-chroma sage fills, regardless
    // of scene classification. Strong greens retain the ordered screen.
    static float sageLocal(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
        return ramp((g-r-1)/4f)*ramp((g-b-1)/5f)*ramp((64-span)/25f)*ramp((l-68)/35f)*ramp((238-l)/26f);
    }
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}

    // A fine-grain calibration correction for intense red-orange and gold.
    // Keep neutral skin/white highlights on the original calibrated target;
    // bounded smooth hue/luminance masks preserve local dark red relief.
    static int vividWarmTarget(int c,int t,int strength){
        int r=c>>16&255,g=c>>8&255,b=c&255,R=t>>16&255,G=t>>8&255,B=t&255;
        float y=Quality.luma(c),power=strength/100f;
        float red=ramp((r-g-24)/35f)*ramp((r-b-40)/40f)*ramp((50-(g-b))/25f)*ramp((y-22)/25f)*ramp((180-y)/42f)*6*power;
        float gold=ramp((r-b-45)/60f)*ramp((g-b-16)/42f)*ramp((y-65)/35f)*ramp((250-y)/25f)*18*power;
        float dark=ramp((y-5)/15f)*ramp((105-y)/30f)*ramp((r-g-8)/27f)*ramp((g-b+5)/18f)*3*power;
        return Ultra.rgb(Render.clip(Math.round(R+red+.5f*gold-.3f*dark)),Render.clip(Math.round(G-.55f*red+gold-dark)),Render.clip(Math.round(B-.55f*red-.7f*gold-dark)));
    }

    // Preserve the ordinary calibrated target in delicate pale and skin
    // transitions, without blurring image detail or changing pure pigment IDs.
    static int retainHighKeyTarget(int c,int original,int t){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
        float pale=.7f*ramp((55-span)/35f)*ramp((l-145)/35f);
        float skin=.3f*ramp((r-g-5)/10f)*ramp((40-(r-g))/10f)*ramp((g-b+3)/12f)*ramp((40-(g-b))/14f)*ramp((l-125)/35f);
        float m=Math.max(pale,skin);
        if(m<=0)return t;
        return Ultra.rgb(Render.clip(Math.round((t>>16&255)*(1-m)+(original>>16&255)*m)),Render.clip(Math.round((t>>8&255)*(1-m)+(original>>8&255)*m)),Render.clip(Math.round((t&255)*(1-m)+(original&255)*m)));
    }

    static int lavenderTarget(int c,int t,int strength){
        int r=c>>16&255,g=c>>8&255,b=c&255,R=t>>16&255,G=t>>8&255,B=t&255;
        float y=Quality.luma(c),p=strength/100f;
        float violet=ramp((r-g-1)/14f)*ramp((b-g-4)/16f)*ramp((y-50)/25f)*ramp((245-y)/25f)*p*8;
        float light=ramp((y-145)/40f)*ramp((250-y)/20f)*p*4;
        float shadow=ramp((y-5)/15f)*ramp((100-y)/25f)*p*8;
        float mid=ramp((y-55)/25f)*ramp((170-y)/38f);
        float m=.35f+(1-.35f)*mid;
        violet*=ramp((b-r+2)/18f);
        return Ultra.rgb(Render.clip(Math.round(R-.8f*violet*m+light-shadow)),
            Render.clip(Math.round(G+1.5f*violet*m+light-shadow)),
            Render.clip(Math.round(B+1.5f*violet*m+light-shadow)));
    }

    private static final float WARM_LIGHT=4f,WARM_GREEN=3f,WARM_YELLOW=3f;
    static byte[] raster(int[] source,Panel panel,int mode,int strength,int cutoff){
        return raster(source,panel,mode,strength,cutoff,false);
    }
    static byte[] raster(int[] source,Panel panel,int mode,int strength,int cutoff,boolean dualNeon){
        return raster(source,panel,mode,strength,cutoff,dualNeon,false);
    }
    static byte[] raster(int[] source,Panel panel,int mode,int strength,int cutoff,boolean dualNeon,boolean builtInSkipper){
        return raster(source,panel,mode,strength,cutoff,dualNeon,builtInSkipper,false);
    }
    static byte[] raster(int[] source,Panel panel,int mode,int strength,int cutoff,boolean dualNeon,boolean builtInSkipper,boolean diffusedLight){
        return raster(source,panel,mode,strength,cutoff,dualNeon,builtInSkipper,diffusedLight,SageScene.NONE);
    }
    static byte[] raster(int[] source,Panel panel,int mode,int strength,int cutoff,boolean dualNeon,boolean builtInSkipper,boolean diffusedLight,int sageScene){
        return raster(source,panel,mode,strength,cutoff,dualNeon,builtInSkipper,diffusedLight,sageScene,false);
    }
    static byte[] raster(int[] source,Panel panel,int mode,int strength,int cutoff,boolean dualNeon,boolean builtInSkipper,boolean diffusedLight,int sageScene,boolean allowSageHair){
        boolean darkVioletRelief=sageScene==SageScene.DARK_VIOLET_RELIEF;
        boolean violetPaper=sageScene==SageScene.VIOLET_PAPER||sageScene==SageScene.LOW_VIOLET_PAPER;
        boolean cyanNeutralLight=sageScene==SageScene.CYAN_NEUTRAL_LIGHT;
        if(darkVioletRelief)sageScene=SageScene.LAVENDER_BLOOM;
        if(sageScene==SageScene.VIOLET_PAPER)sageScene=SageScene.MUTED_NEUTRAL;
        if(sageScene==SageScene.LOW_VIOLET_PAPER)sageScene=SageScene.LOW_KEY_VIOLET;
        if(cyanNeutralLight)sageScene=SageScene.TEAL_STARFIELD;
        boolean highKeyMixed=sageScene==SageScene.HIGH_KEY_MIXED;
        if(highKeyMixed)sageScene=SageScene.DUAL_LIGHT_ROOM;
        boolean vividWarm=sageScene==SageScene.VIVID_WARM||sageScene==SageScene.VIVID_WARM_CHARCOAL;
        if(sageScene==SageScene.VIVID_WARM_CHARCOAL)sageScene=SageScene.AMBER_CHARCOAL;
        else if(sageScene==SageScene.VIVID_WARM)sageScene=SageScene.NONE;
        boolean forestTeal=sageScene==SageScene.FOREST_TEAL_MIST;
        boolean forestMist=forestTeal||sageScene==SageScene.FOREST_MOSS_MIST;
        boolean brightSageMaterial=forestMist||sageScene==SageScene.BRIGHT_SAGE_MATERIAL;
        boolean darkBlueAccent=sageScene==SageScene.DARK_BLUE_ACCENT;
        boolean cyanSkyCity=sageScene==SageScene.CYAN_SKY_CITY;
        boolean warmGoldEnsemble=sageScene==SageScene.WARM_GOLD_ENSEMBLE;
        if(warmGoldEnsemble)sageScene=SageScene.WARM_GOLD;
        if(brightSageMaterial||sageScene==SageScene.WARM_NEUTRAL_MATERIAL)sageScene=SageScene.MUTED_NEUTRAL;
        if(darkBlueAccent||cyanSkyCity)sageScene=SageScene.SPECTRAL_PRISM;
        if(sageScene==SageScene.MUTED_SAGE_MATERIAL)sageScene=SageScene.MUTED_NEUTRAL;
        if(sageScene==SageScene.TEAL_WARM_MATERIAL)sageScene=SageScene.DUAL_LIGHT_ROOM;
        if(sageScene==SageScene.GOLD_SAGE_MATERIAL)sageScene=SageScene.SUNFLOWER_DAYLIGHT;
        boolean coolVioletGreen=sageScene==SageScene.COOL_VIOLET_GREEN;
        if(coolVioletGreen||sageScene==SageScene.COOL_SPECTRAL)sageScene=SageScene.SPECTRAL_PRISM;
        boolean mutedShadedRose=sageScene==SageScene.MUTED_SHADED_ROSE;
        boolean shadedRose=builtInSkipper&&(sageScene==SageScene.SHADED_ROSE||mutedShadedRose);
        boolean brightCoastal=sageScene==SageScene.BRIGHT_COASTAL_LIGHT;
        boolean pastelRose=brightCoastal||sageScene==SageScene.PASTEL_ROSE||sageScene==SageScene.SHADED_ROSE||mutedShadedRose;
        if(pastelRose)sageScene=SageScene.DUAL_LIGHT_ROOM;
        boolean magentaGlow=sageScene==SageScene.MAGENTA_GLOW;
        boolean magentaNight=sageScene==SageScene.MAGENTA_NIGHT||magentaGlow;
        boolean lowKeyViolet=sageScene==SageScene.LOW_KEY_VIOLET||magentaNight;
        if(lowKeyViolet)sageScene=SageScene.DUAL_LIGHT_ROOM;
        boolean mutedNeutral=sageScene==SageScene.MUTED_NEUTRAL;
        if(mutedNeutral)sageScene=SageScene.DUAL_LIGHT_ROOM;
        boolean warmGold=sageScene==SageScene.WARM_GOLD;
        boolean luminousGold=sageScene==SageScene.LUMINOUS_GOLD;
        boolean spectralGold=sageScene==SageScene.SPECTRAL_GOLD||luminousGold||warmGold;
        if(spectralGold)sageScene=SageScene.DUAL_LIGHT_ROOM;
        boolean detailedCharcoal=sageScene==SageScene.GOLDEN_SHADOW;
        if(detailedCharcoal)sageScene=SageScene.AMBER_CHARCOAL;
        if(dualNeon)DualNeon.tone(source,strength);
        int w=FrameTools.width(source),h=source.length/w;
        int navyReach=Math.max(1,Math.round(w*4/1200f));
        int sheenReach=Math.max(1,Math.round(w*8/1200f));
        boolean mutedDaylight=builtInSkipper&&!dualNeon&&strength>=70&&
            mode!=STRONGER&&mode!=NIGHT_PORTRAIT&&MutedDaylight.matches(source,w)&&
            (mode==BALANCED||NeonGamut.valid(mode)&&NeonGamut.confidence(source,w)==0||
                PastelGamut.valid(mode)&&PastelGamut.confidence(source,w)==0);
        boolean warmSage=allowSageHair&&builtInSkipper&&!dualNeon&&!diffusedLight&&strength>=70&&
            SageHairInk.acceptsScene(sageScene)&&
            (mode==BALANCED||NeonGamut.valid(mode)&&NeonGamut.confidence(source,w)==0||
                PastelGamut.valid(mode)&&PastelGamut.confidence(source,w)==0)&&
            !SageHairInk.matches(source,w)&&SageHairInk.matchesWarm(source,w);
        float amberHighKey=0;
        if(sageScene==SageScene.AMBER_CHARCOAL){
            // Bright, pale-neutral scenes need less shadow compression
            // and should keep their delicate red accents in ordinary FS.
            int count=0,high=0,step=Math.max(1,Math.round(w*4/1200f));
            for(int y=0,row=0;y<h;y+=step,row++){
                int ys=Math.min(step,h-y),xp=row%step,yp=(2*row)%ys;FrameTools.checkpoint(y);
                for(int x=0,col=0;x<w;x+=step,col++){
                    int sx=x+(w-x>=step?xp:(row+col)%(w-x)),sy=y+yp;
                    if(++xp==step)xp=0;if(++yp==ys)yp=0;
                    int c=source[sy*w+sx];count++;
                    if(Quality.luma(c)>145&&Cartoon.spread(c>>16&255,c>>8&255,c&255)<45)high++;
                }
            }
            amberHighKey=ramp((high/(float)Math.max(1,count)-.20f)/.15f);
        }
        float amberDepth=18-10*amberHighKey;
        int[] mapped=new int[source.length],pixels=new int[source.length];
        boolean useGreenScreen=strength>=70&&!mutedDaylight&&
            (sageScene==SageScene.NONE||sageScene==SageScene.MIXED_LIGHT||sageScene==SageScene.NAVY_DUSK||sageScene==SageScene.PASTEL_LANDSCAPE);
        byte[] allowance=useGreenScreen?new byte[source.length]:null,raw=new byte[source.length/2];
        final int mapScene=sageScene;
        SceneTargets sceneTargets=new SceneTargets(mapScene,w,h,strength,navyReach,sheenReach,source,mapped,panel,
            amberDepth,detailedCharcoal,lowKeyViolet,pastelRose,spectralGold,warmGold);
        RenderWorkers.Range targets=(start,end)->{
            for(int i=start;i<end;i++){
                if((i&4095)==0)FrameTools.checkpoint(0);
                // The regular Anime pass locks nearly-white highlights. Keep
                // that behaviour while bypassing its dark clipping for beams.
                if((diffusedLight||mapScene==SageScene.WARM_LIGHT||mapScene==SageScene.CHARCOAL)&&Quality.luma(source[i])>=247&&
                    Cartoon.spread(source[i]>>16&255,source[i]>>8&255,source[i]&255)<=10)source[i]=-1;
                mapped[i]=panel.linearCameraTarget(source[i]);
                int originalTarget=brightSageMaterial||warmGoldEnsemble||highKeyMixed?mapped[i]:0;
                sceneTargets.apply(i);
                if(brightCoastal&&builtInSkipper)mapped[i]=coastalReflectionTarget(source[i],mapped[i],strength);
                if(shadedRose)mapped[i]=roseFabricTarget(source[i],mapped[i],strength,mutedShadedRose);
                if(darkVioletRelief)mapped[i]=violetShadowRelief(source,i,w,h,mapped[i],strength);
                if(cyanNeutralLight)mapped[i]=cyanMidtoneLight(source[i],mapped[i],strength);
                if(coolVioletGreen)mapped[i]=retainVioletDaylightBlush(source[i],mapped[i],strength);
                if(vividWarm)mapped[i]=vividWarmTarget(source[i],mapped[i],strength);
                if(brightSageMaterial)retainSageTarget(source[i],originalTarget,mapped,i);
                if(forestMist&&builtInSkipper)mapped[i]=forestMistTarget(source[i],mapped[i],strength,forestTeal);
                if(warmGoldEnsemble)retainMixedLightTarget(source[i],originalTarget,mapped,i);
                if(magentaNight)correctMagentaNight(source,mapped,i,strength);
                if(highKeyMixed)mapped[i]=retainHighKeyTarget(source[i],originalTarget,mapped[i]);

                // The shared Skipper grid now includes muted-sage tone recovery.
                // Retain only half of the residual scene-specific lift in the
                // already validated daylight/spotlight/charcoal cases. It is
                // recomputed from the new target, avoiding a double full lift.
                if(mutedDaylight||diffusedLight||mapScene==SageScene.CHARCOAL)
                    mapped[i]=MutedDaylight.correct(source[i],mapped[i],Math.round(strength*.50f));
                // Bounded, source-referred tone correction before the calibrated
                // diffuser. Unlike the cool fractional recipe it keeps the warm
                // ink balance required by olive-sage under amber illumination.
                float warmMask=warmSage?SageHairInk.localMask(source[i]):0;
                if(warmMask>0){
                    int t=mapped[i],R=t>>16&255,G=t>>8&255,B=t&255;
                    mapped[i]=Ultra.rgb(Render.clip(Math.round(R+(WARM_LIGHT-.5f*WARM_GREEN+.5f*WARM_YELLOW)*warmMask)),
                        Render.clip(Math.round(G+(WARM_LIGHT+WARM_GREEN)*warmMask)),Render.clip(Math.round(B+(WARM_LIGHT-WARM_YELLOW)*warmMask)));
                }
                if(useGreenScreen){
                    int greenAllowance=RegionalMixture.greenScreenAllowance(source[i]);
                    if(diffusedLight||mapScene!=SageScene.NONE)greenAllowance=Math.round(greenAllowance*(1-MutedDaylight.sageMask(source[i])));
                    // In mixed warm/cool scenes, teal silk should use diffusion,
                    // not the ordered green screen. Genuine green is unchanged.
                    if(mapScene==SageScene.MIXED_LIGHT){
                        int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255;
                        greenAllowance=Math.round(greenAllowance*(1-ramp((g-r-5)/18f)*ramp((b-r-5)/18f)));
                    }
                    if(builtInSkipper&&strength>=70&&mode!=STRONGER)
                        greenAllowance=Math.round(greenAllowance*(1-sageLocal(source[i])));
                    if(warmMask>0)greenAllowance=Math.round(greenAllowance*(1-warmMask));
                    allowance[i]=(byte)greenAllowance;
                }
            }
        };
        // All normal targets read the original source and write disjoint indices.
        // Preserve historical serial behaviour on the highlight-locking paths.
        if(diffusedLight||mapScene==SageScene.WARM_LIGHT||mapScene==SageScene.CHARCOAL)targets.run(0,source.length);
        else RenderWorkers.ranges(source.length,source.length,targets);
        float scene=strength>=70?GuardedShadowRecovery.confidence(source,w):0;
        // Balanced now includes the Night Portrait correction. Specialised
        // modes inherit the same base only when their own scene gate is off.
        // The separate dark neon renderer remains exactly as validated.
        if(!dualNeon&&scene>0&&(mode==NIGHT_PORTRAIT||
                (mode==BALANCED||NeonGamut.valid(mode)&&NeonGamut.confidence(source,w)==0||
                PastelGamut.valid(mode)&&PastelGamut.confidence(source,w)==0)&&
                GuardedShadowRecovery.portraitScene(source,w)))
            GuardedShadowRecovery.correctSkin(source,mapped,w,scene,strength);
        boolean[] protect=shadowInterior(source,w);
        if(sageScene==SageScene.DEEP_OCEAN||sageScene==SageScene.FIRE_DUSK||sageScene==SageScene.AUTUMN_BLUE||sageScene==SageScene.CRIMSON_SPACE||sageScene==SageScene.BACKLIT_ARMOUR||sageScene==SageScene.WILDFLOWER_FOREST||sageScene==SageScene.COOL_SUNRISE||sageScene==SageScene.SOLAR_EMBERS||sageScene==SageScene.SNOW_WATERCOLOR||sageScene==SageScene.RAIN_HYDRANGEA||sageScene==SageScene.MUTED_ARMOUR||sageScene==SageScene.CEL_GREEN_LANDSCAPE||sageScene==SageScene.DESERT_LIGHT||sageScene==SageScene.SPECTRAL_PRISM||sageScene==SageScene.GOLD_CHARCOAL||sageScene==SageScene.FESTIVAL_VIOLET||sageScene==SageScene.PARCHMENT_ART||sageScene==SageScene.DUAL_LIGHT_ROOM||sageScene==SageScene.WINTER_CRIMSON||sageScene==SageScene.SKY_CREW||sageScene==SageScene.TEAL_STARFIELD||sageScene==SageScene.LAVENDER_BLOOM||sageScene==SageScene.FIRELIGHT_VIGNETTE||sageScene==SageScene.OLIVE_CHARCOAL||sageScene==SageScene.AMBER_CHARCOAL||sageScene==SageScene.NIGHT_LANTERN){
            // Saturated dark water is not a white glint. Keep genuine
            // highlights or their immediate neighbourhood eligible.
            for(int y=1;y<h-1;y++){
                FrameTools.checkpoint(y);
                for(int x=1;x<w-1;x++){
                    int i=y*w+x,c=source[i];
                    if(Quality.luma(c)>=80||SpectraRange.neutral(c)&&sageScene!=SageScene.GOLD_CHARCOAL&&sageScene!=SageScene.FESTIVAL_VIOLET&&sageScene!=SageScene.PARCHMENT_ART&&sageScene!=SageScene.DUAL_LIGHT_ROOM&&sageScene!=SageScene.WINTER_CRIMSON&&sageScene!=SageScene.SKY_CREW&&sageScene!=SageScene.TEAL_STARFIELD&&sageScene!=SageScene.LAVENDER_BLOOM&&sageScene!=SageScene.FIRELIGHT_VIGNETTE&&sageScene!=SageScene.OLIVE_CHARCOAL&&sageScene!=SageScene.AMBER_CHARCOAL&&sageScene!=SageScene.NIGHT_LANTERN)continue;
                    int hi=0;
                    for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++)
                        hi=Math.max(hi,Quality.luma(source[i+dy*w+dx]));
                    if(hi<115)protect[i]=true;
                }
            }
        }
        if(sageScene!=SageScene.GOLD_CHARCOAL&&sageScene!=SageScene.FESTIVAL_VIOLET&&sageScene!=SageScene.PARCHMENT_ART&&sageScene!=SageScene.DUAL_LIGHT_ROOM&&sageScene!=SageScene.WINTER_CRIMSON&&sageScene!=SageScene.SKY_CREW&&sageScene!=SageScene.TEAL_STARFIELD&&sageScene!=SageScene.LAVENDER_BLOOM&&sageScene!=SageScene.FIRELIGHT_VIGNETTE&&sageScene!=SageScene.OLIVE_CHARCOAL&&sageScene!=SageScene.AMBER_CHARCOAL&&sageScene!=SageScene.NIGHT_LANTERN)SkipperShadowLift.apply(source,mapped,w,strength,protect,sageScene==SageScene.ROSE_LIGHT);
        float[] row=new float[3*(w+2)],next=new float[row.length],rgb=new float[3],error=new float[3];
        float power=strength/100f;
        int amplitude=mode==STRONGER?25:14;
        boolean noJitter=sageScene==SageScene.BACKLIT_ARMOUR||sageScene==SageScene.WILDFLOWER_FOREST||sageScene==SageScene.SNOW_WATERCOLOR||sageScene==SageScene.MUTED_ARMOUR||sageScene==SageScene.CEL_GREEN_LANDSCAPE||sageScene==SageScene.GOLD_CHARCOAL||sageScene==SageScene.FESTIVAL_VIOLET||sageScene==SageScene.DUAL_LIGHT_ROOM||sageScene==SageScene.WINTER_CRIMSON||sageScene==SageScene.SKY_CREW||sageScene==SageScene.TEAL_STARFIELD||sageScene==SageScene.LAVENDER_BLOOM||sageScene==SageScene.FIRELIGHT_VIGNETTE||sageScene==SageScene.OLIVE_CHARCOAL||sageScene==SageScene.AMBER_CHARCOAL||sageScene==SageScene.NIGHT_LANTERN;
        boolean noBlend=sageScene==SageScene.BACKLIT_ARMOUR||sageScene==SageScene.WILDFLOWER_FOREST||sageScene==SageScene.COOL_SUNRISE||sageScene==SageScene.SNOW_WATERCOLOR||sageScene==SageScene.MUTED_ARMOUR||sageScene==SageScene.CEL_GREEN_LANDSCAPE||sageScene==SageScene.GOLD_CHARCOAL||sageScene==SageScene.FESTIVAL_VIOLET||sageScene==SageScene.DUAL_LIGHT_ROOM||sageScene==SageScene.WINTER_CRIMSON||sageScene==SageScene.SKY_CREW||sageScene==SageScene.TEAL_STARFIELD||sageScene==SageScene.LAVENDER_BLOOM||sageScene==SageScene.FIRELIGHT_VIGNETTE||sageScene==SageScene.OLIVE_CHARCOAL||sageScene==SageScene.AMBER_CHARCOAL||sageScene==SageScene.NIGHT_LANTERN;
        boolean needsJitter=!noJitter||sageScene==SageScene.CEL_GREEN_LANDSCAPE||sageScene==SageScene.COOL_SUNRISE;
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=3*(x+1),t=mapped[i],s=source[i],key=0;
                // Feather locally so warm skin and other detailed colours
                // retain normal error diffusion.
                float mintMask=0;
                if(sageScene==SageScene.MINT_FILL){
                    int sr=s>>16&255,sg=s>>8&255,sb=s&255,sl=Quality.luma(s);
                    mintMask=ramp((sg-sr-2)/8f)*ramp((sb-sr+4)/12f)*ramp((65-Cartoon.spread(sr,sg,sb))/20f)*ramp((sl-75)/30f)*ramp((240-sl)/20f);
                }
                int l=Quality.luma(t),green=(t>>8&255)-Math.max(t>>16&255,t&255);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-k*8)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                float jitter=0;
                if(needsJitter&&x>4&&y>4&&x<w-5&&y<h-5){
                    int a=source[i-4],b=source[i+4],u=source[i-4*w],d=source[i+4*w];
                    int span=Math.max(RegionalDetail.gap(a,b),RegionalDetail.gap(u,d));
                    int centre=Math.max(Math.max(RegionalDetail.gap(a,s),RegionalDetail.gap(b,s)),
                        Math.max(RegionalDetail.gap(u,s),RegionalDetail.gap(d,s)));
                    jitter=(Regional.GrayNoise.at(x+17,y+31)-.5f)*amplitude
                        *ramp((11-span)/8f)*ramp((14-centre)/9f)*ramp((l-44)/26f)
                        *ramp((236-l)/25f)*ramp((10-green)/7f);
                    if(mintMask>0)jitter*=1-mintMask;
                    if(noJitter)jitter=0;
                    // Only perturb the green/yellow ink choice in locally
                    // flat spring-green regions. Diffuse the original residual.
                    if(sageScene==SageScene.CEL_GREEN_LANDSCAPE){
                        int sr=s>>16&255,sg=s>>8&255,sb=s&255,sl=Quality.luma(s);
                        float fm=ramp((sg-sr-5)/14f)*ramp((sr-sb-15)/20f)*ramp((sg-sb-30)/25f)*ramp((sl-75)/28f);
                        jitter=(Regional.GrayNoise.at(x+17,y+31)-.5f)*10*fm*ramp((14-span)/8f)*ramp((17-centre)/10f);
                    }
                    if(sageScene==SageScene.COOL_SUNRISE){
                        int sr=s>>16&255,sg=s>>8&255,sb=s&255,sl=Quality.luma(s);
                        float sky=ramp((sg-sr-3)/12f)*ramp((sb-sg-4)/12f)*ramp((sl-105)/25f)*ramp((230-sl)/25f);
                        jitter=(Regional.GrayNoise.at(x+17,y+31)-.5f)*20*sky*ramp((16-span)/12f)*ramp((18-centre)/12f);
                    }
                    if(warmSage)jitter*=1-SageHairInk.localMask(s);
                    if(jitter!=0){
                        key=0;
                        for(int k=0;k<3;k++)key=(key<<6)|(Render.clip((int)(rgb[k]+jitter*(sageScene==SageScene.CEL_GREEN_LANDSCAPE?(k==0?1:k==2?-1:0):1)))>>2);
                    }
                }
                // Break up repeating pigment patterns without changing the
                // unperturbed diffusion residual or the source's outline.
                if(shadedRose&&mutedShadedRose&&x>4&&y>4&&x<w-5&&y<h-5){
                    int sr=s>>16&255,sg=s>>8&255,sb=s&255;
                    float sl=Quality.luma(s);
                    float mask=ramp((sr-sg-4)/14f)*ramp((sb-sg+3)/14f)*ramp((sl-55)/22f)*ramp((190-sl)/30f);
                    int gap=Math.max(Math.max(RegionalDetail.gap(s,source[i-1]),RegionalDetail.gap(s,source[i+1])),Math.max(RegionalDetail.gap(s,source[i-w]),RegionalDetail.gap(s,source[i+w])));
                    float j=6*power*(Regional.GrayNoise.at(x+17,y+31)-.5f)*mask*ramp((13-gap)/8f);
                    if(j!=0){key=0;for(int k=0;k<3;k++)key=(key<<6)|(Render.clip((int)(rgb[k]+j))>>2);}
                }
                int ink=panel.choose(key);
                if(SpectraRange.neutral(s)){
                    float light=(54*rgb[0]+183*rgb[1]+19*rgb[2])/256f;
                    if((s&0xffffff)==0)light=0;
                    if((s&0xffffff)==0xffffff)light=255;
                    Arrays.fill(rgb,light);
                    ink=light+jitter>=127.5f?1:0;
                }
                if(ink==1&&protect[i])ink=nonWhiteInk(panel,rgb,jitter);
                pixels[i]=Photo.palette[ink];
                raw[i/2]|=(byte)(Photo.codes[ink]<<((1-i%2)*4));
                float blend=0;
                if(!noBlend&&x>=5&&x+5<w&&y>=5&&y+5<h){
                    int gap=Math.max(Math.max(RegionalDetail.gap(s,source[i-1]),RegionalDetail.gap(s,source[i+1])),
                        Math.max(RegionalDetail.gap(s,source[i-w]),RegionalDetail.gap(s,source[i+w])));
                    blend=.60f*ramp((42-gap)/20f)*ramp((9-green)/6f);
                }
                // Diffuse the unperturbed residual; jitter only chooses the ink.
                for(int k=0;k<3;k++)error[k]=rgb[k]-panel.component(ink,k);
                blend+=(1-blend)*mintMask;
                if(noBlend)blend=0;
                if(highKeyMixed&&x>=5&&x+5<w&&y>=5&&y+5<h){
                    int sr=s>>16&255,sg=s>>8&255,sb=s&255,sl=Quality.luma(s);
                    float mask=ramp((65-Cartoon.spread(sr,sg,sb))/40f)*ramp((sl-120)/40f)*ramp((247-sl)/22f);
                    if(mask>0){
                        int gap=Math.max(Math.max(RegionalDetail.gap(s,source[i-1]),RegionalDetail.gap(s,source[i+1])),Math.max(RegionalDetail.gap(s,source[i-w]),RegionalDetail.gap(s,source[i+w])));
                        blend=.6f*ramp((35-gap)/22f)*mask;
                    }
                }
                if(warmSage)blend*=1-SageHairInk.localMask(s);
                float base=1-blend;
                for(int n=0;n<4;n++){
                    int dx=dir*DX[n],dy=DY[n];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float weight=(base*FS[n]+blend*APPROX[n])*power;
                    float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+3*dx+k]+=weight*error[k];
                }
            }
            float[] swap=row;row=next;next=swap;Arrays.fill(next,0);
        }
        if(strength>=70){
            cutoff=Regional.cutoff(cutoff);
            // Muted daylight scenes looked smoother with ordinary diffusion
            // rather than the ordered green-screen pass. Do not remove it
            // from ordinary scenes or the stronger-fill mode. A broad sage
            // scene, golden city, underwater or violet starlight illustration
            // uses diffusion alone
            // to avoid mottling and olive patches.
            if(useGreenScreen)new RegionalMixture(mapped,mapped,w,cutoff,panel,false,0,true)
                .screen(pixels,raw,strength,cutoff,allowance,protect);
            // Keep cool and neutral garment shadows out of the warm blue-free mix.
            float shadowScene=mutedDaylight||diffusedLight||(sageScene==SageScene.WARM_LIGHT||sageScene==SageScene.CHARCOAL||sageScene==SageScene.MIXED_LIGHT||sageScene==SageScene.ROSE_LIGHT||sageScene==SageScene.PASTEL_LANDSCAPE||sageScene==SageScene.STARLIGHT||sageScene==SageScene.GOLDEN_CITY||sageScene==SageScene.DEEP_OCEAN||sageScene==SageScene.BLUE_DAYLIGHT||sageScene==SageScene.COASTAL_PORTRAIT||sageScene==SageScene.SUNFLOWER_DAYLIGHT||sageScene==SageScene.PASTEL_PORTRAIT||sageScene==SageScene.FIRE_DUSK||sageScene==SageScene.AUTUMN_BLUE||sageScene==SageScene.WARM_FABRIC||sageScene==SageScene.CRIMSON_SPACE||sageScene==SageScene.BLOSSOM_GARDEN||sageScene==SageScene.BACKLIT_ARMOUR||sageScene==SageScene.WILDFLOWER_FOREST||sageScene==SageScene.COOL_SUNRISE||sageScene==SageScene.SOLAR_EMBERS||sageScene==SageScene.SNOW_WATERCOLOR||sageScene==SageScene.RAIN_HYDRANGEA||sageScene==SageScene.MUTED_ARMOUR||sageScene==SageScene.CEL_GREEN_LANDSCAPE||sageScene==SageScene.DESERT_LIGHT||sageScene==SageScene.SPECTRAL_PRISM||sageScene==SageScene.FESTIVAL_VIOLET||sageScene==SageScene.PARCHMENT_ART||sageScene==SageScene.DUAL_LIGHT_ROOM||sageScene==SageScene.WINTER_CRIMSON||sageScene==SageScene.SKY_CREW||sageScene==SageScene.TEAL_STARFIELD||sageScene==SageScene.LAVENDER_BLOOM||sageScene==SageScene.FIRELIGHT_VIGNETTE||sageScene==SageScene.OLIVE_CHARCOAL||sageScene==SageScene.AMBER_CHARCOAL||sageScene==SageScene.NIGHT_LANTERN)?1:scene;
            if(sageScene==SageScene.GOLD_CHARCOAL)CharcoalCoat.apply(source,pixels,raw,w,strength);
            else {
                GuardedShadowRecovery.apply(source,mapped,pixels,raw,w,panel,shadowScene,builtInSkipper&&mode!=STRONGER);
                NeutralShadowRecovery.apply(source,mapped,pixels,raw,w,panel,shadowScene);
            }
        }
        if(dualNeon)DualNeon.apply(source,pixels,raw,w,strength,panel);
        else if(sageScene==SageScene.FIRE_DUSK||sageScene==SageScene.CRIMSON_SPACE||sageScene==SageScene.SOLAR_EMBERS||sageScene==SageScene.RAIN_HYDRANGEA||sageScene==SageScene.SPECTRAL_PRISM){
            if(cyanSkyCity)DualNeon.applyRichCyan(source,pixels,raw,w,strength,panel);
            else if(!darkBlueAccent)DualNeon.applyCyan(source,pixels,raw,w,strength,panel);
        }
        else if(NeonGamut.valid(mode))NeonGamut.apply(source,pixels,raw,w,panel,mode,strength);
        if(sageScene==SageScene.RAIN_HYDRANGEA||sageScene==SageScene.SPECTRAL_PRISM)NeonGamut.mixedViolet(source,pixels,raw,w,panel,strength);
        if(sageScene==SageScene.FESTIVAL_VIOLET)FestivalInk.apply(source,pixels,raw,w,strength);
        if(sageScene==SageScene.PARCHMENT_ART)IvoryPaper.apply(source,pixels,raw,w,strength);
        if(sageScene==SageScene.DUAL_LIGHT_ROOM&&!mutedNeutral&&!luminousGold)NightRoomInk.apply(source,pixels,raw,w,strength);
        if(sageScene==SageScene.WINTER_CRIMSON)FestivalInk.apply(source,pixels,raw,w,Math.round(strength*.7f));
        if(sageScene==SageScene.AMBER_CHARCOAL)AmberWineInk.apply(source,pixels,raw,w,strength,1-amberHighKey);
        if(sageScene==SageScene.TEAL_STARFIELD)NightSkyInk.apply(source,pixels,raw,w,strength);
        if(sageScene==SageScene.SKY_CREW)FestivalInk.apply(source,pixels,raw,w,Math.round(strength*.7f),false);
        if(sageScene==SageScene.WINTER_CRIMSON||sageScene==SageScene.SKY_CREW||sageScene==SageScene.TEAL_STARFIELD||sageScene==SageScene.LAVENDER_BLOOM||sageScene==SageScene.FIRELIGHT_VIGNETTE||sageScene==SageScene.OLIVE_CHARCOAL||sageScene==SageScene.AMBER_CHARCOAL||sageScene==SageScene.NIGHT_LANTERN){
            // Postpasses must not reintroduce paper in a protected shadow.
            for(int i=0;i<source.length;i++){
                if((i&4095)==0)FrameTools.checkpoint(0);
                if(protect[i]&&Vision.ink(raw,i)==1){
                    int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[0]<<shift));pixels[i]=Photo.palette[0];
                }
            }
        }
        if(PastelGamut.valid(mode))PastelGamut.apply(source,pixels,raw,w,panel,mode,strength);
        if(diffusedLight)DiffusedLight.apply(source,pixels,raw,w,strength,false,true);
        if(sageScene==SageScene.WARM_LIGHT)DiffusedLight.apply(source,pixels,raw,w,strength,true);
        if(sageScene==SageScene.CHARCOAL)DiffusedLight.apply(source,pixels,raw,w,strength);
        if(allowSageHair&&builtInSkipper&&!dualNeon&&!diffusedLight&&strength>=70&&
            SageHairInk.acceptsScene(sageScene)&&
            (mode==BALANCED||NeonGamut.valid(mode)&&NeonGamut.confidence(source,w)==0||
                PastelGamut.valid(mode)&&PastelGamut.confidence(source,w)==0)&&SageHairInk.matches(source,w))
            SageHairInk.apply(source,pixels,raw,w,strength);
        if(warmSage){WarmSageDarkInk.apply(source,pixels,raw,w,strength);WarmSageDarkInk.guard(source,pixels,raw,w);}
        if(magentaGlow)DualNeon.applyRichMagenta(source,pixels,raw,w,strength,panel);
        if(violetPaper&&builtInSkipper)VioletPaperInk.apply(source,pixels,raw,w,strength,protect);
        System.arraycopy(pixels,0,source,0,pixels.length);
        return raw;
    }

    /** Keep yellow-green moss and cyan shadows separate, and lower
     * the olive cast in diffuse cool highlights. Feather by source hue and
     * luminance; genuine dark pigment, warm earth and white are protected. */
    static int forestMistTarget(int c,int t,int strength,boolean strongTeal){
        int r=c>>16&255,g=c>>8&255,b=c&255,R=t>>16&255,G=t>>8&255,B=t&255;
        float y=Quality.luma(c),span=Cartoon.spread(r,g,b),power=(strongTeal?.4f:.25f)*strength/100f;
        float teal=(strongTeal?2.6f:1f)*ramp((g-r-4)/18f)*ramp((b-r-4)/18f)*ramp((y-12)/20f)*ramp((155-y)/35f);
        float moss=ramp((g-r-4)/18f)*ramp((g-b-7)/25f)*ramp((y-55)/30f)*ramp((225-y)/25f);
        float fog=ramp((g-r-1)/12f)*ramp((65-span)/30f)*ramp((y-125)/30f)*ramp((244-y)/20f);
        return Ultra.rgb(Render.clip(Math.round(R-power*(12*teal+10*moss+4*fog))),
            Render.clip(Math.round(G+power*(3*teal+5*moss+3*fog))),
            Render.clip(Math.round(B+power*(5*teal+2*moss+4*fog))));
    }

    /** Preserve cyan reflection hue while retaining the shared mixed-light
     * lift for warm skin, violet fabric and white foam. The source mask
     * avoids a global colour cast and fades at both luminance extremes. */
    static int coastalReflectionTarget(int c,int t,int strength){
        int r=c>>16&255,g=c>>8&255,b=c&255,R=t>>16&255,G=t>>8&255,B=t&255;
        float y=Quality.luma(c);
        float m=ramp((g-r-4)/16f)*ramp((b-r-8)/22f)*ramp((55-b+g)/23f)
            *ramp((y-65)/30f)*ramp((245-y)/30f)*strength/100f;
        return Ultra.rgb(Render.clip(Math.round(R-28*m)),
            Render.clip(Math.round(G-12*m)),Render.clip(Math.round(B+4*m)));
    }

    /** Retain violet/rose tonal separation in shaded fabric and pale trim.
     * Muted pigment mixtures need a slightly stronger compensation; avoid
     * saturating the actual red material or lifting true black. */
    static int roseFabricTarget(int c,int t,int strength,boolean muted){
        int r=c>>16&255,g=c>>8&255,b=c&255,R=t>>16&255,G=t>>8&255,B=t&255;
        float y=Quality.luma(c),power=strength/100f*(muted?1f:.7f);
        float mid=ramp((y-55)/24f)*ramp((175-y)/28f);
        float red=muted?-.4f*mid*ramp((r-g-20)/22f)*ramp((r-b-15)/23f)*ramp((25-b+g)/14f):0;
        float violet=mid*ramp((r-g-5)/18f)*ramp((b-g-5)/16f);
        float pale=ramp((y-125)/30f)*ramp((225-y)/30f)*ramp((r-g-4)/14f)*ramp((b-g+8)/15f)*ramp((45-r+g)/18f);
        return Ultra.rgb(Render.clip(Math.round(R+power*(9*red+11*violet))),
            Render.clip(Math.round(G+power*(-5*red-3*violet+7*pale))),
            Render.clip(Math.round(B+power*(-5*red+12*violet+9*pale))));
    }

    /** Feather back the existing calibrated target in cool low-chroma
     * highlights and strongly golden illumination. Keep the mixed-light
     * shadow and material recovery without coarse highlight clustering. */
    private static void retainMixedLightTarget(int c,int original,int[] mapped,int i){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
        float cool=.5f*ramp((55-span)/20f)*ramp((b-r+7)/18f)*ramp((l-75)/30f)*ramp((245-l)/25f);
        float gold=.75f*ramp((r-g-6)/18f)*ramp((g-b-10)/20f)*ramp((l-130)/30f)*ramp((250-l)/20f);
        float m=Math.max(cool,gold);
        if(m<=0)return;
        int v=mapped[i];
        mapped[i]=Ultra.rgb(Render.clip(Math.round((v>>16&255)*(1-m)+(original>>16&255)*m)),
            Render.clip(Math.round((v>>8&255)*(1-m)+(original>>8&255)*m)),
            Render.clip(Math.round((v&255)*(1-m)+(original&255)*m)));
    }

    /** Retain the original calibrated target in locally muted sage,
     * feathering away from cream, skin and strong green. */
    private static void retainSageTarget(int source,int original,int[] mapped,int i){
        float m=.65f*sageLocal(source);
        if(m<=0)return;
        int v=mapped[i];
        mapped[i]=Ultra.rgb(Render.clip(Math.round((v>>16&255)*(1-m)+(original>>16&255)*m)),
            Render.clip(Math.round((v>>8&255)*(1-m)+(original>>8&255)*m)),
            Render.clip(Math.round((v&255)*(1-m)+(original&255)*m)));
    }

    /** A small opponent correction for strongly magenta source hues,
     * feathered out of highlights, neutral blacks and real red cloth. */
    private static void correctMagentaNight(int[] source,int[] mapped,int i,int strength){
        int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],R=t>>16&255,G=t>>8&255,B=t&255;
        float y=Quality.luma(c),m=6*ramp((r-g-6)/20f)*ramp((b-g-5)/18f)*ramp((y-5)/20f)*ramp((245-y)/28f)*(strength/100f);
        mapped[i]=Ultra.rgb(Render.clip(Math.round(R+.55f*m)),Render.clip(Math.round(G-.6f*m)),Render.clip(Math.round(B+m)));
    }
    // A 7x7 window leaves nearby glints and bright contours unprotected.
    // Grayscale interiors keep black/white diffusion: substituting a colour
    // there would tint a neutral ramp. Rolling counts use one row of scratch.
    static boolean[] shadowInterior(int[] source,int w){
        int h=source.length/w;
        boolean[] mask=new boolean[source.length];
        if(w<=2*RADIUS||h<=2*RADIUS)return mask;
        RenderWorkers.desktopRanges(h-2*RADIUS,source.length,(first,last)->
            shadowBand(source,w,mask,first,last));
        return mask;
    }

    // Each band seeds its own rolling window from the overlapping source
    // rows. Only the output rows of the band are written.
    private static void shadowBand(int[] source,int w,boolean[] mask,int first,int last){
        int[] columns=new int[w];
        for(int yy=first;yy<first+2*RADIUS;yy++)for(int x=0;x<w;x++)
            columns[x]+=shadowSample(source[yy*w+x]);
        for(int y=first+RADIUS;y<last+RADIUS;y++){
            FrameTools.checkpoint(y);
            int entering=(y+RADIUS)*w, leaving=(y-RADIUS)*w, start=y*w;
            for(int x=0;x<w;x++)columns[x]+=shadowSample(source[entering+x]);
            int nearby=0;
            for(int x=0;x<w;x++){
                nearby+=columns[x];
                if(x>2*RADIUS)nearby-=columns[x-2*RADIUS-1];
                // At most 49 bright samples, so they cannot carry into the
                // chroma counter stored above the low six bits.
                if(x>=2*RADIUS&&nearby>=CHROMA_FLAG&&(nearby&(CHROMA_FLAG-1))==0){
                    int i=start+x-RADIUS;
                    mask[i]=Quality.luma(source[i])<SHADOW_LIMIT;
                }
            }
            for(int x=0;x<w;x++)columns[x]-=shadowSample(source[leaving+x]);
        }
    }

    private static int shadowSample(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255;
        int spread=Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b));
        return (Quality.luma(c)>=EXCLUDE_NEARBY?1:0)+(spread>2?CHROMA_FLAG:0);
    }

    // If white was the calibrated choice, pick the closest non-white ink
    // and diffuse the residual of that actual choice, rather than removing
    // dots after rendering and losing their tone contribution.
    private static int nonWhiteInk(Panel panel,float[] rgb,float jitter){
        int best=0;float distance=Float.POSITIVE_INFINITY;
        for(int n=0;n<6;n++){
            if(n==1)continue;
            float r=rgb[0]+jitter-panel.component(n,0);
            float g=rgb[1]+jitter-panel.component(n,1);
            float b=rgb[2]+jitter-panel.component(n,2);
            float error=r*r+g*g+b*b;
            if(error<distance){best=n;distance=error;}
        }
        return best;
    }

    // Restore the warm blush component after the prismatic daylight lift;
    // pale neutrals, cool colors, intense red and very low/high luminance
    // stay on the original target. No spatial or semantic identity is used.
    static int retainVioletDaylightBlush(int c,int t,int strength){
        int r=c>>16&255,g=c>>8&255,b=c&255,R=t>>16&255,G=t>>8&255,B=t&255;
        if(r-g<=12||r-b<=8||strength==0)return t;
        float y=Quality.luma(c),span=Cartoon.spread(r,g,b);
        if(y<=120||y>=250||span>=100)return t;
        float mask=ramp((r-g-12)/20f)*ramp((r-b-8)/18f)*ramp((y-120)/25f)*
            ramp((250-y)/20f)*ramp((100-span)/25f)*strength/100f;
        float d=16*mask;
        return Ultra.rgb(Render.clip(Math.round(R+.45f*d)),Render.clip(Math.round(G-d)),Render.clip(Math.round(B-.25f*d)));
    }

    // Preserve the local shadow slope around the calibrated black floor.
    // This affects only dim muted material and avoids lifting the darkest
    // points into a uniform gray. The four-neighbour relief retains seams.
    static int violetShadowRelief(int[] source,int i,int w,int h,int t,int strength){
        int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,R=t>>16&255,G=t>>8&255,B=t&255;
        float y=Quality.luma(c),span=Cartoon.spread(r,g,b);
        float m=ramp((y-5)/12f)*ramp((110-y)/30f)*ramp((75-span)/35f)*strength/100f;
        if(m<=0)return t;
        int x=i%w,yy=i/w,step=Math.max(1,w/400);
        float detail=0;if(x>=step&&x+step<w&&yy>=step&&yy+step<h){
            float average=(Quality.luma(source[i-step])+Quality.luma(source[i+step])+Quality.luma(source[i-w*step])+Quality.luma(source[i+w*step]))*.25f;
            detail=Math.max(-15,Math.min(15,y-average));
        }
        float d=(.4f*(y-55)+.7f*detail)*m;
        return Ultra.rgb(Render.clip(Math.round(R+d)),Render.clip(Math.round(G+d)),Render.clip(Math.round(B+d)));
    }
    // Cyan-lit midtones and restrained neutral light should not be
    // automatically warmed back to daylight. Feather out the deep
    // shadows, strong saturation and bright glints.
    static int cyanMidtoneLight(int c,int t,int strength){
        int r=c>>16&255,g=c>>8&255,b=c&255,R=t>>16&255,G=t>>8&255,B=t&255;
        float y=Quality.luma(c),span=Cartoon.spread(r,g,b),p=strength/100f;
        float cy=12*ramp((g-r-2)/12f)*ramp((b-r-1)/12f)*ramp((y-62)/35f)*ramp((206-y)/38f)*ramp((60-span)/30f)*p;
        float nl=6*ramp((12-span)/9f)*ramp((y-100)/30f)*ramp((200-y)/30f)*p;
        return Ultra.rgb(Render.clip(Math.round(R-.30f*cy+nl)),Render.clip(Math.round(G+.65f*cy+nl)),Render.clip(Math.round(B+.9f*cy+nl)));
    }
    private SkipperHybrid(){}
    /** Per-frame immutable mapping context; no allocations inside the pixel loop.
     * Separate small scene methods allow the runtime to compile the actual
     * active colour correction rather than interpreting a giant dispatcher.
     */
    private static final class SceneTargets {
        final int scene,w,h,strength,navyReach,sheenReach;
        final int[] source,mapped;
        final Panel panel;
        final float amberDepth;
        final boolean detailedCharcoal,lowKeyViolet,pastelRose,spectralGold,warmGold;
        SceneTargets(int scene,int w,int h,int strength,int navyReach,int sheenReach,int[] source,int[] mapped,Panel panel,
            float amberDepth,boolean detailedCharcoal,boolean lowKeyViolet,boolean pastelRose,boolean spectralGold,boolean warmGold){
            this.scene=scene;this.w=w;this.h=h;this.strength=strength;this.navyReach=navyReach;this.sheenReach=sheenReach;
            this.source=source;this.mapped=mapped;this.panel=panel;this.amberDepth=amberDepth;
            this.detailedCharcoal=detailedCharcoal;this.lowKeyViolet=lowKeyViolet;this.pastelRose=pastelRose;this.spectralGold=spectralGold;this.warmGold=warmGold;
        }
        void apply(int i){
            switch(scene){
                case SageScene.DEEP_OCEAN -> { targetDeepOceanCyan(i); targetDeepOceanDepth(i); }
                case SageScene.CRIMSON_SPACE -> targetCrimsonSpace(i);
                case SageScene.BLOSSOM_GARDEN -> targetBlossomGarden(i);
                case SageScene.SUNLIT_LIBRARY -> targetSunlitLibrary(i);
                case SageScene.BACKLIT_ARMOUR -> targetBacklitArmour(i);
                case SageScene.WILDFLOWER_FOREST -> targetWildflowerForest(i);
                case SageScene.COOL_SUNRISE -> targetCoolSunrise(i);
                case SageScene.SNOW_WATERCOLOR -> targetSnowWatercolor(i);
                case SageScene.RAIN_HYDRANGEA -> targetRainHydrangea(i);
                case SageScene.MUTED_ARMOUR -> targetMutedArmour(i);
                case SageScene.CEL_GREEN_LANDSCAPE -> targetCelGreenLandscape(i);
                case SageScene.DESERT_LIGHT -> targetDesertLight(i);
                case SageScene.SPECTRAL_PRISM -> targetSpectralPrism(i);
                case SageScene.NIGHT_LANTERN -> targetNightLantern(i);
                case SageScene.AMBER_CHARCOAL -> targetAmberCharcoal(i);
                case SageScene.OLIVE_CHARCOAL -> targetOliveCharcoal(i);
                case SageScene.FIRELIGHT_VIGNETTE -> targetFirelightVignette(i);
                case SageScene.LAVENDER_BLOOM -> targetLavenderBloom(i);
                case SageScene.SKY_CREW -> targetSkyCrew(i);
                case SageScene.WINTER_CRIMSON -> targetWinterCrimson(i);
                case SageScene.DUAL_LIGHT_ROOM -> targetDualLightRoom(i);
                case SageScene.PARCHMENT_ART -> targetParchmentArt(i);
                case SageScene.FESTIVAL_VIOLET -> targetFestivalViolet(i);
                case SageScene.GOLD_CHARCOAL -> targetGoldCharcoal(i);
                case SageScene.COASTAL_PORTRAIT -> targetCoastalPortrait(i);
                case SageScene.FIRE_DUSK -> targetFireDusk(i);
                case SageScene.SOLAR_EMBERS -> { targetFireDusk(i); targetSolarEmbers(i); }
                case SageScene.NAVY_DUSK -> targetNavyDusk(i);
                default -> {}
            }
        }
        // Extend the modest shared cyan correction only in the
        // diagnosed underwater scene. A globally stronger lift
        // was rejected by the flat-sky streak regression.
        private void targetDeepOceanCyan(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255;
            float y=(54*r+183*g+19*b)/256f;
            int span=Cartoon.spread(r,g,b);
            float m=ramp((g-r-4)/12f)*ramp((b-r-8)/15f)*ramp((35-(b-g))/16f)
                *ramp((y-132)/25f)*ramp((255-y)/19f)*ramp((105-span)/30f)*strength/100f;
            int t=mapped[i],R=t>>16&255,G=t>>8&255,B=t&255;
            int extra=Math.round(5*m);
            if(extra>0)mapped[i]=Ultra.rgb(R,Render.clip(G+extra),Render.clip(B+extra));
        }

        private void targetDeepOceanDepth(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255;
            int t=mapped[i],R=t>>16&255,G=t>>8&255,B=t&255;
            float l=Quality.luma(c),Y=(54*R+183*G+19*B)/256f;
            float mask=ramp((b-r-20)/24f)*ramp((b-g-8)/17f)*ramp((g-r+3)/12f)*ramp((l-5)/16f)*ramp((90-l)/25f);
            float anchorL=(54*panel.component(4,0)+183*panel.component(4,1)+19*panel.component(4,2))/256f;
            float f=Math.max(0,Math.min(1,Y/Math.max(1,anchorL)));
            float m=.65f*mask*strength/100;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R+(panel.component(4,0)*f-R)*m)),
                Render.clip(Math.round(G+(panel.component(4,1)*f-G)*m)),
                Render.clip(Math.round(B+(panel.component(4,2)*f-B)*m)));
        }

        // Crimson overlays need local tonal separation, while cool
        // nearly neutral starlight must not become mottled olive.
        // Keep both masks source-referred, feathered and strength-aware.
        private void targetCrimsonSpace(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float l=Quality.luma(c),power=strength/100f;
            float neu=ramp((27-Cartoon.spread(r,g,b))/14f)*ramp((48-l)/18f)
                *ramp((l-5)/12f)*ramp((b-g+1)/8f)*ramp((b-r+1)/8f)*7*power;
            float redDelta=16*power*ramp((r-g-38)/40f)*ramp((r-b-30)/30f)*ramp((l-22)/18f)
                *ramp((178-l)/28f)*Math.max(-1,Math.min(1,(l-75)/28f));
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-neu+redDelta)),
                Render.clip(Math.round(G-3*neu+redDelta)),Render.clip(Math.round(B+3*neu+redDelta)));
        }

        // Lift high-key warm reflections, but do not wash out mint water.
        private void targetBlossomGarden(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255,span=Cartoon.spread(r,g,b);
            float y=Quality.luma(c),power=strength/100f;
            float p=ramp((r-g-10)/22f)*ramp((b-g-1)/11f)*ramp((y-112)/35f)*ramp((247-y)/22f)*ramp((130-span)/30f)*2*power;
            float m=ramp((g-r-8)/14f)*ramp((b-r-7)/15f)*ramp((30-(g-b))/14f)*ramp((y-120)/25f)*ramp((242-y)/25f)*ramp((125-span)/30f)*power;
            float v=ramp((b-r-10)/17f)*ramp((b-g-10)/18f)*ramp((y-75)/25f)*ramp((200-y)/30f)*ramp((115-span)/35f)*2*power;
            float coolGuard=1-.85f*ramp((g-r-5)/14f)*ramp((b-r-5)/13f);
            float bright=ramp((y-158)/25f)*ramp((250-y)/18f)*ramp((span-5)/10f)*ramp((135-span)/30f)*20*power*coolGuard;
            float red=ramp((r-g-35)/25f)*ramp((r-b-30)/25f)*ramp((y-45)/20f)*ramp((175-y)/20f)*Math.max(-1,Math.min(1,(y-110)/30f))*8*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R+3*v-2*m+bright+red)),Render.clip(Math.round(G+4*p+5*m+bright+red)),Render.clip(Math.round(B+8*p+8*m+5*v+bright+red)));
        }

        // Warm sunlit interiors need deep brown shadows, not a
        // uniformly orange foreground. Keep saturated blue cloth
        // and gold highlights separate with source-based masks.
        private void targetSunlitLibrary(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255,span=Cartoon.spread(r,g,b);
            float y=Quality.luma(c),power=strength/100f;
            float o=ramp((r-g-28)/22f)*ramp((g-b-15)/16f)*ramp((y-70)/25f)*ramp((225-y)/28f)*ramp((230-span)/35f)*2*power;
            float v=ramp((r-g-10)/20f)*ramp((g-b+4)/12f)*ramp((y-5)/15f)*ramp((105-y)/25f)*ramp((170-span)/35f)*14*power;
            float m=ramp((b-r-25)/22f)*ramp((b-g-8)/15f)*ramp((g-r+5)/12f)*ramp((y-15)/20f)*ramp((165-y)/30f)*2*power;
            float gold=ramp((r-g-10)/15f)*ramp((78-(r-g))/20f)*ramp((g-b-15)/17f)*ramp((y-100)/25f)*ramp((235-y)/25f)*ramp((130-span)/30f)*3*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R+o-v-2*m+gold)),Render.clip(Math.round(G+5*o-v-3*m+2*gold)),Render.clip(Math.round(B+2*o-v+6*m+gold)));
        }

        // Backlit figures and steel-blue cloud shadows need tonal separation.
        private void targetBacklitArmour(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255,span=Cartoon.spread(r,g,b);
            float y=Quality.luma(c),power=strength/100f;
            float cool=ramp((b-r+2)/13f)*ramp((b-g+2)/12f)*ramp((y-7)/20f)*ramp((165-y)/40f)*ramp((150-span)/30f)*power;
            float rose=ramp((r-g-5)/18f)*ramp((b-g)/10f)*ramp((y-45)/30f)*ramp((185-y)/30f)*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-6*cool+rose)),Render.clip(Math.round(G-9*cool-2*rose)),Render.clip(Math.round(B-6*cool+4*rose)));
        }

        // Preserve the contrast of shaded foliage against flowers and
        // sunlit leaves. Keep source hue and luminance masks feathered.
        private void targetWildflowerForest(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255,span=Cartoon.spread(r,g,b);
            float y=Quality.luma(c),power=strength/100f;
            float shade=ramp((g-r+2)/12f)*ramp((y-5)/15f)*ramp((95-y)/25f)*power;
            float leaf=ramp((g-r-1)/10f)*ramp((r-b-5)/15f)*ramp((g-b-10)/15f)*ramp((y-30)/30f)*ramp((180-y)/30f)*power;
            float contrast=Math.max(-1,Math.min(1,(y-102)/32f))*leaf;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-10*shade+7*contrast+3*leaf)),Render.clip(Math.round(G-14*shade+7*contrast)),Render.clip(Math.round(B-10*shade+7*contrast-2*leaf)));
        }

        // Bright cool sunrise, dark navy cloth, and violet architecture.
        private void targetCoolSunrise(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255,span=Cartoon.spread(r,g,b);
            float y=Quality.luma(c),power=strength/100f;
            float sky=ramp((g-r-3)/15f)*ramp((b-g-4)/12f)*ramp((y-105)/30f)*ramp((230-y)/25f)*ramp((140-span)/30f)*power;
            float violet=ramp((r-g-1)/12f)*ramp((b-g-2)/14f)*ramp((y-45)/28f)*ramp((190-y)/25f)*power;
            float navy=ramp((b-r-6)/16f)*ramp((b-g-6)/14f)*ramp((y-12)/20f)*ramp((105-y)/30f)*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-4*sky+5*violet-5*navy)),Render.clip(Math.round(G-5*sky-4*violet-7*navy)),Render.clip(Math.round(B-2*sky+4*violet-3*navy)));
        }

        // High-key watercolor snow should retain its delicate blue
        // washes and paper texture rather than a flat cyan field.
        private void targetSnowWatercolor(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],span=Cartoon.spread(r,g,b);
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float blue=ramp((b-r-6)/16f)*ramp((b-g-3)/12f)*ramp((y-85)/25f)*ramp((225-y)/25f)*ramp((85-span)/24f)*power;
            float sun=ramp((r-b-6)/12f)*ramp((g-b-6)/12f)*ramp((y-150)/25f)*ramp((245-y)/20f)*ramp((70-span)/20f)*power;
            float contrast=Math.max(-1,Math.min(1,(y-150)/28f))*blue;
            int x=i%w,yy=i/w,reach=navyReach;
            float relief=0;
            if(x>=reach&&x<w-reach&&yy>=reach&&yy<h-reach){
                float local=(Quality.luma(source[i-reach])+Quality.luma(source[i+reach])+Quality.luma(source[i-reach*w])+Quality.luma(source[i+reach*w]))*.25f;
                relief=Math.max(-12,Math.min(12,y-local))*blue*1.1f;
            }
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-4*blue+9*contrast+3*sun+relief)),Render.clip(Math.round(G-16*blue+9*contrast-3*sun+relief)),Render.clip(Math.round(B-3*blue+9*contrast-5*sun+relief)));
        }

        // Rain-washed cyan foliage and violet petals need separate
        // gamut compression rather than one blue/rose mixture.
        private void targetRainHydrangea(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],span=Cartoon.spread(r,g,b);
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float violet=ramp((b-r-8)/22f)*ramp((b-g-18)/25f)*ramp((r-g-2)/12f)*ramp((y-45)/20f)*ramp((220-y)/30f)*power;
            float cyan=ramp((g-r-15)/22f)*ramp((b-r-18)/23f)*ramp((y-45)/25f)*ramp((220-y)/30f)*power;
            float navy=ramp((b-r-6)/18f)*ramp((b-g-4)/16f)*ramp((y-8)/18f)*ramp((105-y)/25f)*power;
            float pink=ramp((r-g-5)/16f)*ramp((b-g-3)/14f)*ramp((y-135)/25f)*ramp((245-y)/20f)*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-12*violet-5*cyan-6*navy+2*pink)),Render.clip(Math.round(G+2*violet+7*cyan-8*navy+3*pink)),Render.clip(Math.round(B+14*violet-2*cyan-5*navy+9*pink)));
        }

        // Muted violet and steel-blue artwork: reduce the washed-out
        // midtone target, preserve violet/blue separation and restrain
        // excess red on warm skin. No vendor table entries are used.
        private void targetMutedArmour(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],span=Cartoon.spread(r,g,b);
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float mid=ramp((y-12)/24f)*ramp((221-y)/35f)*power;
            float cool=ramp((b-r+3)/16f)*ramp((b-g+3)/14f)*ramp((y-12)/22f)*ramp((190-y)/35f)*power;
            float violet=ramp((r-g+1)/12f)*ramp((b-g-1)/13f)*ramp((y-15)/23f)*ramp((193-y)/35f)*power;
            float skin=ramp((r-g-5)/18f)*ramp((g-b+8)/12f)*ramp((y-55)/25f)*ramp((205-y)/35f)*power;
            float dark=8*mid;
            float vg=5*violet;
            float cg=4*cool;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-dark+vg-4*skin)),Render.clip(Math.round(G-dark-vg-cg)),Render.clip(Math.round(B-dark+vg+cg)));
        }

        // Preserve spring-green fields with a locally warmer calibrated
        // yellow/green mix. Do not alter blue sky, neutral cloud or genuine
        // deep green leaves. The bounded correction fades at hue edges.
        private void targetCelGreenLandscape(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float field=ramp((g-r-7)/15f)*ramp((r-b-17)/24f)*ramp((g-b-35)/25f)*ramp((y-75)/30f)*power;
            float f=36*field;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R+f)),Render.clip(Math.round(G+f)),Render.clip(Math.round(B-f)));
        }

        // Bright sandstone and peach clouds: retain warm highlights,
        // separate mauve middle tones, and recover source-referred cool
        // shadow colour without shifting the bright blue sky.
        private void targetDesertLight(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float gold=ramp((r-g-4)/18f)*ramp((g-b-6)/18f)*ramp((y-133)/26f)*ramp((255-y)/15f)*power;
            float mauve=ramp((r-g-4)/14f)*ramp((b-g-2)/14f)*ramp((y-60)/25f)*ramp((200-y)/30f)*power;
            float dark=ramp((y-3)/16f)*ramp((100-y)/28f)*ramp((b-r-4)/16f)*ramp((b-g+1)/12f)*ramp((r-g+8)/12f)*power;
            float teal=ramp((g-r-5)/14f)*ramp((b-r-7)/18f)*ramp((y-12)/20f)*ramp((95-y)/22f)*power;
            float f=3*gold,v=12*mauve,d=8*dark,z=10*teal;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R+f-.2f*v-.4f*d+.2f*z)),Render.clip(Math.round(G+f-.4f*v-1.5f*d-z)),Render.clip(Math.round(B+2*f+2*v-.4f*d+1.5f*z)));
        }

        // Bright spectral trails need more local contrast than ordinary
        // blue shadows. Feather depth away from warm skin; separate
        // violet, cyan, gold and skin while allowing luminous glints.
        private void targetSpectralPrism(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255,span=Cartoon.spread(r,g,b);
            float y=Quality.luma(c),power=strength/100f;
            float dark=ramp((y-6)/15f)*ramp((150-y)/36f)*power*(1-.82f*ramp((r-g-5)/18f)*ramp((r-b-6)/22f));
            float violet=ramp((r-g-2)/16f)*ramp((b-g-5)/20f)*ramp((y-18)/25f)*ramp((195-y)/35f)*power;
            float cyan=ramp((g-r-9)/18f)*ramp((b-r-10)/20f)*ramp((y-25)/25f)*ramp((210-y)/35f)*power;
            float gold=ramp((r-g-7)/20f)*ramp((g-b-10)/18f)*ramp((y-95)/28f)*ramp((248-y)/23f)*power;
            float skin=ramp((r-g-5)/15f)*ramp((r-b-6)/18f)*ramp((g-b+4)/14f)*ramp((45-g+b)/17f)*ramp((y-90)/26f)*ramp((230-y)/25f)*power;
            float light=ramp((y-160)/35f)*ramp((250-y)/20f)*power;
            float d=14*dark,v=8*violet,k=-5*cyan,f=4*gold,hp=30*light,z=8*skin;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-d-v-k+f+hp+.2f*z)),Render.clip(Math.round(G-d-v+k+f+hp+z)),Render.clip(Math.round(B-d+2*v-.4f*k+2*f+hp+z)));
        }

        // Compress only cool low-luminance targets toward calibrated black.
        // Preserve luminous blue midtones, warm red separation and golden light.
        private void targetNightLantern(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float shadow=0.5f*ramp((75-y)/65f)*ramp((b-r+10)/20f)*ramp((b-g+10)/20f)*power;
            float gold=7*ramp((r-g-4)/20f)*ramp((g-b-12)/25f)*ramp((y-125)/30f)*ramp((250-y)/25f)*power;
            float darkWarm=6*ramp((r-g-15)/25f)*ramp((r-b-15)/25f)*ramp((105-y)/45f)*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R+(panel.component(0,0)-R)*shadow+gold-darkWarm)),Render.clip(Math.round(G+(panel.component(0,1)-G)*shadow+gold-darkWarm)),Render.clip(Math.round(B+(panel.component(0,2)-B)*shadow+.5f*gold-darkWarm)));
        }

        // Local neutral shadow depth, warm midtones, red wine fabrics
        // and pale highlights are treated separately.
        private void targetAmberCharcoal(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f,span=Cartoon.spread(r,g,b);
            float deep=ramp((y-5)/16f)*ramp((110-y)/35f)*ramp((48-span)/20f)*power*amberDepth;
            if(detailedCharcoal){
                // Recover low-chroma folds and small specular seams while
                // retaining the calibrated deep-black floor. Scale the
                // neighbourhood with panel width for stable previews.
                int x=i%w,yy=i/w,rad=sheenReach;float gap=0;
                if(x>=rad&&x<w-rad&&yy>=rad&&yy<h-rad){
                    gap=Math.max(Math.max(Math.abs(y-Quality.luma(source[i-rad])),Math.abs(y-Quality.luma(source[i+rad]))),
                        Math.max(Math.abs(y-Quality.luma(source[i-rad*w])),Math.abs(y-Quality.luma(source[i+rad*w]))));
                }
                float relief=(4+12*ramp((gap-3)/14f))*ramp((y-18)/20f)*ramp((95-y)/35f)*ramp((45-span)/20f)*power;
                deep=Math.max(0,deep-relief);
            }
            float brown=ramp((r-g-7)/18f)*ramp((g-b-3)/12f)*ramp((y-40)/22f)*ramp((124-y)/28f)*power*5;
            float wine=ramp((r-g-15)/20f)*ramp((b-g-1)/9f)*ramp((y-16)/16f)*ramp((140-y)/28f)*power*10;
            float gold=ramp((r-g-5)/15f)*ramp((g-b-12)/18f)*ramp((y-143)/30f)*ramp((250-y)/20f)*power*9;
            float silver=ramp((r-g-1)/8f)*ramp((b-g-1)/8f)*ramp((40-Math.abs(r-b))/16f)*ramp((y-100)/30f)*ramp((245-y)/25f)*power*7;
            float skin=ramp((r-g-7)/12f)*ramp((g-b-3)/10f)*ramp((y-100)/35f)*ramp((242-y)/25f)*ramp((80-span)/25f)*power*6;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-deep-brown-.35f*wine+gold+silver+skin)),Render.clip(Math.round(G-deep-brown-wine+gold+silver+skin)),Render.clip(Math.round(B-deep-brown-.7f*wine+.65f*gold+silver+skin)));
        }

        // Muted olive and lilac mids retain their separation; deepen
        // genuinely neutral charcoal without forcing a warm shadow mix.
        private void targetOliveCharcoal(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f,span=Cartoon.spread(r,g,b);
            float deep=ramp((y-5)/16f)*ramp((105-y)/30f)*ramp((48-span)/20f)*power*18;
            float olive=ramp((18-Math.abs(r-g))/10f)*ramp((g-b-3)/10f)*ramp((r-b-2)/10f)*ramp((y-60)/25f)*ramp((240-y)/25f)*ramp((65-span)/20f)*power*14;
            float lilac=ramp((r-g-1)/8f)*ramp((b-g-1)/8f)*ramp((40-Math.abs(r-b))/15f)*ramp((y-90)/25f)*ramp((244-y)/25f)*power*10;
            float skin=ramp((r-g-7)/12f)*ramp((g-b-3)/10f)*ramp((y-100)/35f)*ramp((242-y)/25f)*ramp((80-span)/25f)*power*9;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-deep+olive+skin+lilac)),Render.clip(Math.round(G-deep+olive+skin+lilac)),Render.clip(Math.round(B-deep+olive*.65f+skin+lilac)));
        }

        // The local source hue guards separate fire and teal without
        // forcing the whole illustration into a warm ink mixture.
        private void targetFirelightVignette(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float d=ramp((y-5)/12f)*ramp((120-y)/34f)*power*12;
            float teal=ramp((g-r-5)/15f)*ramp((b-r-5)/15f)*ramp((y-50)/30f)*ramp((230-y)/25f)*power*8;
            float hi=ramp((y-150)/35f)*ramp((250-y)/20f)*power*8;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-d-teal+hi)),Render.clip(Math.round(G-d+.5f*teal+hi)),Render.clip(Math.round(B-d+teal+hi)));
        }

        // In the cool-violet family the independent LUT overstates
        // warm red in lavender. Relax that bias toward the blue pigment
        // on a feathered source-hue mask, retaining ordinary Anime
        // preparation and the calibrated diffusion residual.
        private void targetLavenderBloom(int i){
            mapped[i]=lavenderTarget(source[i],mapped[i],strength);
        }

        private void targetSkyCrew(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],span=Cartoon.spread(r,g,b);
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float dark=16*ramp((y-5)/15f)*ramp((140-y)/36f)*power*(1-.8f*ramp((r-g-6)/20f)*ramp((r-b-6)/20f));
            float blue=24*ramp((b-r-12)/22f)*ramp((b-g-6)/15f)*ramp((g-r+2)/12f)*ramp((y-55)/30f)*ramp((224-y)/28f)*power;
            float chroma=16*ramp((b-r-12)/22f)*ramp((b-g-6)/15f)*ramp((g-r+2)/12f)*ramp((y-55)/30f)*ramp((224-y)/28f)*power;
            float violet=12*ramp((r-g-3)/17f)*ramp((b-g-4)/18f)*ramp((y-55)/25f)*ramp((242-y)/25f)*power;
            float high=24*ramp((y-160)/35f)*ramp((250-y)/20f)*power;
            float skin=8*ramp((r-g-4)/18f)*ramp((r-b-5)/20f)*ramp((g-b+5)/16f)*ramp((42-g+b)/18f)*ramp((y-95)/27f)*ramp((240-y)/25f)*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-dark+.7f*blue-.3f*violet+high+.2f*skin-.35f*chroma)),Render.clip(Math.round(G-dark+.8f*blue-.5f*violet+high+skin-.4f*chroma)),Render.clip(Math.round(B-dark+1.3f*blue+1.8f*violet+high+skin+1.1f*chroma)));
        }

        // Warm winter illumination with crimson fabric, blush, lavender
        // hair and charcoal/leather: lower shadow lightness without
        // tinting the neutral folds. Preserve the existing red recipe.
        private void targetWinterCrimson(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],span=Cartoon.spread(r,g,b);
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float dark=16*ramp((y-5)/13f)*ramp((135-y)/35f)*power*(1-.6f*ramp((r-g-20)/25f)*ramp((r-b-15)/25f));
            float violet=12*ramp((r-g-4)/17f)*ramp((b-g-4)/18f)*ramp((y-60)/25f)*ramp((240-y)/25f)*power;
            float high=14*ramp((y-155)/30f)*ramp((250-y)/18f)*power;
            float blush=8*ramp((r-g-16)/18f)*ramp((r-b-4)/15f)*ramp((92-r+b)/22f)*ramp((y-138)/25f)*ramp((245-y)/25f)*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-dark-.3f*violet+high+blush)),Render.clip(Math.round(G-dark-.5f*violet+high-.9f*blush)),Render.clip(Math.round(B-dark+1.8f*violet+high+.2f*blush)));
        }

        // Mixed daylight and blue-lit shadows need independent local
        // targets. Retain a luminous fabric/wood range and foliage, then
        // use the source-referred navy and cyan fractional ink pass.
        private void targetDualLightRoom(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255,span=Cartoon.spread(r,g,b);
            float y=Quality.luma(c),power=strength/100f;
            float d=18*ramp((y-4)/16f)*ramp((125-y)/35f)*power;
            float n=10*ramp((b-r-5)/18f)*ramp((b-g-4)/15f)*ramp((y-6)/16f)*ramp((165-y)/35f)*power;
            float field=18*ramp((g-r-5)/16f)*ramp((g-b-10)/22f)*ramp((y-65)/32f)*ramp((225-y)/25f)*power;
            float high=30*ramp((y-120)/32f)*ramp((249-y)/20f)*ramp((75-span)/25f)*power;
            // Violet haze needs a little less neutral highlight lift:
            // keep rose/blue pigments instead of forcing paper white.
            if(lowKeyViolet)high*=1-.75f*ramp((r-g-2)/13f)*ramp((b-g-5)/16f)*ramp((y-120)/30f);
            // Preserve pastel rose and lilac highlights by feathering
            // their neutral lift, leaving skin and white paper intact.
            if(pastelRose)high*=1-.6f*ramp((r-g-3)/15f)*ramp((b-g-3)/15f)*ramp((y-120)/30f);
            // Source-referred, feathered warm/cool target adjustments.
            // Leave existing mixed-light and mist recipes bit-identical.
            float gold= spectralGold?12*ramp((r-g-5)/18f)*ramp((g-b-12)/18f)*ramp((y-125)/27f)*ramp((247-y)/22f)*power:0;
            float azure= spectralGold?12*ramp((b-r-10)/20f)*ramp((b-g-5)/16f)*ramp((y-85)/30f)*ramp((245-y)/30f)*power:0;
            // Warm illumination and gold fabric often need slightly
            // more yellow than the general spectral recipe. Feather
            // by source hue and lightness to keep red cloth and neutral
            // paper unchanged, rather than warming the entire scene.
            float golden=warmGold?6*ramp((r-g-5)/16f)*ramp((g-b-12)/20f)*ramp((y-85)/32f)*ramp((249-y)/24f)*power:0;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-d-.7f*n+field+high+.45f*gold-.45f*azure+.2f*golden)),Render.clip(Math.round(G-d-.45f*n+field+high+gold+.2f*azure+golden)),Render.clip(Math.round(B-d+1.5f*n-field+high+.4f*gold+azure-.65f*golden)));
        }

        // Warm paper artwork: recover shadow depth and separate cool
        // pigments while leaving the warm midtone recipe intact.
        private void targetParchmentArt(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float d=16*ramp((y-5)/12f)*ramp((145-y)/36f)*power;
            float teal=6*ramp((g-r-4)/14f)*ramp((b-r-4)/16f)*ramp((y-24)/25f)*ramp((170-y)/35f)*power;
            float high=12*ramp((y-170)/35f)*ramp((250-y)/20f)*power;
            float n=16*ramp((b-r-5)/16f)*ramp((b-g-5)/16f)*ramp((y-5)/14f)*ramp((100-y)/30f)*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-d-.5f*teal+high-.25f*n)),Render.clip(Math.round(G-d-teal+high-.5f*n)),Render.clip(Math.round(B-d+teal+high+n)));
        }

        // Preserve luminous glints and skin detail, deepen cool shadows,
        // then use local opponent mixtures for violet and cyan.
        private void targetFestivalViolet(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i];
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float navy=ramp((b-r-7)/18f)*ramp((b-g-5)/15f)*ramp((y-5)/20f)*ramp((120-y)/32f)*power;
            float dark=ramp((y-5)/15f)*ramp((125-y)/32f)*power;
            float cyan=ramp((g-r-12)/22f)*ramp((b-r-16)/22f)*ramp((y-65)/32f)*ramp((248-y)/25f)*power;
            float light=ramp((y-155)/30f)*ramp((250-y)/20f)*power;
            float skin=ramp((r-g-4)/18f)*ramp((r-b-5)/17f)*ramp((g-b+7)/14f)*ramp((y-95)/30f)*ramp((245-y)/24f)*power;
            float d=18*dark,cg=8*cyan,hp=30*light,z=12*skin;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-d-.5f*cg+hp+.3f*z)),Render.clip(Math.round(G-d+cg+hp+z)),Render.clip(Math.round(B-d+cg+hp+z+2*navy)));
        }

        // Bright golden clothing and subtle blush should stay separate
        // from near-neutral dark cloth. Correct source-local targets,
        // with the charcoal fractional mixture handling dark interiors.
        private void targetGoldCharcoal(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],span=Cartoon.spread(r,g,b);
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float dark=ramp((y-5)/15f)*ramp((132-y)/30f)*ramp((40-span)/20f)*power;
            float gold=ramp((r-b-12)/23f)*ramp((g-b-9)/20f)*ramp((y-120)/30f)*ramp((250-y)/20f)*power;
            float skin=ramp((r-g-4)/15f)*ramp((r-b-8)/20f)*ramp((g-b+8)/16f)*ramp((35-g+b)/15f)*ramp((y-100)/30f)*ramp((245-y)/25f)*power;
            float blush=ramp((r-g-21)/16f)*ramp((29-g+b)/14f)*ramp((y-135)/25f)*ramp((245-y)/25f)*power;
            float d=10*dark,f=6*gold,z=5*skin,a=3*blush;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-d+f+z+a)),Render.clip(Math.round(G-d+f+.2f*z-.3f*a)),Render.clip(Math.round(B-d+f+z+.4f*a)));
        }

        // Small, hue-limited correction toward turquoise in medium
        // blue-green water; avoid changing foam and warm skin.
        private void targetCoastalPortrait(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255;
            float y=(54*r+183*g+19*b)/256f;
            float m=ramp((g-r-38)/18f)*ramp((b-g-6)/10f)*ramp((32-(b-g))/14f)
                *ramp((y-100)/22f)*ramp((195-y)/25f)*strength/100f;
            int t=mapped[i],R=t>>16&255,G=t>>8&255,B=t&255;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-1*m)),Render.clip(Math.round(G+6*m)),Render.clip(Math.round(B-4*m)));
        }

        // A local violet lift retains the contrast of purple snow
        // and dark silhouettes without changing ordinary storm scenes.
        private void targetFireDusk(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255;
            float y=(54*r+183*g+19*b)/256f;
            int span=Cartoon.spread(r,g,b),t=mapped[i];
            float orange=ramp((r-g-35)/25f)*ramp((g-b-8)/16f)*ramp((y-55)/26f)*ramp((205-y)/36f)*ramp((220-span)/35f)*strength/100f;
            float m=ramp((r-g-3)/12f)*ramp((b-g-8)/16f)*ramp((y-24)/22f)
                *ramp((135-y)/30f)*ramp((135-span)/30f)*strength/100f;
            mapped[i]=Ultra.rgb(Render.clip(Math.round((t>>16&255)+3*m-2*orange)),Render.clip(Math.round((t>>8&255)+3*m+9*orange)),Render.clip(Math.round((t&255)+9*m+3*orange)));
        }

        // Flame-lit illustration: keep stars and gold glints brilliant
        // while separating cool navy and violet from orange light.
        private void targetSolarEmbers(int i){
            int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,t=mapped[i],span=Cartoon.spread(r,g,b);
            int R=t>>16&255,G=t>>8&255,B=t&255;
            float y=Quality.luma(c),power=strength/100f;
            float violet=ramp((r-g-1)/14f)*ramp((b-g-3)/15f)*ramp((y-6)/13f)*ramp((125-y)/30f)*power;
            float navy=ramp((b-r-6)/15f)*ramp((b-g-6)/15f)*ramp((y-8)/15f)*ramp((110-y)/30f)*power;
            float gold=ramp((r-g-6)/18f)*ramp((g-b-12)/18f)*ramp((y-125)/27f)*ramp((247-y)/22f)*power;
            float rose=ramp((r-g-12)/20f)*ramp((b-g-3)/12f)*ramp((y-90)/25f)*ramp((210-y)/27f)*power;
            mapped[i]=Ultra.rgb(Render.clip(Math.round(R-13*violet-6*navy+4*gold+2*rose)),Render.clip(Math.round(G-15*violet-8*navy+9*gold-3*rose)),Render.clip(Math.round(B-13*violet-5*navy+4*gold+5*rose)));
        }

        private void targetNavyDusk(int i){
            int x=i%w,y=i/w,l=Quality.luma(source[i]);
            float relief=0;
            if(x>=navyReach&&x<w-navyReach&&y>=navyReach&&y<h-navyReach){
                float local=(Quality.luma(source[i-navyReach])+Quality.luma(source[i+navyReach])+Quality.luma(source[i-navyReach*w])+Quality.luma(source[i+navyReach*w]))*.25f;
                relief=l-local;
            }
            mapped[i]=NavyDusk.correct(source[i],mapped[i],panel,strength,relief);
        }
    }
}
