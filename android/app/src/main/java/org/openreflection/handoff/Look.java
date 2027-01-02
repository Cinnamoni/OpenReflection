package org.openreflection.handoff;
class Look {
  int softness=35,idealSoftening=0;
  boolean softEdges(){return !auto&&!pc&&(mode==Silk.MODE||mode==GRADIENTS);}
  int adaptiveSharp=0,patternSize=16,smoothing=InkWash.DEFAULT;
  boolean wash(){return !pc&&!auto&&mode==Serpentine.WASH;}
  private boolean dualNeon, diffusedLight, idealBaseLight, idealPaleViolet, idealHighKeySilk, idealBlueSnow, idealWarmWater, idealFirelight, idealGemPortrait, idealWarmWood, idealNeonGlow, idealMoonlight, idealAqua, idealSpringCel, idealAurora, idealPastelFestive, idealJade, idealRoseSnow, idealUniform, idealCloudSky, idealWarmCoolCity, idealVioletReflection, idealMixedContrast, idealSunlitLavender, idealNeutralWash, idealCoolShadowInk, idealLowCoolInk, idealNeutralPigment, idealWhiteGuard, idealWarmToneInk, idealExtendedNeutralPigment, idealCoolNightInk, idealDeepNavyInk, idealRichFestiveGold, idealSaturatedBlue, idealWarmBeamInk, idealSunlitDay, idealWaterShadowInk, idealWarmFabricInk, idealBrightMixed, idealForestTexture, idealCoolFabric, idealSatinMidtone, idealAutumnLight, idealBrightNeutral, idealWarmViolet, idealShadedFoliage, idealPaleFabric, idealFestivalViolet, idealBacklitBlue, idealFestivalNight;
  private int sageScene, idealScene, idealShadow, idealGold, idealVioletSky, idealDaylightSky, idealMist, idealFestive, idealSunset, idealPaperPortrait, idealCoolRim, idealAquaGold;
  boolean diffusedLightActive(){return diffusedLight;}
  boolean sageSceneActive(){return sageScene!=SageScene.NONE;}
  boolean neonAdaptiveActive(){return dualNeon;}
  void configureNeonScene(int[] source,int left,int top,int right,int bottom,Panel[] panels){
   Panel table=selectedTable(panels);
   boolean idealSelected=!auto&&!pc&&profile==Profile.ANIME&&strength>=70&&mode==SkipperHybrid.BALANCED&&
       tableBrightness==0&&calibration==SpectraLooks.slot(Skipper.IDEAL)&&table!=null&&table.spectraCoordinates();
   int sourceWidth=FrameTools.width(source);
   idealVioletSky=idealSelected?IdealVioletSky.route(source,sourceWidth,left,top,right,bottom):0;
   idealScene=idealSelected?IdealTone.scene(source,sourceWidth,left,top,right,bottom):0;
   idealDaylightSky=idealSelected&&idealVioletSky==0?IdealDaylightSky.route(source,sourceWidth,left,top,right,bottom,idealScene):0;
   idealAqua=idealVioletSky==0&&idealDaylightSky==0&&(idealScene>>>8)>0&&IdealAqua.accepts(source,sourceWidth,left,top,right,bottom);
   idealBaseLight=idealSelected&&idealVioletSky==0&&idealDaylightSky==0&&idealScene==0&&IdealLight.accepts(source,sourceWidth,left,top,right,bottom);
   idealShadow=idealSelected&&idealVioletSky==0&&idealDaylightSky==0&&idealScene==0?IdealShadow.route(source,sourceWidth,left,top,right,bottom):0;
   idealFirelight=idealBaseLight&&idealShadow==1&&IdealFirelight.accepts(source,sourceWidth,left,top,right,bottom);
   idealWarmWater=idealBaseLight&&idealShadow==1&&IdealWarmWater.accepts(source,sourceWidth,left,top,right,bottom);
   idealGold=idealSelected&&idealVioletSky==0&&idealDaylightSky==0&&idealScene==0&&idealShadow==0?IdealGold.route(source,sourceWidth,left,top,right,bottom):0;
   idealFestive=idealBaseLight&&idealGold>0?IdealFestive.route(source,sourceWidth,left,top,right,bottom,idealGold):0;
   idealPastelFestive=idealFestive>0&&IdealFestive.pastel(source,sourceWidth,left,top,right,bottom);
   idealPaleViolet=idealBaseLight&&idealShadow==0&&idealGold==0&&IdealPaleViolet.accepts(source,sourceWidth,left,top,right,bottom);
   idealHighKeySilk=idealBaseLight&&!idealPaleViolet&&idealShadow==0&&idealGold==0&&IdealHighKeySilk.accepts(source,sourceWidth,left,top,right,bottom);
   idealSpringCel=idealHighKeySilk&&IdealSpringCel.accepts(source,sourceWidth,left,top,right,bottom);
   idealBlueSnow=(idealDaylightSky>0||idealBaseLight&&!idealPaleViolet&&!idealHighKeySilk&&idealShadow==0&&idealGold==0)&&IdealBlueSnow.accepts(source,sourceWidth,left,top,right,bottom);
   idealAurora=idealVioletSky==0&&!idealBlueSnow&&!idealAqua&&(idealScene>>>8)>0&&IdealAurora.accepts(source,sourceWidth,left,top,right,bottom);
   idealCloudSky=idealVioletSky==0&&idealDaylightSky==0&&!idealBlueSnow&&!idealAqua&&!idealAurora&&(idealScene&255)==0&&(idealScene>>>8)>0&&IdealCloudSky.accepts(source,sourceWidth,left,top,right,bottom);
   idealMist=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow?IdealMist.route(source,sourceWidth,left,top,right,bottom):0;
   idealGemPortrait=idealBaseLight&&idealShadow<=1&&idealGold==0&&!idealFirelight&&!idealWarmWater&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&IdealGemPortrait.accepts(source,sourceWidth,left,top,right,bottom);
   idealWarmWood=idealBaseLight&&idealShadow==0&&(idealGold==0||idealGold==2)&&idealFestive==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&IdealWarmWood.accepts(source,sourceWidth,left,top,right,bottom);
   idealUniform=idealBaseLight&&idealShadow==0&&(idealGold==2||idealGold==4)&&idealFestive==0&&!idealWarmWood&&IdealUniform.accepts(source,sourceWidth,left,top,right,bottom);
   idealAutumnLight=idealBaseLight&&idealShadow==0&&(idealGold==2||idealGold==4||idealGold==6)&&idealFestive==0&&!idealWarmWood&&!idealUniform&&IdealAutumnLight.accepts(source,sourceWidth,left,top,right,bottom);
   idealAquaGold=idealBaseLight&&idealShadow==0&&(idealGold==2||idealGold==4)&&idealFestive==0&&!idealWarmWood&&!idealUniform&&!idealAutumnLight?IdealAquaGold.route(source,sourceWidth,left,top,right,bottom,idealGold):0;
   idealSunlitLavender=idealBaseLight&&idealShadow==0&&(idealGold==2||idealGold==4)&&idealFestive==0&&!idealWarmWood&&!idealAutumnLight&&idealAquaGold==0&&IdealSunlitLavender.accepts(source,sourceWidth,left,top,right,bottom);
   idealNeonGlow=idealBaseLight&&idealShadow>=1&&idealShadow<=2&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&IdealNeonGlow.accepts(source,sourceWidth,left,top,right,bottom);
   idealSunset=idealBaseLight&&idealShadow==1&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow?IdealSunset.route(source,sourceWidth,left,top,right,bottom):0;
   idealJade=idealBaseLight&&idealShadow<=1&&idealGold==0&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&!idealWarmWood&&idealMist==0&&idealSunset==0&&IdealJade.accepts(source,sourceWidth,left,top,right,bottom);
   idealMixedContrast=idealBaseLight&&idealShadow==1&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow&&idealSunset==0&&!idealJade&&IdealShadow.mixedContrast(source,sourceWidth,left,top,right,bottom);
   idealMoonlight=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&IdealMoonlight.accepts(source,sourceWidth,left,top,right,bottom);
   idealRoseSnow=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&IdealRoseSnow.accepts(source,sourceWidth,left,top,right,bottom);
   idealPaperPortrait=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow?IdealPaperPortrait.route(source,sourceWidth,left,top,right,bottom):0;
   idealCoolRim=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0?IdealCoolRim.route(source,sourceWidth,left,top,right,bottom):0;
   idealWarmCoolCity=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&IdealWarmCoolCity.accepts(source,sourceWidth,left,top,right,bottom);
   idealVioletReflection=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&IdealVioletReflection.accepts(source,sourceWidth,left,top,right,bottom);
   idealNeutralWash=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&IdealNeutralWash.accepts(source,sourceWidth,left,top,right,bottom);
   idealCoolShadowInk=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&IdealCoolShadowInk.accepts(source,sourceWidth,left,top,right,bottom);
   idealLowCoolInk=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&IdealCoolShadowInk.acceptsLow(source,sourceWidth,left,top,right,bottom);
   idealNeutralPigment=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&IdealNeutralPigment.accepts(source,sourceWidth,left,top,right,bottom);
   idealWhiteGuard=idealBaseLight&&(((idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment)||((idealShadow==1||idealShadow==2)&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow&&idealSunset==0&&!idealJade&&!idealMixedContrast)))&&IdealShadow.acceptsWhiteGuard(source,sourceWidth,left,top,right,bottom);
   idealWarmToneInk=idealBaseLight&&idealShadow==0&&(((idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment&&!idealWhiteGuard)||((idealGold==2||idealGold==4||idealGold==6)&&!idealWarmWood&&idealFestive==0&&!idealSunlitLavender&&!idealUniform&&!idealAutumnLight&&idealAquaGold==0)))&&IdealWarmToneInk.accepts(source,sourceWidth,left,top,right,bottom);
   idealExtendedNeutralPigment=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment&&!idealWhiteGuard&&!idealWarmToneInk&&IdealNeutralPigment.acceptsExtended(source,sourceWidth,left,top,right,bottom);
   idealCoolNightInk=idealBaseLight&&idealShadow==1&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow&&idealSunset==0&&!idealJade&&!idealMixedContrast&&!idealWhiteGuard&&IdealShadow.acceptsCoolNight(source,sourceWidth,left,top,right,bottom);
   idealDeepNavyInk=!idealBaseLight&&idealShadow==2&&idealScene==0&&idealVioletSky==0&&idealDaylightSky==0&&!idealWhiteGuard&&IdealShadow.acceptsDeepNavy(source,sourceWidth,left,top,right,bottom);
   idealRichFestiveGold=idealFestive>0&&!idealPastelFestive&&IdealFestive.richGold(source,sourceWidth,left,top,right,bottom);
   idealSaturatedBlue=(idealScene>>>8)>0&&(idealScene&255)==0&&idealVioletSky==0&&!idealBlueSnow&&!idealAurora&&idealDaylightSky==0&&!idealAqua&&!idealCloudSky&&IdealTone.saturatedBlue(source,sourceWidth,left,top,right,bottom);
   idealWarmBeamInk=idealBaseLight&&(idealShadow==1||idealShadow==2)&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow&&idealSunset==0&&!idealJade&&!idealMixedContrast&&!idealWhiteGuard&&!idealCoolNightInk&&IdealShadow.acceptsWarmBeam(source,sourceWidth,left,top,right,bottom);
   idealSatinMidtone=idealShadow==2&&(idealBaseLight||idealDeepNavyInk)&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow&&idealSunset==0&&!idealJade&&!idealMixedContrast&&!idealWhiteGuard&&!idealCoolNightInk&&!idealWarmBeamInk&&IdealShadow.acceptsSatinMidtone(source,sourceWidth,left,top,right,bottom);
   idealWarmFabricInk=idealBaseLight&&idealShadow==1&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow&&idealSunset==0&&!idealJade&&!idealMixedContrast&&!idealWhiteGuard&&!idealCoolNightInk&&!idealWarmBeamInk&&IdealShadow.acceptsWarmFabric(source,sourceWidth,left,top,right,bottom);
   idealSunlitDay=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment&&!idealExtendedNeutralPigment&&!idealWhiteGuard&&!idealWarmToneInk&&IdealSunlitDay.accepts(source,sourceWidth,left,top,right,bottom);
   idealWaterShadowInk=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment&&!idealExtendedNeutralPigment&&!idealWhiteGuard&&!idealWarmToneInk&&!idealSunlitDay&&IdealWaterShadowInk.accepts(source,sourceWidth,left,top,right,bottom);
   idealBrightMixed=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment&&!idealExtendedNeutralPigment&&!idealWhiteGuard&&!idealWarmToneInk&&!idealSunlitDay&&!idealWaterShadowInk&&IdealBrightMixed.accepts(source,sourceWidth,left,top,right,bottom);
   idealForestTexture=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment&&!idealExtendedNeutralPigment&&!idealWhiteGuard&&!idealWarmToneInk&&!idealSunlitDay&&!idealWaterShadowInk&&!idealBrightMixed&&IdealShadow.acceptsForestTexture(source,sourceWidth,left,top,right,bottom);
   idealCoolFabric=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow&&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow&&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment&&!idealExtendedNeutralPigment&&!idealWhiteGuard&&!idealWarmToneInk&&!idealSunlitDay&&!idealWaterShadowInk&&!idealBrightMixed&&!idealForestTexture&&IdealBrightMixed.acceptsCoolFabric(source,sourceWidth,left,top,right,bottom);
   // Refine only ordinary Ideal shadow or unclaimed base-light scenes.
   if(idealBaseLight&&idealShadow==2&&!idealNeonGlow&&!idealJade
       &&!idealWhiteGuard&&!idealWarmBeamInk&&!idealSatinMidtone&&IdealShadow.acceptsBlueTwilight(source,sourceWidth,left,top,right,bottom))idealShadow=6;
   if(idealBaseLight&&idealShadow==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow
       &&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealWarmWood&&!idealNeonGlow&&!idealMoonlight&&!idealAqua&&!idealSpringCel&&!idealAurora&&!idealPastelFestive&&!idealJade&&!idealRoseSnow&&!idealUniform&&!idealCloudSky
       &&!idealWarmCoolCity&&!idealVioletReflection&&!idealMixedContrast&&!idealSunlitLavender&&!idealNeutralWash&&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment
       &&!idealWhiteGuard&&!idealWarmToneInk&&!idealExtendedNeutralPigment&&!idealCoolNightInk&&!idealDeepNavyInk&&!idealRichFestiveGold&&!idealSaturatedBlue&&!idealWarmBeamInk&&!idealSunlitDay&&!idealWaterShadowInk&&!idealWarmFabricInk&&!idealBrightMixed
       &&!idealForestTexture&&!idealCoolFabric&&!idealSatinMidtone&&!idealAutumnLight&&idealGold==0&&idealMist==0&&idealAquaGold==0&&idealPaperPortrait==0&&idealCoolRim==0&&idealSunset==0&&IdealShadow.acceptsBlueTwilight(source,sourceWidth,left,top,right,bottom))idealShadow=7;
   idealBrightNeutral=(idealNeutralPigment||idealExtendedNeutralPigment)&&IdealNeutralPigment.acceptsBrightNeutral(source,sourceWidth,left,top,right,bottom);
   idealWarmViolet=(idealAutumnLight||idealFestive>0)&&!idealPastelFestive&&!idealRichFestiveGold&&IdealGold.acceptsWarmViolet(source,sourceWidth,left,top,right,bottom);
   idealShadedFoliage=idealBaseLight&&idealShadow==1&&idealSunset<=1&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow&&!idealJade&&!idealMixedContrast&&!idealWhiteGuard&&!idealCoolNightInk&&!idealWarmBeamInk&&!idealWarmFabricInk&&IdealShadow.acceptsShadedFoliage(source,sourceWidth,left,top,right,bottom);
   idealPaleFabric=idealBaseLight&&(idealForestTexture||idealShadow==1)&&idealSunset==0&&!idealFirelight&&!idealWarmWater&&!idealGemPortrait&&!idealNeonGlow&&!idealJade&&!idealMixedContrast&&!idealWhiteGuard&&!idealCoolNightInk&&!idealWarmBeamInk&&!idealWarmFabricInk&&!idealShadedFoliage&&IdealShadow.acceptsPaleFabric(source,sourceWidth,left,top,right,bottom);
   // Only the two parent routes that use this correction need the extra scan.
   idealFestivalViolet=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow
       &&idealMist==0&&!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow
       &&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash
       &&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment&&!idealExtendedNeutralPigment&&!idealWhiteGuard
       &&!idealWarmToneInk&&!idealSunlitDay&&!idealWaterShadowInk&&!idealForestTexture&&!idealCoolFabric
       &&IdealBrightMixed.acceptsFestivalViolet(source,sourceWidth,left,top,right,bottom);
   // The new guard only affects Mist or the unclaimed base-light route.
   idealBacklitBlue=idealBaseLight&&idealShadow==0&&idealGold==0&&!idealFestivalViolet&&!idealPaleViolet&&!idealHighKeySilk&&!idealBlueSnow
       &&(idealMist>0||(!idealGemPortrait&&!idealWarmWood&&!idealMoonlight&&!idealJade&&!idealRoseSnow
       &&idealPaperPortrait==0&&idealCoolRim==0&&!idealWarmCoolCity&&!idealVioletReflection&&!idealNeutralWash
       &&!idealCoolShadowInk&&!idealLowCoolInk&&!idealNeutralPigment&&!idealExtendedNeutralPigment&&!idealWhiteGuard
       &&!idealWarmToneInk&&!idealSunlitDay&&!idealWaterShadowInk&&!idealBrightMixed&&!idealForestTexture&&!idealCoolFabric))
       &&IdealMist.acceptsBacklitBlue(source,sourceWidth,left,top,right,bottom);
   idealFestivalNight=idealBaseLight&&idealShadow==1&&idealSunset==0&&!idealFirelight&&!idealWarmWater&&!idealNeonGlow&&!idealJade&&!idealMixedContrast&&!idealWhiteGuard&&!idealCoolNightInk&&!idealWarmBeamInk&&!idealWarmFabricInk&&!idealShadedFoliage&&!idealPaleFabric&&IdealGemPortrait.acceptsFestivalNight(source,sourceWidth,left,top,right,bottom);
   dualNeon=!auto&&!pc&&profile==Profile.ANIME&&strength>=70&&
       (mode==SkipperHybrid.BALANCED||mode==NeonGamut.BALANCE)&&calibration==SpectraLooks.slot(Skipper.ID)&&
       table!=null&&table.hasCameraInkCoordinates()&&DualNeon.accepts(source,FrameTools.width(source),left,top,right,bottom);
   diffusedLight=!dualNeon&&!auto&&!pc&&profile==Profile.ANIME&&strength>=70&&
       mode==SkipperHybrid.BALANCED&&tableBrightness==0&&calibration==SpectraLooks.slot(Skipper.ID)&&
       table!=null&&table.hasCameraInkCoordinates()&&DiffusedLight.matches(source,FrameTools.width(source),left,top,right,bottom);
   sageScene=!dualNeon&&!auto&&!pc&&profile==Profile.ANIME&&strength>=70&&
       mode==SkipperHybrid.BALANCED&&tableBrightness==0&&calibration==SpectraLooks.slot(Skipper.ID)&&
       table!=null&&table.hasCameraInkCoordinates()?SageScene.classify(source,FrameTools.width(source),left,top,right,bottom):SageScene.NONE;
   if(sageScene==SageScene.COOL_LOW_KEY){
       diffusedLight=false;
       sageScene=SageScene.TEAL_STARFIELD;
   }else if(diffusedLight)sageScene=SageScene.NONE;
  }
  Profile preparationProfile(){
   return dualNeon||diffusedLight||(sageScene==SageScene.WARM_LIGHT||sageScene==SageScene.CHARCOAL||sageScene==SageScene.SNOW_WATERCOLOR||sageScene==SageScene.DESERT_LIGHT||sageScene==SageScene.GOLD_CHARCOAL||sageScene==SageScene.FESTIVAL_VIOLET||sageScene==SageScene.PARCHMENT_ART||sageScene==SageScene.SKY_CREW)||pc||(wash()&&profile==Profile.KUWAHARA)?Profile.STANDARD:profile;
  }
  boolean geometric(){return !pc&&!auto&&(Geometry.valid(mode)||mode==Fingerprint.MODE||Fractal.valid(mode));}
  // Encoded Default variant keeps the panel baseline independent of optional
  // camera corrections and the experimental engine.
  static final int BASE=15;
  int texture,textureAmount=55;
  static void frameDefault(Look s,boolean available){
   s.dualNeon=false;s.diffusedLight=false;s.sageScene=SageScene.NONE;s.idealScene=0;s.idealBaseLight=false;s.idealPaleViolet=false;s.idealHighKeySilk=false;s.idealBlueSnow=false;s.idealMist=0;s.idealWarmWater=false;s.idealFirelight=false;s.idealGemPortrait=false;s.idealWarmWood=false;s.idealUniform=false;s.idealAutumnLight=false;s.idealBrightNeutral=false;s.idealWarmViolet=false;s.idealShadedFoliage=false;s.idealPaleFabric=false;s.idealFestivalViolet=false;s.idealBacklitBlue=false;s.idealFestivalNight=false;s.idealAquaGold=0;s.idealCloudSky=false;s.idealWarmCoolCity=false;s.idealVioletReflection=false;s.idealMixedContrast=false;s.idealSunlitLavender=false;s.idealNeutralWash=false;s.idealCoolShadowInk=false;s.idealLowCoolInk=false;s.idealNeutralPigment=false;s.idealWhiteGuard=false;s.idealWarmToneInk=false;s.idealExtendedNeutralPigment=false;s.idealCoolNightInk=false;s.idealDeepNavyInk=false;s.idealRichFestiveGold=false;s.idealSaturatedBlue=false;s.idealWarmBeamInk=false;s.idealSunlitDay=false;s.idealWaterShadowInk=false;s.idealWarmFabricInk=false;s.idealBrightMixed=false;s.idealForestTexture=false;s.idealCoolFabric=false;s.idealSatinMidtone=false;s.idealNeonGlow=false;s.idealMoonlight=false;s.idealAqua=false;s.idealSunset=0;s.idealSpringCel=false;s.idealAurora=false;s.idealPastelFestive=false;s.idealJade=false;s.idealRoseSnow=false;s.idealPaperPortrait=0;s.idealCoolRim=0;s.idealVioletSky=0;s.idealDaylightSky=0;s.idealShadow=0;s.idealGold=0;s.idealFestive=0;s.softness=35;s.idealSoftening=0;s.adaptiveSharp=0;s.smoothing=InkWash.DEFAULT;s.patternSize=16;s.texture=0;s.textureAmount=55;
   s.profile=Profile.STANDARD;s.auto=true;s.mode=BASE;s.calibration=available&&!s.tablesOff?0:-1;
   s.filter=0;s.sat=s.contrast=s.strength=100;s.bright=s.sharp=s.clarity=s.edge=0;
   s.wr=s.wg=s.wb=0;s.block=4;s.portraitEdge=42;s.landscapeEdge=72;s.cartoonEdge=90;s.pc=s.lightCurve=false;s.lanczos=true;s.bands=new int[8];s.basic();
  }
  // Recipe IDs are appended after the native profiles; never reorder them.
  static final int SKIPPER_ANIME_PROFILE=Profile.values().length+4;
  static final int SKIPPER_IDEAL_PROFILE=SKIPPER_ANIME_PROFILE+11;
  static final int SKIPPER_REFINED_PROFILE=SKIPPER_ANIME_PROFILE+12;
  static final int SKIPPER_VIVID_PROFILE=ArtPreset.ID+1;
  static boolean skipperProfile(int selected){
   return selected==SKIPPER_VIVID_PROFILE||
       (selected>=SKIPPER_ANIME_PROFILE&&selected<=SKIPPER_REFINED_PROFILE);
  }
  void selectEditorProfile(int selected,int dither){
   Profile[] profiles=Profile.values();
   if(selected==profiles.length+1||selected==profiles.length+2||selected==profiles.length+3||selected==SKIPPER_ANIME_PROFILE+3)selected=SKIPPER_ANIME_PROFILE+1;
   profile=skipperProfile(selected)?Profile.ANIME:
       selected>profiles.length?Profile.STANDARD:profiles[Math.max(0,selected-1)];
   int[] choices=profile==Profile.MANGA?ExtraDither.mono:ExtraDither.colour;
   int id=Serpentine.fromPicker(choices,dither);
   auto=id<0;
   mode=auto?((selected==0)?BASE:0):id;
  }
  boolean baselineMode(){return auto&&mode==BASE&&!pc&&profile==Profile.STANDARD;}
  int ev,curve,range;
  boolean protect;
  boolean pocket(){return !auto&&!pc&&mode==ExtraDither.POCKET;}
  boolean pure(){return !pc&&!auto&&mode==Pure.MODE;}
  boolean sierra(){return !auto&&mode>=11&&mode<=13&&profile!=Profile.MANGA&&!pc;}
  void basic(){
   ev=curve=range=0;protect=false;

  }
  // User override survives look changes and is independent of serialized presets.
  boolean tablesOff;
  void selectTable(int index){
   tablesOff=index<0;
   calibration=index;
  }
  Panel selectedTable(Panel[] panels){
   return tablesOff||calibration<0||calibration>=panels.length?null:panels[calibration];
  }
  int[] mixer;
  static final int REGIONAL=101,ORDERED=102,GRADIENTS=103,OFFICIAL=105;
  boolean dampingOff,sharpeningOff;
  int detailEdge;
  boolean officialDither(){return !auto&&mode==OFFICIAL&&!pc;}
  // Resolve after loading all edit fields, before preparation or memoization.
  void finishControls(int damping,boolean sharpen){
   boolean fixed=officialDither();
   if(fixed){strength=100;smartStrength=false;}
   sharpeningOff=fixed||!sharpen;
   if(sharpeningOff)sharp=adaptiveSharp=0;
   detailEdge=edges();
   dampingOff=fixed||damping==0;
   if(dampingOff)setEdges(0);
   else if(damping==1&&edges()==0)setEdges(70);
  }
  int calibration=-1;
  int tableBrightness;
  private Panel renderingTable(Panel[] panels){
   Panel table=selectedTable(panels);
   // PC and monochrome engines require RGB or neutral endpoints.
   if(table!=null&&table.spectraCoordinates()&&(pc||profile==Profile.MANGA))return null;
   return table==null?null:table.brightness(tableBrightness);
  }
  int oled;boolean smartStrength;
  int shadowCutoff=Regional.DEFAULT_CUTOFF;
  boolean supportsShadowInspection(){return !pc&&!auto&&mode==REGIONAL&&profile!=Profile.MANGA&&strength>0;}
  int sharpeningCutoff(){return !pc&&!auto&&mode==REGIONAL?Regional.cutoff(shadowCutoff):0;}
  void resetDither(){
   softness=35;idealSoftening=0;smoothing=InkWash.DEFAULT;auto=true;mode=BASE;profile=Profile.STANDARD;pc=false;strength=100;
  }
  static void applyTable(int[] pixels,Panel map){
   if(map!=null&&map.styles!=null){AdaptiveColour.apply(pixels,map);return;}
   if(map!=null)RenderWorkers.ranges(pixels.length,pixels.length,(start,end)->{
    int previous=0,mapped=0;
    for(int i=start;i<end;i++){
     if((i&4095)==0)FrameTools.checkpoint(0);
     int c=pixels[i];
     if(i==start||c!=previous){previous=c;mapped=map.mapped(c);}
     pixels[i]=mapped;
    }
   });
  }
  void preparePC(int[] pixels,Panel[] panels){
   Quality.adaptive(pixels,adaptiveSharp);
   Panel map=renderingTable(panels);
   applyTable(pixels,map==null?null:map.prepareForRaster(pixels.length));
   Pixel.pc(pixels,block,strength);
  }
  byte[] renderColor(int[] pixels,Panel[] panels,int[] paper){
   // Apply once to the prepared RGB raster, before any internal trial or
   // pigment selection. Never soften the packed six-ink result.
   if(idealSofteningActive(panels))IdealSoftening.apply(pixels,idealSoftening);
   int[] coolSource=null,paleSource=null,cobaltSource=null,shoulderSource=null,goldenBacklightSource=null,twilightCitySource=null,coolBlueShadowSource=null,moonlitNeutralSource=null,brightCelShadowSource=null,roseGoldMaterialSource=null,coolVioletTwilightSource=null,coolVioletTextileSource=null,coolFurSource=null,brightBlueShadowSource=null,deepCobaltInkSource=null,cobaltLightSource=null,vividBlueVioletSource=null,mixedNightBlueSource=null,mixedBlueReflectionSource=null,redRoseCoolSource=null,twilightShadowSource=null,mixedWarmShadowSource=null,cobaltMistSource=null,violetMoonShadowSource=null,daylightCoolShadowSource=null,rainNeutralSource=null,autumnGoldSource=null,neonCyanSource=null,violetSunsetSource=null;
   if(!pc&&!auto&&mode==SkipperHybrid.BALANCED&&calibration==SpectraLooks.slot(Skipper.IDEAL)
       &&profile==Profile.ANIME&&tableBrightness==0&&strength>=70){
    Panel map=renderingTable(panels);
    if(map!=null&&map.spectraCoordinates()){
     int w=FrameTools.width(pixels);
     IdealSamples sourceStats=IdealSamples.read(pixels,w,pixels.length/w);
     if(IdealVioletSunsetCoverage.accepts(sourceStats))
      violetSunsetSource=pixels.clone();
     if(IdealNeonCyanCoverage.accepts(sourceStats))
      neonCyanSource=pixels.clone();
     if(IdealAutumnGoldCoverage.accepts(sourceStats))
      autumnGoldSource=pixels.clone();
     if(IdealRainNeutralCoverage.accepts(sourceStats))
      rainNeutralSource=pixels.clone();
     if(IdealDaylightCoolShadowCoverage.accepts(sourceStats))
      daylightCoolShadowSource=pixels.clone();
     if(IdealVioletMoonShadowCoverage.accepts(sourceStats))
      violetMoonShadowSource=pixels.clone();
     if(IdealCobaltMistCoverage.accepts(sourceStats))
      cobaltMistSource=pixels.clone();
     if(IdealMixedWarmShadowCoverage.accepts(sourceStats))
      mixedWarmShadowSource=pixels.clone();
     if(IdealTwilightShadowShoulder.accepts(sourceStats))
      twilightShadowSource=pixels.clone();
     if(IdealRedRoseCoolCoverage.accepts(sourceStats))
      redRoseCoolSource=pixels.clone();
     if(IdealMixedBlueReflectionCoverage.accepts(sourceStats))
      mixedBlueReflectionSource=pixels.clone();
     if(IdealMixedNightBlueCoverage.accepts(sourceStats))
      mixedNightBlueSource=pixels.clone();
     if(IdealVividBlueVioletCoverage.accepts(sourceStats))
      vividBlueVioletSource=pixels.clone();
     if(IdealCobaltLightCoverage.accepts(sourceStats))
      cobaltLightSource=pixels.clone();
     if(IdealDeepCobaltInkBalance.accepts(sourceStats))
      deepCobaltInkSource=pixels.clone();
     if(IdealBrightBlueShadowCoverage.accepts(sourceStats))
      brightBlueShadowSource=pixels.clone();
     if(IdealCoolFurCoverage.accepts(sourceStats))
      coolFurSource=pixels.clone();
     if(IdealCoolVioletTextileCoverage.accepts(sourceStats))
      coolVioletTextileSource=pixels.clone();
     if(IdealCoolVioletTwilightCoverage.accepts(sourceStats))
      coolVioletTwilightSource=pixels.clone();
     if(IdealRoseGoldMaterialCoverage.accepts(sourceStats))
      roseGoldMaterialSource=pixels.clone();
     if(IdealBrightCelShadowCoverage.accepts(sourceStats))
      brightCelShadowSource=pixels.clone();
     if(IdealMoonlitNeutralShadowCoverage.accepts(sourceStats))
      moonlitNeutralSource=pixels.clone();
     if(IdealCoolBlueShadowCoverage.accepts(sourceStats))
      coolBlueShadowSource=pixels.clone();
     if(IdealBlueNightConservation.accepts(sourceStats))
      coolSource=pixels.clone();
     else if(IdealPaleCyanConservation.accepts(sourceStats))
      paleSource=pixels.clone();
     else if(IdealCobaltWaterConservation.accepts(sourceStats))
      cobaltSource=pixels.clone();
     else if(IdealCobaltShadowShoulder.accepts(sourceStats))
      shoulderSource=pixels.clone();
     else if(IdealGoldenBacklightCoverage.accepts(sourceStats))
      goldenBacklightSource=pixels.clone();
     else if(IdealTwilightCityCoverage.accepts(sourceStats))
      twilightCitySource=pixels.clone();
    }
   }
   byte[] raw=renderIdealTrials(pixels,panels,paper,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true);
   if(coolSource!=null){
    byte[] candidate=IdealBlueNightConservation.choose(coolSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(paleSource!=null){
    byte[] candidate=IdealPaleCyanConservation.choose(paleSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(cobaltSource!=null){
    byte[] candidate=IdealCobaltWaterConservation.choose(cobaltSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(shoulderSource!=null){
    byte[] candidate=IdealCobaltShadowShoulder.choose(shoulderSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(goldenBacklightSource!=null){
    byte[] candidate=IdealGoldenBacklightCoverage.choose(goldenBacklightSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(twilightCitySource!=null){
    byte[] candidate=IdealTwilightCityCoverage.choose(twilightCitySource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(coolBlueShadowSource!=null){
    byte[] candidate=IdealCoolBlueShadowCoverage.choose(coolBlueShadowSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(moonlitNeutralSource!=null){
    byte[] candidate=IdealMoonlitNeutralShadowCoverage.choose(moonlitNeutralSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(brightCelShadowSource!=null){
    byte[] candidate=IdealBrightCelShadowCoverage.choose(brightCelShadowSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(roseGoldMaterialSource!=null){
    byte[] candidate=IdealRoseGoldMaterialCoverage.choose(roseGoldMaterialSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(coolVioletTwilightSource!=null){
    byte[] candidate=IdealCoolVioletTwilightCoverage.choose(coolVioletTwilightSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(coolVioletTextileSource!=null){
    byte[] candidate=IdealCoolVioletTextileCoverage.choose(coolVioletTextileSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(coolFurSource!=null){
    byte[] candidate=IdealCoolFurCoverage.choose(coolFurSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(brightBlueShadowSource!=null){
    byte[] candidate=IdealBrightBlueShadowCoverage.choose(brightBlueShadowSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(deepCobaltInkSource!=null){
    byte[] candidate=IdealDeepCobaltInkBalance.choose(deepCobaltInkSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(cobaltLightSource!=null){
    byte[] candidate=IdealCobaltLightCoverage.choose(cobaltLightSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(vividBlueVioletSource!=null){
    byte[] candidate=IdealVividBlueVioletCoverage.choose(vividBlueVioletSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(mixedNightBlueSource!=null){
    byte[] candidate=IdealMixedNightBlueCoverage.choose(mixedNightBlueSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(mixedBlueReflectionSource!=null){
    byte[] candidate=IdealMixedBlueReflectionCoverage.choose(mixedBlueReflectionSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(redRoseCoolSource!=null){
    byte[] candidate=IdealRedRoseCoolCoverage.choose(redRoseCoolSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(twilightShadowSource!=null){
    byte[] candidate=IdealTwilightShadowShoulder.choose(twilightShadowSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(mixedWarmShadowSource!=null){
    byte[] candidate=IdealMixedWarmShadowCoverage.choose(mixedWarmShadowSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(cobaltMistSource!=null){
    byte[] candidate=IdealCobaltMistCoverage.choose(cobaltMistSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(violetMoonShadowSource!=null){
    byte[] candidate=IdealVioletMoonShadowCoverage.choose(violetMoonShadowSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(daylightCoolShadowSource!=null){
    byte[] candidate=IdealDaylightCoolShadowCoverage.choose(daylightCoolShadowSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(rainNeutralSource!=null){
    byte[] candidate=IdealRainNeutralCoverage.choose(rainNeutralSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(autumnGoldSource!=null){
    byte[] candidate=IdealAutumnGoldCoverage.choose(autumnGoldSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(neonCyanSource!=null){
    byte[] candidate=IdealNeonCyanCoverage.choose(neonCyanSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   if(violetSunsetSource!=null){
    byte[] candidate=IdealVioletSunsetCoverage.choose(violetSunsetSource,raw);
    if(candidate!=raw){
     raw=candidate;
     for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
    }
   }
   return raw;
  }
  private byte[] renderIdealTrials(int[] pixels,Panel[] panels,int[] paper,boolean lavender,boolean silverIce,boolean festiveTeal,boolean darkViolet,boolean paperField,boolean goldWash,boolean warmBlueDay,boolean coolNight,boolean lanternFloor,boolean saturatedBlue,boolean mossShadow,boolean candleCel,boolean roseWash,boolean pastelPortrait,boolean graphicViolet,boolean diffuseLight,boolean daylightCoolBlend,boolean snowVioletTone,boolean warmPastelInk,boolean blueNightFloor,boolean watercolorGoldInk,boolean cobaltReflection,boolean pastelRegionCoverage,boolean coolRainCoverage,boolean brightCyanPeachCoverage,boolean coolWatercolorCoverage,boolean greenWashCoverage,boolean coolConvexCoverage,boolean lanternRadiance,boolean roseNeutralCoverage,boolean tealMistCoverage,boolean emberWarmTarget,boolean coolNeutralField,boolean warmSimplexField,boolean blueShadowGradient,boolean violetShadowField,boolean coolVioletLight,boolean mixedGreenLight,boolean warmMaterialBuffer,boolean winterLightCoverage,boolean amberCloudCoverage,boolean violetWarmLight,boolean blueRainCoverage,boolean mixedGoldenDaylight,boolean deepBlueStructure,boolean goldRoseCoverage,boolean cobaltAmberShadow,boolean canopyCoverage,boolean springLightCoverage,boolean amberSimplexCoverage,boolean auroraCoverage,boolean watercolorVioletGuard,boolean meadowGoldCoverage,boolean luminousBlueGradient,boolean mutedPaperCoverage,boolean guardedGoldCoverage,boolean creamAmberCoverage,boolean cyanMistCoverage,boolean luminousRosePaperCoverage,boolean coolCityCoverage,boolean goldenPaperCoverage,boolean candleWarmCoverage,boolean brightWarmCoverage,boolean sunlitLandscapeCoverage,boolean nightGoldCoverage,boolean navyVioletCoverage,boolean cobaltTwilightCoverage,boolean festiveRoseCoverage,boolean watercolorPaperCoverage,boolean radiantAmberCoverage,boolean silkLanternCoverage,boolean brightCelPaperCoverage,boolean warmRoseShadowCoverage,boolean warmLocalCoverage,boolean mutedWarmTileCoverage,boolean cyanPlateauCoverage,boolean roseNeutralTileCoverage,boolean luminousVioletMaterialCoverage,boolean canopyTealSimplex,boolean mutedLightMaterialCoverage,boolean goldenNightPlateauCoverage){
   if(!pc&&!auto&&mode==SkipperHybrid.BALANCED&&calibration==SpectraLooks.slot(Skipper.IDEAL)
       &&profile==Profile.ANIME&&tableBrightness==0&&strength>=70){
    Panel map=renderingTable(panels);int w=FrameTools.width(pixels);
    if(map!=null&&map.spectraCoordinates()){
     IdealSamples stats=IdealSamples.read(pixels,w,pixels.length/w);
     if(goldenNightPlateauCoverage&&IdealGoldenNightPlateauCoverage.accepts(stats))
      return IdealGoldenNightPlateauCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,brightCelPaperCoverage,warmRoseShadowCoverage,warmLocalCoverage,mutedWarmTileCoverage,cyanPlateauCoverage,roseNeutralTileCoverage,luminousVioletMaterialCoverage,canopyTealSimplex,mutedLightMaterialCoverage,false));
     if(mutedLightMaterialCoverage&&IdealMutedLightMaterialCoverage.accepts(stats))
      return IdealMutedLightMaterialCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,brightCelPaperCoverage,warmRoseShadowCoverage,warmLocalCoverage,mutedWarmTileCoverage,cyanPlateauCoverage,roseNeutralTileCoverage,luminousVioletMaterialCoverage,canopyTealSimplex,false,false));
     if(canopyTealSimplex&&IdealCanopyTealSimplex.accepts(stats))
      return IdealCanopyTealSimplex.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,brightCelPaperCoverage,warmRoseShadowCoverage,warmLocalCoverage,mutedWarmTileCoverage,cyanPlateauCoverage,roseNeutralTileCoverage,luminousVioletMaterialCoverage,false,false,false));
     if(luminousVioletMaterialCoverage&&IdealLuminousVioletMaterialCoverage.accepts(stats))
      return IdealLuminousVioletMaterialCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,brightCelPaperCoverage,warmRoseShadowCoverage,warmLocalCoverage,mutedWarmTileCoverage,cyanPlateauCoverage,roseNeutralTileCoverage,false,false,false,false));
     if(roseNeutralTileCoverage&&IdealRoseNeutralTileCoverage.accepts(stats))
      return IdealRoseNeutralTileCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,brightCelPaperCoverage,warmRoseShadowCoverage,warmLocalCoverage,mutedWarmTileCoverage,cyanPlateauCoverage,false,false,false,false,false));
     if(cyanPlateauCoverage&&IdealCyanPlateauCoverage.accepts(stats))
      return IdealCyanPlateauCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,brightCelPaperCoverage,warmRoseShadowCoverage,warmLocalCoverage,mutedWarmTileCoverage,false,false,false,false,false,false));
     if(mutedWarmTileCoverage&&IdealMutedWarmTileCoverage.accepts(stats))
      return IdealMutedWarmTileCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,brightCelPaperCoverage,warmRoseShadowCoverage,warmLocalCoverage,false,false,false,false,false,false,false));
     if(warmLocalCoverage&&IdealWarmLocalCoverage.accepts(stats))
      return IdealWarmLocalCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,brightCelPaperCoverage,warmRoseShadowCoverage,false,false,false,false,false,false,false,false));
     if(warmRoseShadowCoverage&&IdealWarmRoseShadowCoverage.accepts(stats))
      return IdealWarmRoseShadowCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,brightCelPaperCoverage,false,false,false,false,false,false,false,false,false));
     if(brightCelPaperCoverage&&IdealBrightCelPaperCoverage.accepts(stats))
      return IdealBrightCelPaperCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,silkLanternCoverage,false,false,false,false,false,false,false,false,false,false));
     if(silkLanternCoverage&&IdealSilkLanternCoverage.accepts(stats))
      return IdealSilkLanternCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,radiantAmberCoverage,false,false,false,false,false,false,false,false,false,false,false));
     if(radiantAmberCoverage&&IdealRadiantAmberCoverage.accepts(stats))
      return IdealRadiantAmberCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,watercolorPaperCoverage,false,false,false,false,false,false,false,false,false,false,false,false));
     if(watercolorPaperCoverage&&IdealWatercolorPaperCoverage.accepts(stats))
      return IdealWatercolorPaperCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,festiveRoseCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(festiveRoseCoverage&&IdealFestiveRoseCoverage.accepts(stats))
      return IdealFestiveRoseCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,cobaltTwilightCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(cobaltTwilightCoverage&&IdealCobaltTwilightCoverage.accepts(stats))
      return IdealCobaltTwilightCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,navyVioletCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(navyVioletCoverage&&IdealNavyVioletCoverage.accepts(stats))
      return IdealNavyVioletCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,nightGoldCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(nightGoldCoverage&&IdealNightGoldCoverage.accepts(stats))
      return IdealNightGoldCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,sunlitLandscapeCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(sunlitLandscapeCoverage&&IdealSunlitLandscapeCoverage.accepts(stats))
      return IdealSunlitLandscapeCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,brightWarmCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(brightWarmCoverage&&IdealBrightWarmCoverage.accepts(stats))
      return IdealBrightWarmCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,candleWarmCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(candleWarmCoverage&&IdealCandleWarmCoverage.accepts(stats))
      return IdealCandleWarmCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,goldenPaperCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(goldenPaperCoverage&&IdealGoldenPaperCoverage.accepts(stats))
      return IdealGoldenPaperCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,coolCityCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(coolCityCoverage&&IdealCoolCityCoverage.accepts(stats))
      return IdealCoolCityCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,luminousRosePaperCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(luminousRosePaperCoverage&&IdealLuminousRosePaperCoverage.accepts(stats))
      return IdealLuminousRosePaperCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,cyanMistCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(cyanMistCoverage&&IdealCyanMistCoverage.accepts(stats))
      return IdealCyanMistCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,creamAmberCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(creamAmberCoverage&&IdealCreamAmberCoverage.accepts(stats))
      return IdealCreamAmberCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,guardedGoldCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(guardedGoldCoverage&&IdealGuardedGoldCoverage.accepts(stats))
      return IdealGuardedGoldCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,mutedPaperCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(mutedPaperCoverage&&IdealMutedPaperCoverage.accepts(stats))
      return IdealMutedPaperCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,luminousBlueGradient,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(luminousBlueGradient&&IdealLuminousBlueGradient.accepts(stats))
      return IdealLuminousBlueGradient.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,meadowGoldCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(meadowGoldCoverage&&IdealMeadowGoldCoverage.accepts(stats))
      return IdealMeadowGoldCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,watercolorVioletGuard,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(watercolorVioletGuard&&IdealWatercolorVioletGuard.accepts(stats))
      return IdealWatercolorVioletGuard.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,auroraCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(auroraCoverage&&IdealAuroraCoverage.accepts(stats))
      return IdealAuroraCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,amberSimplexCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(amberSimplexCoverage&&IdealAmberSimplexCoverage.accepts(stats))
      return IdealAmberSimplexCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,springLightCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(springLightCoverage&&IdealSpringLightCoverage.accepts(stats))
      return IdealSpringLightCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,canopyCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(canopyCoverage&&IdealCanopyCoverage.accepts(stats))
      return IdealCanopyCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,cobaltAmberShadow,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(cobaltAmberShadow&&IdealCobaltAmberShadow.accepts(stats))
      return IdealCobaltAmberShadow.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,goldRoseCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(goldRoseCoverage&&IdealGoldRoseCoverage.accepts(stats))
      return IdealGoldRoseCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,deepBlueStructure,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(deepBlueStructure&&IdealDeepBlueStructure.accepts(stats))
      return IdealDeepBlueStructure.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,mixedGoldenDaylight,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(mixedGoldenDaylight&&IdealMixedGoldenDaylight.accepts(stats))
      return IdealMixedGoldenDaylight.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,blueRainCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(blueRainCoverage&&IdealBlueRainCoverage.accepts(stats))
      return IdealBlueRainCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,violetWarmLight,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(violetWarmLight&&IdealVioletWarmLight.accepts(stats))
      return IdealVioletWarmLight.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,amberCloudCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(amberCloudCoverage&&IdealAmberCloudCoverage.accepts(stats))
      return IdealAmberCloudCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,winterLightCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(winterLightCoverage&&IdealWinterLightCoverage.accepts(stats))
      return IdealWinterLightCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,warmMaterialBuffer,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(warmMaterialBuffer&&IdealWarmMaterialBuffer.accepts(stats))
      return IdealWarmMaterialBuffer.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,mixedGreenLight,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(mixedGreenLight&&IdealMixedGreenLight.accepts(stats))
      return IdealMixedGreenLight.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,coolVioletLight,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(coolVioletLight&&IdealCoolVioletLight.accepts(stats))
      return IdealCoolVioletLight.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,violetShadowField,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(violetShadowField&&IdealVioletShadowField.accepts(stats))
      return IdealVioletShadowField.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,blueShadowGradient,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(blueShadowGradient&&IdealBlueShadowGradient.accepts(stats))
      return IdealBlueShadowGradient.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,warmSimplexField,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(warmSimplexField&&IdealWarmSimplexField.accepts(stats))
      return IdealWarmSimplexField.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,coolNeutralField,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(coolNeutralField&&IdealCoolNeutralField.accepts(stats))
      return IdealCoolNeutralField.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,emberWarmTarget,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(emberWarmTarget&&IdealEmberWarmTarget.accepts(stats))
      return IdealEmberWarmTarget.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,tealMistCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(tealMistCoverage&&IdealTealMistCoverage.accepts(stats))
      return IdealTealMistCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,roseNeutralCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(roseNeutralCoverage&&IdealRoseNeutralCoverage.accepts(stats))
      return IdealRoseNeutralCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,lanternRadiance,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(lanternRadiance&&IdealLanternRadiance.accepts(stats))
      return IdealLanternRadiance.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,coolConvexCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(coolConvexCoverage&&IdealCoolConvexCoverage.accepts(stats))
      return IdealCoolConvexCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,greenWashCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(greenWashCoverage&&IdealGreenWashCoverage.accepts(stats))
      return IdealGreenWashCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,coolWatercolorCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(coolWatercolorCoverage&&IdealCoolWatercolorCoverage.accepts(stats))
      return IdealCoolWatercolorCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,brightCyanPeachCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(brightCyanPeachCoverage&&IdealBrightCyanPeachCoverage.accepts(stats))
      return IdealBrightCyanPeachCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,coolRainCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(coolRainCoverage&&IdealCoolRainCoverage.accepts(stats))
      return IdealCoolRainCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,pastelRegionCoverage,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(pastelRegionCoverage&&IdealPastelRegionCoverage.accepts(stats))
      return IdealPastelRegionCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,cobaltReflection,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(cobaltReflection&&IdealCobaltReflection.accepts(stats))
      return IdealCobaltReflection.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,watercolorGoldInk,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(watercolorGoldInk&&IdealWatercolorGoldInk.accepts(stats))
      return IdealWatercolorGoldInk.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,blueNightFloor,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(blueNightFloor&&IdealBlueNightFloor.accepts(stats))
      return IdealBlueNightFloor.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,warmPastelInk,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(warmPastelInk&&IdealWarmPastelInk.accepts(stats))
      return IdealWarmPastelInk.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,snowVioletTone,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(snowVioletTone&&IdealSnowVioletTone.accepts(stats))
      return IdealSnowVioletTone.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,daylightCoolBlend,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(daylightCoolBlend&&IdealDaylightCoolBlend.accepts(stats))
      return IdealDaylightCoolBlend.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,diffuseLight,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(diffuseLight&&IdealDiffuseLightCoverage.accepts(stats))
      return IdealDiffuseLightCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,graphicViolet,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(graphicViolet&&IdealGraphicVioletCoverage.accepts(stats))
      return IdealGraphicVioletCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,pastelPortrait,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(pastelPortrait&&IdealPastelPortraitCoverage.accepts(stats))
      return IdealPastelPortraitCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,roseWash,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(roseWash&&IdealRoseWashCoverage.accepts(stats))
      return IdealRoseWashCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,candleCel,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(candleCel&&IdealCandleCelCoverage.accepts(stats))
      return IdealCandleCelCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,mossShadow,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(mossShadow&&IdealMossShadowBudget.accepts(stats))
      return IdealMossShadowBudget.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,saturatedBlue,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(saturatedBlue&&IdealSaturatedBlueBudget.accepts(stats))
      return IdealSaturatedBlueBudget.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,lanternFloor,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(lanternFloor&&IdealLanternFloorCoverage.accepts(stats))
      return IdealLanternFloorCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,coolNight,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(coolNight&&IdealCoolNightCoverage.accepts(stats))
      return IdealCoolNightCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,warmBlueDay,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(warmBlueDay&&IdealWarmBlueDayCoverage.accepts(stats))
      return IdealWarmBlueDayCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,goldWash,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(goldWash&&IdealGoldWashCoverage.accepts(stats))
      return IdealGoldWashCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,paperField,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(paperField&&IdealPaperFieldCoverage.accepts(stats))
      return IdealPaperFieldCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,darkViolet,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(darkViolet&&IdealDarkVioletCoverage.accepts(stats))
      return IdealDarkVioletCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,festiveTeal,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(festiveTeal&&IdealFestiveTealCoverage.accepts(stats))
      return IdealFestiveTealCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,silverIce,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(silverIce&&IdealSilverIceCoverage.accepts(stats))
      return IdealSilverIceCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,lavender,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(lavender&&IdealLavenderCoverage.accepts(stats))
      return IdealLavenderCoverage.select(pixels,p->renderIdealTrials(p,panels,paper,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false));
     if(IdealVioletCoverage.accepts(stats))
      return IdealVioletCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealDaylightCoverage.accepts(stats))
      return IdealDaylightCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealNightFloor.accepts(stats))
      return IdealNightFloor.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealAutumnWashCoverage.accepts(stats))
      return IdealAutumnWashCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealMoonlitCoverage.accepts(stats))
      return IdealMoonlitCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealPalePaperCoverage.accepts(stats))
      return IdealPalePaperCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealVividDayCoverage.accepts(stats))
      return IdealVividDayCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealJadePortraitCoverage.accepts(stats))
      return IdealJadePortraitCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealCelestialBlueCoverage.accepts(stats))
      return IdealCelestialBlueCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealNeonShadowCoverage.accepts(stats))
      return IdealNeonShadowCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealWarmGoldCoverage.accepts(stats))
      return IdealWarmGoldCoverage.select(pixels,p->renderColor(p,panels,paper,false));
     if(IdealSaturatedSunsetCoverage.accepts(stats))
      return IdealSaturatedSunsetCoverage.select(pixels,p->renderColor(p,panels,paper,false));
    }
   }
   return renderColor(pixels,panels,paper,false);
  }
  boolean idealSofteningActive(Panel[] panels){
   return idealSoftening>0&&!pc&&!auto&&mode==SkipperHybrid.BALANCED
       &&calibration==SpectraLooks.slot(Skipper.IDEAL)&&selectedTable(panels)!=null;
  }
  private byte[] renderColor(int[] pixels,Panel[] panels,int[] paper,boolean skipGuardedTrial){
   return renderColor(pixels,panels,paper,skipGuardedTrial,false);
  }
  private byte[] renderColor(int[] pixels,Panel[] panels,int[] paper,boolean skipGuardedTrial,boolean skipOuterTrial){
   Panel map=renderingTable(panels);
   if(map!=null)map=map.prepareForRaster(pixels.length);
   if(pc){
    preparePC(pixels,panels);
    return Render.raster(pixels,5,strength,edge);
   }
   // Independent spectral Ideal routes retain full-strength diffusion.
   // Existing mixed-violet and cyan routes take precedence unchanged.
   if(map!=null&&map.spectraCoordinates()&&!auto&&mode==SkipperHybrid.BALANCED&&
       calibration==SpectraLooks.slot(Skipper.IDEAL)&&profile==Profile.ANIME&&tableBrightness==0&&strength>=70){
    int gridWidth=FrameTools.width(pixels);
    IdealSamples stats=skipGuardedTrial?null:IdealSamples.read(pixels,gridWidth,pixels.length/gridWidth);
    // The outer trials have disjoint source-chroma gates; on rejection
    // retain the complete previous guarded rendering path.
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealAmberArchitecture.accepts(stats)){
     return IdealAmberArchitecture.select(pixels,p->renderColor(p,panels,paper,false,true));
    }
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealVioletDuskLandscape.accepts(stats)){
     final Panel violetDuskMap=map;
     return IdealVioletDuskLandscape.select(pixels,p->renderColor(p,panels,paper,false,true),violetDuskMap);
    }
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealRainShadows.accepts(stats)){
     final Panel rainMap=map;
     return IdealRainShadows.select(pixels,p->renderColor(p,panels,paper,false,true),rainMap);
    }
    // Preserve previous outer route precedence even where the source gates overlap.
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealTwilightWater.accepts(stats)){
     final Panel twilightWaterMap=map;
     return IdealTwilightWater.select(pixels,p->renderColor(p,panels,paper,false,true),twilightWaterMap);
    }
    // High-key cool hues use a guarded six-pigment mixture trial.
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealPastelHue.accepts(stats)){
     return IdealPastelHueProof.select(pixels,p->renderColor(p,panels,paper,false,true));
    }
    // Mixed warm/cool illustrations can use the hue ray through both
    // neutral anchors. Preserve the complete prior route on rejection.
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealMixedInk.accepts(stats)){
     return IdealMixedInkProof.select(pixels,p->renderColor(p,panels,paper,false,true));
    }
    // Low-gold luminous rose/violet artwork uses a separate source
    // budget in the same physical mixture engine, after existing routes.
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealMixedInk.acceptsRose(stats)){
     return IdealMixedInkProof.selectRose(pixels,p->renderColor(p,panels,paper,false,true));
    }
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealMixedInk.acceptsFestivalBlue(stats)){
     return IdealMixedInkProof.selectFestivalBlue(pixels,p->renderColor(p,panels,paper,false,true));
    }
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealPaperWash.accepts(stats)){
     return IdealPaperWash.select(pixels,p->renderColor(p,panels,paper,false,true),IdealPaperWash.high(stats));
    }
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealMixedInk.acceptsIllustratedGold(stats)){
     return IdealMixedInkProof.selectIllustratedGold(pixels,p->renderColor(p,panels,paper,false,true));
    }
    // Warm sunsets and mixed dusk skies retain the previous routes if
    // the source-constrained pigment coverage cannot improve them.
    if(!skipGuardedTrial&&!skipOuterTrial&&IdealSunsetCoverage.accepts(stats)){
     return IdealSunsetCoverage.select(pixels,p->renderColor(p,panels,paper,false,true));
    }
    if(!skipGuardedTrial&&IdealPrismaticMaterial.acceptsIvory(stats)){
     final Panel ivoryMap=map;
     return IdealYellowFeedback.select(pixels,p->renderColor(p,panels,paper,true),p->IdealPrismaticMaterial.ivoryRaster(p,ivoryMap));
    }
    if(!skipGuardedTrial&&IdealTexturedDusk.accepts(stats)){
     final Panel duskMap=map;
     return IdealYellowFeedback.select(pixels,p->renderColor(p,panels,paper,true),p->IdealTexturedDusk.raster(p,duskMap));
    }
    if(!skipGuardedTrial&&IdealWarmDusk.accepts(stats)){
     final Panel warmMap=map;
     return IdealWarmDusk.select(pixels,p->renderColor(p,panels,paper,true),p->IdealWarmDusk.raster(p,warmMap));
    }
    if(!skipGuardedTrial&&IdealVividLandscape.accepts(stats)){
     final Panel vividMap=map;
     return IdealVividLandscape.select(pixels,p->renderColor(p,panels,paper,true),p->IdealVividLandscape.raster(p,vividMap));
    }
    if(!skipGuardedTrial&&IdealLuminousGlass.accepts(stats)){
     final Panel glassMap=map;
     return IdealLuminousGlass.select(pixels,p->renderColor(p,panels,paper,true),p->IdealLuminousGlass.raster(p,glassMap));
    }
    if(!skipGuardedTrial&&IdealSunlitEmber.accepts(stats)){
     final Panel sunlitMap=map;
     return IdealSunlitEmber.select(pixels,p->renderColor(p,panels,paper,true),p->IdealSunlitEmber.raster(p,sunlitMap));
    }
    int tailored=IdealTailoredNeutral.route(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels));
    if(tailored>0)return IdealTailoredNeutral.raster(pixels,map,tailored);
    if(IdealGoldenStone.accepts(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealGoldenStone.refined(pixels,map);
    int lanternGold=IdealLanternGold.route(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels));
    if(lanternGold>0)return IdealLanternGold.raster(pixels,map,lanternGold==2);
    if(IdealNocturne.accepts(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealNocturne.raster(pixels,map);
    if(IdealDiffuseWarm.accepts(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealDiffuseWarm.raster(pixels,map);
    if(IdealEmberMaterial.accepts(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealEmberMaterial.raster(pixels,map);
    if(IdealVioletPetals.accepts(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealVioletPetals.raster(pixels,map);
    if(IdealFestive.acceptsRoseGold(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealFestive.roseGoldRaster(pixels,map);
    if(IdealCoralPortrait.accepts(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealCoralPortrait.raster(pixels,map);
    int prismatic=IdealPrismaticMaterial.route(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels));
    if(prismatic>0)return IdealPrismaticMaterial.raster(pixels,map,prismatic);
    int nightRadiance=IdealNightRadiance.route(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels));
    if(nightRadiance>0)return IdealNightRadiance.raster(pixels,map,nightRadiance==2);
    int mint=IdealMintGrain.route(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels));
    if(mint>0)return IdealMintGrain.raster(pixels,map,mint);
    int softPortrait=IdealCoolKnit.softPortraitRoute(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels));
    if(softPortrait>0)return IdealCoolKnit.softPortraitRaster(pixels,map,softPortrait);
    int paleVivid=IdealHighKeyVivid.paleVividRoute(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels));
    if(paleVivid>0)return IdealCoolKnit.paleVividRaster(pixels,map,paleVivid);
    int lowKeyWarm=IdealLight.lowKeyWarmRoute(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels));
    if(lowKeyWarm>0)return IdealLight.lowKeyWarmRaster(pixels,map,lowKeyWarm);
    if(IdealLight.acceptsFestiveRedGreen(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealLight.festiveRedGreenRaster(pixels,map);
    if(IdealCyanMaterial.accepts(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealCyanMaterial.raster(pixels,map);
    if(IdealLight.acceptsMixedHighlight(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealLight.mixedHighlightRaster(pixels,map);
    if(IdealLight.acceptsBlueNightLights(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)))return IdealLight.blueNightLightsRaster(pixels,map);
    int watercolor=IdealWatercolorWash.route(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels));
    if(watercolor>0)return IdealWatercolorWash.raster(pixels,map,watercolor);
    return idealVioletSky>0?IdealVioletSky.raster(pixels,map,idealVioletSky):idealBlueSnow?IdealBlueSnow.raster(pixels,map,idealDaylightSky):idealAurora?IdealAurora.raster(pixels,map,idealDaylightSky>0?idealDaylightSky:idealScene>>>8):idealDaylightSky>0?IdealDaylightSky.raster(pixels,map,idealDaylightSky):idealAqua?IdealAqua.raster(pixels,map,idealScene>>>8):idealCloudSky?IdealCloudSky.raster(pixels,map,idealScene>>>8):idealScene>0?IdealTone.raster(pixels,map,idealScene,idealSaturatedBlue):idealNeonGlow?IdealNeonGlow.raster(pixels,map):idealGemPortrait?IdealGemPortrait.raster(pixels,map,idealFestivalNight):idealFirelight?IdealFirelight.raster(pixels,map):idealWarmWater?IdealWarmWater.raster(pixels,map):idealSunset>0?IdealSunset.refined(pixels,map,idealBaseLight,idealSunset,idealShadedFoliage):idealJade?IdealJade.raster(pixels,map,idealShadow):idealShadow==2&&!idealDeepNavyInk&&!idealSatinMidtone&&!idealWarmBeamInk&&!idealWarmFabricInk&&!idealWhiteGuard&&IdealLight.acceptsDimCoolMaterial(pixels,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels))?IdealLight.mixedDimRaster(pixels,map,FrameTools.width(pixels),pixels.length/FrameTools.width(pixels)):idealShadow>0?IdealShadow.raster(pixels,map,idealBaseLight,idealMixedContrast?5:idealShadow,idealWhiteGuard,idealCoolNightInk,idealDeepNavyInk,idealWarmBeamInk,idealWarmFabricInk,false,idealSatinMidtone,idealShadedFoliage,idealPaleFabric,idealFestivalNight):idealWarmWood?IdealWarmWood.raster(pixels,map,idealGold):idealFestive>0?IdealFestive.raster(pixels,map,idealGold,idealFestive,idealPastelFestive,idealRichFestiveGold,idealWarmViolet):idealSunlitLavender?IdealSunlitLavender.raster(pixels,map,idealGold,idealUniform):idealUniform?IdealUniform.raster(pixels,map,idealGold):idealAutumnLight?IdealAutumnLight.raster(pixels,map,idealGold,idealWarmViolet):idealAquaGold>0?IdealAquaGold.raster(pixels,map,idealAquaGold,idealGold):idealWarmToneInk&&idealGold>0?IdealWarmToneInk.raster(pixels,map,idealGold):idealGold>0?IdealGold.raster(pixels,map,idealBaseLight,idealGold):idealPaleViolet?IdealPaleViolet.raster(pixels,map):idealSpringCel?IdealSpringCel.raster(pixels,map):idealHighKeySilk?IdealHighKeySilk.raster(pixels,map):idealMist>0?IdealMist.raster(pixels,map,idealMist,idealBacklitBlue):idealMoonlight?IdealMoonlight.raster(pixels,map):idealRoseSnow?IdealRoseSnow.raster(pixels,map):idealPaperPortrait>0?IdealPaperPortrait.raster(pixels,map,idealPaperPortrait):idealCoolRim>0?IdealCoolRim.raster(pixels,map,idealCoolRim):idealWarmCoolCity?IdealWarmCoolCity.raster(pixels,map):idealVioletReflection?IdealVioletReflection.raster(pixels,map):idealNeutralWash?IdealNeutralWash.raster(pixels,map):idealCoolShadowInk?IdealCoolShadowInk.raster(pixels,map):idealLowCoolInk?IdealCoolShadowInk.raster(pixels,map,true):(idealNeutralPigment||idealExtendedNeutralPigment)?IdealNeutralPigment.raster(pixels,map,idealBrightNeutral):idealWhiteGuard?IdealShadow.raster(pixels,map,true,0,true):idealWarmToneInk?IdealWarmToneInk.raster(pixels,map,0):idealSunlitDay?IdealSunlitDay.raster(pixels,map):idealWaterShadowInk?IdealWaterShadowInk.raster(pixels,map):idealBrightMixed?IdealBrightMixed.raster(pixels,map,false,idealFestivalViolet,false):idealForestTexture?IdealShadow.raster(pixels,map,true,1,false,false,false,false,false,true,false,false,idealPaleFabric):idealCoolFabric?IdealBrightMixed.raster(pixels,map,true):idealBaseLight?(idealFestivalViolet?IdealBrightMixed.raster(pixels,map,false,true,true):idealBacklitBlue?IdealMist.raster(pixels,map,0,true):IdealLight.raster(pixels,map)):map.raster(pixels,100,0);
   }
   // Refined's experimental six-pigment coverage avoids opposing-ink feedback.
   if(calibration==SpectraLooks.slot(Skipper.REFINED)&&!auto&&mode==SkipperHybrid.BALANCED&&
       profile==Profile.ANIME&&tableBrightness==0&&strength>=70&&map!=null&&map==Skipper.refined())
    return RefinedCoverage.raster(pixels);
   // Only Automatic and the original Hybrid recipe keep the spectral
   // baseline. A user-selected method must reach its own renderer.
   if(map!=null&&(map.spectraCoordinates()||
       calibration==SpectraLooks.slot(Skipper.REFINED)&&profile!=Profile.MANGA)&&
       (auto||mode==SkipperHybrid.BALANCED))
    return map.raster(pixels,100,0);
   if(officialDither()){
    if(map!=null&&map.styles!=null){
     applyTable(pixels,map);
     map=map.forMappedTargets();
    }
    if(map==null)map=Panel.mappedTargets();
    return profile==Profile.MANGA?map.monoFloyd(pixels):map.raster(pixels,100,0);
   }
   if(wash())InkWash.filter(pixels,smoothing);
   Quality.adaptive(pixels,profile==Profile.MANGA?adaptiveSharp:Silk.detail(adaptiveSharp),sharpeningCutoff());
   // Smooth's camera RGB table carries its own six-ink selector and feedback.
   // Keep serpentine diffusion in that calibration instead of remapping to paper RGB.
   if(!auto&&mode==1&&strength>0&&profile!=Profile.MANGA&&map!=null&&
       calibration==SpectraLooks.slot(Skipper.SMOOTH))
    return map.raster(pixels,strength,edges());
   if(!auto&&map!=null&&map.spectraCoordinates()){
    // Native diffusion uses the actual spectral coordinates. Other
    // methods operate on a nominal RGB equivalent of calibrated ink
    // mixtures, never on the three affine channels as though they were RGB.
    if(strength==0||mode>=0&&mode<=3||mode==5)
     return SpectralManual.diffuse(pixels,map,mode,strength,edges());
    SpectralManual.nominal(pixels,map);
    map=null; // The selected colour table has already been applied.
    if(SkipperHybrid.valid(mode))
     return SkipperHybrid.raster(pixels,Panel.mappedTargets(),mode,strength,shadowCutoff);
   }
   if(strength==0){
    applyTable(pixels,map);
    return profile==Profile.MANGA?ScreenTone.raster(pixels,5,0,true):Render.raster(pixels,5,0,0,true);
   }
   if(!auto&&ExperimentalDither.valid(mode))
    return ExperimentalDither.raster(pixels,map,mode,strength,edges(),profile==Profile.MANGA,smartStrength);
   if(!auto&&SkipperHybrid.valid(mode)){
    if((calibration==SpectraLooks.slot(35)||calibration==SpectraLooks.slot(Skipper.ID))
        &&map!=null&&map.hasCameraInkCoordinates())
     return SkipperHybrid.raster(pixels,map,mode,strength,shadowCutoff,dualNeon,calibration==SpectraLooks.slot(Skipper.ID),diffusedLight,sageScene,profile==Profile.ANIME&&tableBrightness==0);
    // A saved look can outlive its imported LUT. Never assume another
    // table uses the same ink coordinates.
    applyTable(pixels,map);
    return PrintDither.raster(pixels,PrintDither.APPROX,strength,profile==Profile.MANGA);
   }
   if(auto&&map!=null&&map.styles!=null){
    applyTable(pixels,map);
    map=map.forMappedTargets();
   }
   if(!auto&&Serpentine.valid(mode)){
    applyTable(pixels,map);
    return Serpentine.raster(pixels,mode,strength,edges(),profile==Profile.MANGA);
   }
   if(!auto&&(mode==REGIONAL||mode==ORDERED||mode==GRADIENTS||mode==Silk.MODE)){
    Panel animeCamera=mode==REGIONAL&&profile==Profile.ANIME&&strength>=70
        &&(calibration==SpectraLooks.slot(35)||calibration==SpectraLooks.slot(Skipper.ID))
        &&map!=null&&map.hasCameraInkCoordinates()?map:null;
    if(animeCamera==null)applyTable(pixels,map);
    else RenderWorkers.ranges(pixels.length,pixels.length,(start,end)->{
     for(int i=start;i<end;i++){
      if((i&4095)==0)FrameTools.checkpoint(0);
      pixels[i]=animeCamera.smoothGreenMapped(pixels[i]);
     }
    });
    if(softEdges())Silk.soften(pixels,softness);
    if(mode==Silk.MODE)return Silk.render(pixels,strength,dampingOff?-1:edges(),profile==Profile.MANGA,smartStrength);
    if(mode==GRADIENTS)return Regional.gradients(pixels,strength,dampingOff?-1:edges(),profile==Profile.MANGA,smartStrength);
    return Regional.editor(pixels,this,map!=null&&!map.usesVerifiedGrid()&&calibration==SpectraLooks.STANDARD_PLUS,animeCamera);
   }
   // Automatic colour profiles transform internally. Manga needs calibrated
   // luminance before its monochrome screen, with no second lookup.
   if(auto&&profile==Profile.MANGA){
    applyTable(pixels,map);
    return Colour.raster(pixels,mode,strength,edges(),true);
   }
   if(auto&&map==null)map=Panel.mappedTargets();
   if(auto)
    return profile.raster(pixels,new Panel[]{map,null,null},map==null?0:6,true,strength,edges());
   applyTable(pixels,map);
   if(profile!=Profile.MANGA){
    if((mode>=0&&mode<=3)||mode==5)return Render.raster(pixels,mode,strength,edges(),true);
    if(mode==4)return Tetrahedral.raster(pixels,strength,true);
   }
   if(mode==Tetrahedral.MODE)return profile==Profile.MANGA?ScreenTone.raster(pixels,ScreenTone.BAYER,strength,true):Tetrahedral.raster(pixels,strength);
   if(geometric())return ScreenTone.raster(pixels,mode,strength,profile==Profile.MANGA,patternSize);
   if(PrintDither.valid(mode))return PrintDither.raster(pixels,mode,strength,profile==Profile.MANGA);
   if(pocket())return ExtraDither.pocket(pixels,strength);
   if(mode==ExtraDither.GRADIENT)return ExtraDither.gradient(pixels,strength,edges(),profile==Profile.MANGA);
   if(mode>=ExtraDither.LINES&&mode<=ExtraDither.TRUCHET)return ScreenTone.raster(pixels,mode,strength,profile==Profile.MANGA);
   if(pure())return new Pure(paper,strength,profile==Profile.MANGA).raster(pixels);
   if(mode==ScreenTone.DOT||mode==ScreenTone.BAYER||mode==5&&profile==Profile.MANGA)return ScreenTone.raster(pixels,mode,strength,profile==Profile.MANGA);
   if(sierra())return Paper.raster(pixels,this,InkModel.relative(paper));
   int manual=mode>=0&&(mode<6||mode==Colour.LAB)?mode:0;
   return profile.raster(pixels,new Panel[3],manual,false,strength,edges());
  }
  Profile profile=Profile.STANDARD;
  boolean lightCurve;int wr,wg,wb;
  boolean auto=true;int[] bands=new int[8];
  int edges(){return profile==Profile.PEOPLE?portraitEdge:profile==Profile.NATURE?landscapeEdge:profile==Profile.ANIME?cartoonEdge:edge;}
  void setEdges(int n){
   if(profile==Profile.PEOPLE)portraitEdge=n;
   else if(profile==Profile.NATURE)landscapeEdge=n;
   else if(profile==Profile.ANIME)cartoonEdge=n;
   else edge=n;
  }
  int filter,mode,sat=115,contrast=100,bright,strength=100,block=4;
  boolean pc,lanczos=true;int portraitEdge=42,landscapeEdge=72,cartoonEdge=90,sharp=65,clarity=20,edge=70;
 static String encodeLook(Look s){
  int[] values={s.profile.ordinal(),s.auto?1:0,s.mode,s.pc?1:0,s.filter,s.sat,s.bright,s.contrast,
   s.sharp,s.clarity,s.strength,s.block,s.lanczos?1:0,s.edge,s.portraitEdge,s.landscapeEdge,s.cartoonEdge,
   s.lightCurve?1:0,s.wr,s.wg,s.wb};
  StringBuilder out=new StringBuilder();
  for(int i:values)out.append(i).append(',');
  for(int v:s.bands)out.append(v).append(',');
  out.append(s.calibration>0?100+s.calibration:s.calibration).append(',');
  if(s.idealSoftening!=0||s.softness!=35||s.adaptiveSharp!=0||s.smoothing!=InkWash.DEFAULT||s.patternSize!=16||s.texture!=0||s.ev!=0||s.curve!=0||s.range!=0||s.protect)
   out.append(s.ev).append(',').append(s.curve).append(',').append(s.range).append(',').append(s.protect?1:0).append(',');
  if(s.idealSoftening!=0||s.softness!=35||s.adaptiveSharp!=0||s.smoothing!=InkWash.DEFAULT||s.patternSize!=16||s.texture!=0)out.append(s.texture).append(',').append(s.textureAmount).append(',');
  if(s.idealSoftening!=0||s.softness!=35||s.adaptiveSharp!=0||s.smoothing!=InkWash.DEFAULT||s.patternSize!=16)out.append(s.patternSize).append(',');
  if(s.idealSoftening!=0||s.softness!=35||s.adaptiveSharp!=0||s.smoothing!=InkWash.DEFAULT)out.append(s.smoothing).append(',');
  // Field count 39 belongs to legacy projects. Tag the extended format.
  if(s.idealSoftening!=0||s.softness!=35||s.adaptiveSharp!=0)out.append(s.adaptiveSharp).append(",1,");
  if(s.idealSoftening!=0||s.softness!=35)out.append(s.softness).append(',');
  if(s.idealSoftening!=0)out.append(s.idealSoftening).append(',');
  return out.toString();
 }
 static void restore(Look s,String data,Panel[] profiles){
  if(data==null)return;
  String[] fields=data.split(",");
  if(fields.length!=21&&fields.length!=29&&fields.length!=30&&fields.length!=34&&fields.length!=37&&fields.length!=36&&fields.length!=38&&fields.length!=39&&fields.length!=40&&fields.length!=41&&fields.length!=42)return;
  s.basic();
  s.softness=35;s.idealSoftening=0;s.adaptiveSharp=0;s.smoothing=InkWash.DEFAULT;s.patternSize=16;s.texture=0;s.textureAmount=55;
  if(fields.length==42)s.idealSoftening=Math.max(0,Math.min(100,Integer.parseInt(fields[41])));
  if(fields.length>=41)s.softness=Math.max(0,Math.min(100,Integer.parseInt(fields[40])));
  if(fields.length>=40)s.adaptiveSharp=Math.max(0,Math.min(100,Integer.parseInt(fields[38])));
  if(fields.length>=40||fields.length==38)s.smoothing=Math.max(0,Math.min(100,Integer.parseInt(fields[37])));
  if(fields.length==37||fields.length==38||fields.length>=40)s.patternSize=Math.max(4,Math.min(32,Integer.parseInt(fields[36])));
  if(fields.length==36||fields.length==37||fields.length==38||fields.length>=40){
   int id=Integer.parseInt(fields[34]);
   if(id>0&&id<Texture.names.length){
    s.texture=id;s.textureAmount=Math.max(0,Math.min(100,Integer.parseInt(fields[35])));
   }
  }
  if(fields.length>=34){
   s.ev=Integer.parseInt(fields[30]);s.curve=Integer.parseInt(fields[31]);s.range=Integer.parseInt(fields[32]);s.protect=fields[33].equals("1");
  }
  int[] v=new int[21];for(int i=0;i<v.length;i++)v[i]=Integer.parseInt(fields[i]);
  for(int i=0;i<8;i++)s.bands[i]=fields.length>=29?Integer.parseInt(fields[21+i]):0;
  s.profile=Profile.values()[v[0]];s.auto=v[1]!=0;s.mode=v[2];s.pc=v[3]!=0;s.filter=v[4];s.sat=v[5];
  s.bright=v[6];s.contrast=v[7];s.sharp=v[8];s.clarity=v[9];s.strength=v[10];s.block=v[11];
  s.lanczos=v[12]!=0;s.edge=v[13];s.portraitEdge=v[14];s.landscapeEdge=v[15];s.cartoonEdge=v[16];
  s.lightCurve=v[17]!=0;s.wr=v[18];s.wg=v[19];s.wb=v[20];
  boolean legacyPanel=s.mode>=6&&s.mode<=8;
  s.calibration=fields.length>=30?Integer.parseInt(fields[29]):legacyPanel?s.mode-6:s.auto?0:-1;
  if(legacyPanel){s.calibration=s.mode-6;s.auto=true;}
  // Classic Studio saves new styles above the retired 0..14 range.
  if(s.calibration>=100)s.calibration-=100;
  else if(s.calibration>0&&s.calibration<15&&profiles.length==SpectraLooks.names.length)s.calibration=0;
  if(s.calibration>=profiles.length)s.calibration=0;
  if(s.calibration<0)s.calibration=-1;
  else if(profiles[s.calibration]==null)s.calibration=profiles[0]==null?-1:0;
  if(s.tablesOff)s.calibration=-1;
  if(s.mode==BASE)s.auto=true;
  else if(s.mode==16)frameDefault(s,profiles[0]!=null);
  else if(s.auto||s.mode==10||s.mode==14){s.auto=true;s.mode=0;}
 }
}
