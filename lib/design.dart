part of 'main.dart';

const _inset=16.0;
const _gap=8.0;
const _target=48.0;
const _cardRadius=BorderRadius.all(Radius.circular(16));
const accent=Color(0xffd5b7fb);
const _proLightAccent=Color(0xff16675f);
const _proDarkAccent=Color(0xff76d3c3);
// Like appearance, this is presentation state only. The Studio publishes
// whether the current screen is actually editing in Pro mode, not just the
// persisted preference (which must not recolour Home or Send).
final _proEditorActive=ValueNotifier<bool>(false);
_StudioState? _accentOwner;
const _appearances=['Dark','Light','OLED'];
final appearance=ValueNotifier<String>('Dark');
bool _androidQuiet=false;
TextDirection? _androidControlDirection;
// Row direction places the trailing command without overriding child text.
TextDirection? androidActionDirection(Map? prefs)=>
    prefs?['androidLeft']==true?TextDirection.rtl:
    prefs?['androidRight']==true?TextDirection.ltr:null;
Color? _androidDarkInk,_androidLightInk;
void _studioHaptic({bool impact=false}){
  if(!_desktop&&_androidQuiet)return;
  if(impact){HapticFeedback.mediumImpact();}else{HapticFeedback.selectionClick();}
}
Color _androidSelection(Color ink, bool dark, bool oled)=>Color.alphaBlend(
    ink.withAlpha(dark?26:20),dark?(oled?Colors.black:const Color(0xff222225)):Colors.white);

Color? androidReadableAccent(Color? ink,Brightness brightness){
  if(ink==null||ink.alpha!=255)return null;
  final dark=brightness==Brightness.dark;
  final flatOverlay=_oled||highContrast;
  final luminance=ink.computeLuminance()+.05;
  for(final background in [
    dark?Colors.black:Colors.white,
    dark?const Color(0xff222225):const Color(0xfff5f5f7),
    dark?const Color(0xff313136):const Color(0xffeeeef2),
    _androidSelection(ink,dark,false),
  ]){
    final base=background.computeLuminance()+.05;
    if((dark?luminance/base:base/luminance)<4.5)return null;
  }
  return ink;
}
void _readAppearance(Map? prefs){
  if(!_desktop){
    _androidQuiet=prefs?['androidQuiet']==true;
    _androidControlDirection=androidActionDirection(prefs);
    Color? ink(String key){
      final raw=prefs?[key];
      return prefs?['androidDynamic']==true&&raw is int?Color(raw):null;
    }
    _androidLightInk=androidReadableAccent(ink('androidAccentLight'),Brightness.light);
    _androidDarkInk=androidReadableAccent(ink('androidAccentDark'),Brightness.dark);
  }
  final name=prefs?['appearance'];
  appearance.value=(!_desktop&&name=='System'||_appearances.contains(name))?name as String:'Dark';
}
bool get _light=>_effectiveBrightness==Brightness.light;
bool get _oled=>!_fluentDesktop&&appearance.value=='OLED';
Color get _regularAccentInk=>(!_desktop&&!highContrast?(_light?_androidLightInk:_androidDarkInk):null)??_fallbackInk;
Color get _fallbackInk=>_fluentDesktop?_fluentAccent(_effectiveBrightness):_light?const Color(0xff63329e):accent;
Color get _accentInk=>_proEditorActive.value
    ?(_light?_proLightAccent:_proDarkAccent):_regularAccentInk;
Color get _onAccent=>_light?Colors.white:Colors.black;
Color get surface=>_fluentDesktop&&!highContrast?(_light?const Color(0xfff9f9f9):const Color(0xff202020)):_light?Colors.white:_oled||highContrast?Colors.black:const Color(0xff222225);
Color get _androidArtworkMat=>highContrast?(_light?Colors.white:Colors.black):
    _oled?Colors.black:_light?const Color(0xffe8e8e8):const Color(0xff242424);
Color get _canvas=>_fluentDesktop&&!highContrast?(_light?const Color(0xfff3f3f3):const Color(0xff161616)):_light?const Color(0xfff5f5f7):_oled||highContrast?Colors.black:const Color(0xff101012);
Color get _interactive=>_fluentDesktop&&!highContrast?(_light?const Color(0xffe9e9e9):const Color(0xff323232)):_light?const Color(0xffeeeef2):_oled?const Color(0xff111014):const Color(0xff313136);
Color get _primaryText=>_light?const Color(0xff1d1924):const Color(0xfffaf9ff);
Color get _secondaryText=>highContrast?_primaryText:_light?const Color(0xff51485e):const Color(0xffc1bbcd);
Color get _regularWash=>!_desktop&&!highContrast&&(_light?_androidLightInk:_androidDarkInk)!=null?
    _androidSelection(_regularAccentInk,!_light,_oled):_fluentDesktop?Color.alphaBlend(_regularAccentInk.withAlpha(38),surface):_light?const Color(0xffe5d5ff):_oled?const Color(0xff231832):const Color(0xff403253);
Color get _lilacWash=>_proEditorActive.value
    ?(_light?const Color(0xffd2eee7):_oled?const Color(0xff122e2a):const Color(0xff203e3a)):_regularWash;
Color get _regularHairline=>highContrast?_primaryText:_light?const Color(0x30313136):_oled?const Color(0x55ceadff):const Color(0x33ffffff);
Color get _hairline=>_oled&&!highContrast&&_proEditorActive.value?const Color(0x5576d3c3):_regularHairline;
const _sheetShape=RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(26)));
const _panelRadius=BorderRadius.all(Radius.circular(20));

ThemeData studioTheme(Brightness brightness,{bool proEditor=false}){

  final dark=brightness==Brightness.dark;
  final iconSize=_desktop?23.0:24.0;
  final dynamicInk=_desktop||highContrast||proEditor?null:
      dark?_androidDarkInk:_androidLightInk;
  final primary=dynamicInk??(proEditor?(dark?_proDarkAccent:_proLightAccent)
      :_fluentDesktop?_fluentAccent(brightness):dark?accent:const Color(0xff6436a1));
  final base=ColorScheme.fromSeed(seedColor:_fluentDesktop?_fluentAccent(brightness):(dynamicInk??accent),brightness:brightness);
  final proColors=proEditor?ColorScheme.fromSeed(seedColor:_proLightAccent,brightness:brightness):base;
  final colors=base.copyWith(
    // Preserve the existing neutral surfaces; only interactive roles change.
    primaryContainer:proColors.primaryContainer,onPrimaryContainer:proColors.onPrimaryContainer,
    secondary:proColors.secondary,onSecondary:proColors.onSecondary,
    secondaryContainer:proColors.secondaryContainer,onSecondaryContainer:proColors.onSecondaryContainer,
    tertiary:proColors.tertiary,onTertiary:proColors.onTertiary,
    tertiaryContainer:proColors.tertiaryContainer,onTertiaryContainer:proColors.onTertiaryContainer,
    surfaceTint: _oled?Colors.transparent:proColors.surfaceTint,
    onPrimary:dark?Colors.black:Colors.white,
    primary:primary,
    surface:_fluentDesktop?surface:dark?surface:Colors.white,
    surfaceContainer: _oled?Colors.black:null,
    surfaceContainerLow: _oled?Colors.black:null,
    surfaceContainerHigh: _oled?_interactive:null,
    onSurface:dark?_primaryText:const Color(0xff18171c),
    onSurfaceVariant:highContrast?(dark?Colors.white:Colors.black):dark?_secondaryText:const Color(0xff45414e));
  final family=_fluentDesktop?_windowsFont:null;
  final fallback=_fluentDesktop?_fontFallback:null;
  final shared=ThemeData(useMaterial3:true,colorScheme:colors,fontFamily:family,fontFamilyFallback:fallback,
    hoverColor:_desktop?colors.primary.withOpacity(highContrast ? 0.24 : 0.10):null,
    focusColor:_desktop?colors.primary.withOpacity(highContrast ? 0.32 : 0.18):null,
    iconTheme:IconThemeData(size:iconSize,color:colors.onSurface),
    primaryIconTheme:IconThemeData(size:iconSize,color:colors.primary),
    materialTapTargetSize:MaterialTapTargetSize.padded,
    splashFactory:InkRipple.splashFactory,
    progressIndicatorTheme:ProgressIndicatorThemeData(color:colors.primary,
      linearTrackColor:colors.primary.withAlpha(36),linearMinHeight:4),
    segmentedButtonTheme:_desktop?null:SegmentedButtonThemeData(
      style:SegmentedButton.styleFrom(minimumSize:const Size(_target,_target),
        tapTargetSize:MaterialTapTargetSize.padded,
        selectedBackgroundColor:colors.primaryContainer,
        selectedForegroundColor:colors.onPrimaryContainer)),
    sliderTheme:SliderThemeData(
      trackHeight:_desktop?null:4,
      overlayShape:_desktop?null:const RoundSliderOverlayShape(overlayRadius:_target/2),
      thumbColor:colors.primary,activeTrackColor:colors.primary,
      inactiveTrackColor:colors.primary.withAlpha(60),overlayColor:colors.primary.withAlpha(32)),
    iconButtonTheme:IconButtonThemeData(style:IconButton.styleFrom(
      minimumSize:const Size.square(_target),padding:const EdgeInsets.all(_gap))),
    outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(
      minimumSize:Size(_desktop?0:_target,_target),
      textStyle:_desktop?null:const TextStyle(fontSize:16,fontWeight:FontWeight.w600),shape:const StadiumBorder())),
    dialogTheme:_desktop?DialogTheme(
      backgroundColor:colors.surface,surfaceTintColor:Colors.transparent,elevation:8,
      shape:RoundedRectangleBorder(borderRadius:_desktopPanelRadius,
        side:BorderSide(color:highContrast?colors.onSurface:colors.outlineVariant)),
      titleTextStyle:TextStyle(fontFamily:family,fontFamilyFallback:fallback,
        fontSize:19,height:1.25,fontWeight:FontWeight.w600,color:colors.onSurface),
      actionsPadding:const EdgeInsets.fromLTRB(16,4,16,16)):
      DialogTheme(backgroundColor:colors.surface,surfaceTintColor:Colors.transparent,
        elevation:flatOverlay?0:6,shadowColor:Colors.black38,
        titleTextStyle:TextStyle(fontSize:21,height:1.22,fontWeight:FontWeight.w600,
          color:colors.onSurface),
        contentTextStyle:TextStyle(fontSize:16,height:1.3,color:colors.onSurface),
        shape:RoundedRectangleBorder(borderRadius:_panelRadius,
          side:flatOverlay?BorderSide(color:_hairline):BorderSide.none)),
    popupMenuTheme:const PopupMenuThemeData(shape:RoundedRectangleBorder(borderRadius:_cardRadius)),
    dividerTheme:const DividerThemeData(space:_inset,thickness:1),
    textTheme:TextTheme(
      headlineSmall:TextStyle(fontSize:26,height:1.18,letterSpacing:-.55,fontWeight:FontWeight.w700,color:colors.onSurface),
      titleLarge:TextStyle(fontSize:21,height:1.22,letterSpacing:-.3,fontWeight:FontWeight.w600,color:colors.onSurface),
      titleSmall:TextStyle(fontSize:15,height:1.28,fontWeight:FontWeight.w600,color:colors.onSurface),
      bodySmall:TextStyle(fontSize:14,height:1.35,color:colors.onSurfaceVariant),
      labelMedium:TextStyle(fontSize:14,height:1.24,fontWeight:FontWeight.w500,color:colors.onSurfaceVariant),
      titleMedium:TextStyle(fontSize:17,height:1.22,fontWeight:FontWeight.w600,color:colors.onSurface),
      bodyLarge:TextStyle(fontSize:16,height:1.3,color:colors.onSurface),
      bodyMedium:TextStyle(fontSize:_desktop?15:16,height:1.3,color:_desktop?colors.onSurfaceVariant:colors.onSurface),
      labelLarge:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
    textButtonTheme:TextButtonThemeData(style:TextButton.styleFrom(animationDuration:const Duration(milliseconds:_Motion.instant),
      minimumSize:const Size.square(_target),textStyle:TextStyle(fontFamily:family,fontFamilyFallback:fallback,fontSize:16,fontWeight:FontWeight.w600))),
    scaffoldBackgroundColor:_fluentDesktop?_canvas:dark?_canvas:highContrast?Colors.white:const Color(0xfff5f5f7),
    appBarTheme:AppBarTheme(systemOverlayStyle:(dark?SystemUiOverlayStyle.light:SystemUiOverlayStyle.dark).copyWith(
      statusBarColor:Colors.transparent,systemNavigationBarColor:colors.surface),
      titleTextStyle:TextStyle(fontFamily:family,fontFamilyFallback:fallback,fontSize:20,letterSpacing:-.45,
        fontWeight:FontWeight.w600,color:colors.onSurface),
      iconTheme:IconThemeData(color:colors.onSurface,size:iconSize),
      backgroundColor:Colors.transparent,surfaceTintColor:Colors.transparent,
      centerTitle:true,elevation:0,scrolledUnderElevation:0),
    listTileTheme:ListTileThemeData(contentPadding:const EdgeInsets.symmetric(horizontal:_inset),
      horizontalTitleGap:_desktop?12:_gap,minLeadingWidth:24,minVerticalPadding:highContrast?16:8,iconColor:colors.primary,
      titleTextStyle:TextStyle(fontFamily:family,fontFamilyFallback:fallback,fontSize:16,fontWeight:FontWeight.w500,color:colors.onSurface),
      subtitleTextStyle:TextStyle(fontFamily:family,fontFamilyFallback:fallback,fontSize:14,height:1.3,color:colors.onSurfaceVariant),shape:const RoundedRectangleBorder(borderRadius:_panelRadius)),
    bottomSheetTheme:BottomSheetThemeData(shape:_sheetShape,clipBehavior:Clip.antiAlias,
      showDragHandle:true,dragHandleSize:const Size(42,5),dragHandleColor:colors.onSurfaceVariant,
      backgroundColor:colors.surface,modalBackgroundColor:colors.surface,
      surfaceTintColor:Colors.transparent,elevation:0,modalElevation:0),
    snackBarTheme:const SnackBarThemeData(behavior:SnackBarBehavior.floating,
      shape:RoundedRectangleBorder(borderRadius:_panelRadius)),
    filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(animationDuration:const Duration(milliseconds:_Motion.instant),
      minimumSize:Size(_desktop?0:_target,52),shape:const StadiumBorder(),
      textStyle:TextStyle(fontFamily:family,fontFamilyFallback:fallback,fontSize:16,fontWeight:FontWeight.w600))));
  if(_desktop)return _desktopTheme(shared);
  WidgetStateProperty<Color?> selectedInk(Color color)=>
      WidgetStateProperty.resolveWith<Color?>((states)=>
        states.contains(WidgetState.selected)&&!states.contains(WidgetState.disabled)?color:null);
  const outline=OutlineInputBorder(borderRadius:_cardRadius);
  return shared.copyWith(
    cardTheme:shared.cardTheme.copyWith(elevation:0,color:colors.surface,
      shape:const RoundedRectangleBorder(borderRadius:_cardRadius)),
    switchTheme:SwitchThemeData(trackColor:selectedInk(colors.primary),
      thumbColor:selectedInk(colors.onPrimary)),
    checkboxTheme:CheckboxThemeData(fillColor:selectedInk(colors.primary),
      checkColor:selectedInk(colors.onPrimary)),
    dropdownMenuTheme:shared.dropdownMenuTheme.copyWith(
      inputDecorationTheme:shared.inputDecorationTheme.copyWith(
        border:outline,focusedBorder:outline.copyWith(
          borderSide:BorderSide(color:colors.primary,width:2)))),
    dividerTheme:shared.dividerTheme.copyWith(color:highContrast?colors.onSurface:null),
    popupMenuTheme:shared.popupMenuTheme.copyWith(color:colors.surface,
      elevation:flatOverlay?0:3,shadowColor:Colors.black38,
      shape:RoundedRectangleBorder(borderRadius:_cardRadius,
        side:flatOverlay?BorderSide(color:_hairline):BorderSide.none),
      surfaceTintColor:Colors.transparent),
  );
}

ThemeData androidCommandFeedback(ThemeData theme,{required bool animate,required bool quiet}){
  ButtonStyle feedback(ButtonStyle? base)=>(base??const ButtonStyle()).copyWith(
    enableFeedback:!quiet,
    animationDuration:animate?const Duration(milliseconds:_Motion.instant):Duration.zero,
    splashFactory:animate?theme.splashFactory:NoSplash.splashFactory);
  return theme.copyWith(
    filledButtonTheme:FilledButtonThemeData(style:feedback(theme.filledButtonTheme.style)),
    outlinedButtonTheme:OutlinedButtonThemeData(style:feedback(theme.outlinedButtonTheme.style)),
    textButtonTheme:TextButtonThemeData(style:feedback(theme.textButtonTheme.style)),
    iconButtonTheme:IconButtonThemeData(style:feedback(theme.iconButtonTheme.style)),
  );
}

// Guides are an overlay only, never part of the rendered image.
class _CompositionGrid extends CustomPainter {
  const _CompositionGrid();
  @override void paint(Canvas canvas,Size size){
    final shadow=Paint()..color=Colors.black54..strokeWidth=2;
    final line=Paint()..color=Colors.white70..strokeWidth=1;
    for(final t in [1/3,2/3]){
      for(final paint in [shadow,line]){
        canvas.drawLine(Offset(size.width*t,0),Offset(size.width*t,size.height),paint);
        canvas.drawLine(Offset(0,size.height*t),Offset(size.width,size.height*t),paint);
      }
    }
  }
  @override bool shouldRepaint(covariant _CompositionGrid oldDelegate)=>false;
}
