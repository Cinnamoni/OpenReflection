// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Device-local visual preferences. The Android appearance key stays portable.
class DesktopVisualSettings {
  static const styles=['Shared','Fluent Light','Fluent Dark','Fluent System'];
  static const densities=['Comfortable','Compact'];
  final String style,density;
  final bool systemAccent,mica;
  const DesktopVisualSettings({this.style='Shared',this.density='Comfortable',this.systemAccent=false,this.mica=false});
  factory DesktopVisualSettings.fromJson(Object? raw){
    final map=raw is Map?raw:const {};
    return DesktopVisualSettings(
      style:styles.contains(map['style'])?map['style'] as String:'Shared',
      density:densities.contains(map['density'])?map['density'] as String:'Comfortable',
      mica:map['mica']==true,systemAccent:map['systemAccent']==true);
  }
  Map<String,Object> toJson()=>{'style':style,'density':density,'systemAccent':systemAccent,'mica':mica};
  bool get fluent=>style!='Shared';
  Brightness brightness(Brightness inherited,Brightness system)=>style=='Fluent Light'?Brightness.light:
    style=='Fluent Dark'?Brightness.dark:style=='Fluent System'?system:inherited;
  DesktopVisualSettings copyWith({String? style,String? density,bool? mica,bool? systemAccent})=>DesktopVisualSettings(
    mica:mica??this.mica,style:style??this.style,density:density??this.density,systemAccent:systemAccent??this.systemAccent);
}

DesktopVisualSettings _desktopVisual=const DesktopVisualSettings();
final _desktopVisualRevision=ValueNotifier<int>(0);
Color? _windowsSystemAccent;
String _windowsFont='Segoe UI';
bool _micaApplied=false;
const _fontFallback=['Segoe UI','Segoe UI Emoji','Segoe UI Symbol'];

int _windowsAppearanceRequest=0;
Brightness _windowsBrightness=Brightness.dark;
bool get _fluentDesktop=>_desktop&&_desktopVisual.fluent;
Brightness get _effectiveBrightness=>_desktop?_desktopVisual.brightness(
  appearance.value=='Light'?Brightness.light:Brightness.dark,_windowsBrightness):
  appearance.value=='System'?WidgetsBinding.instance.platformDispatcher.platformBrightness:
  appearance.value=='Light'?Brightness.light:Brightness.dark;

Color desktopAccessibleAccent(Color input,Brightness brightness){
  // Match the shared black-on-dark / white-on-light button text contract.
  final light=brightness==Brightness.light;
  final text=light?Colors.white:Colors.black;
  double contrast(Color c){
    final a=c.computeLuminance(),b=text.computeLuminance();
    return (math.max(a,b)+.05)/(math.min(a,b)+.05);
  }
  var color=input.withAlpha(255);
  for(var i=0;i<20&&contrast(color)<4.5;i++){
    color=Color.lerp(color,light?Colors.black:Colors.white,.12)!;
  }
  return color;
}

Color _fluentAccent(Brightness brightness){
  final fallback=brightness==Brightness.light?const Color(0xff005fb8):const Color(0xff60cdff);
  return desktopAccessibleAccent(_desktopVisual.systemAccent?_windowsSystemAccent??fallback:fallback,brightness);
}

void _setDesktopVisual(DesktopVisualSettings next){
  if(mapEquals(_desktopVisual.toJson(),next.toJson()))return;
  _desktopVisual=next;
  _desktopVisualRevision.value++;
}

Future<void> _refreshWindowsSystemAppearance()async{
  if(!_desktop)return;
  final request=++_windowsAppearanceRequest,owner=_accentOwner;
  final brightness=WidgetsBinding.instance.platformDispatcher.platformBrightness;
  var font='Segoe UI';
  final mica=_desktopVisual.fluent&&_desktopVisual.mica;
  // Send the request before awaiting any other native replies. FIFO channel
  // ordering ensures that a newer opt-out always wins on the window too.
  if(_desktopVisual.fluent||_micaApplied){
    _micaApplied=mica;
    try{
      final dark=_desktopVisual.brightness(brightness,brightness)==Brightness.dark;
      final reply=await WindowsFileActions.picker.invokeMapMethod<String,Object?>(
        'windowAppearance',{'mica':mica,'dark':dark});
      if(reply?['variable']==true)font='Segoe UI Variable';
      if(request==_windowsAppearanceRequest)_micaApplied=mica&&reply?['mica']==true;
    }catch(_){/* Older runner uses native chrome and Segoe UI. */}
    if(request!=_windowsAppearanceRequest||!identical(owner,_accentOwner)||!_desktop)return;
  }
  Color? accent;
  if(_desktopVisual.fluent&&_desktopVisual.systemAccent){
    try{
      final value=await WindowsFileActions.picker.invokeMethod<int>('systemAccent');
      if(value!=null&&value>=0&&value<=0xffffffff)accent=Color(value).withAlpha(255);
    }catch(_){/* Older runner or system API unavailable: use the Fluent default. */}
  }
  // Native notifications, resume, brightness changes and settings can
  // overlap. Only the newest request may publish the current appearance.
  // A replaced Studio must not overwrite the active window's theme.
  if(request!=_windowsAppearanceRequest||!identical(owner,_accentOwner)||!_desktop)return;
  if(_windowsFont!=font||_windowsBrightness!=brightness||_windowsSystemAccent!=accent){
    _windowsFont=font;_windowsBrightness=brightness;_windowsSystemAccent=accent;
    _desktopVisualRevision.value++;
  }
}

Future<void> _restoreDesktopVisual()async{
  final owner=_accentOwner;
  var next=const DesktopVisualSettings();
  try{
    final raw=await bridge.invokeMethod<String>('desktopVisual');
    if(raw!=null)next=DesktopVisualSettings.fromJson(jsonDecode(raw));
  }catch(_){/* Invalid or missing local settings: use defaults. */}
  if(!identical(owner,_accentOwner)||!_desktop)return;
  _setDesktopVisual(next);
  await _refreshWindowsSystemAppearance();
}


/// Bound only Flutter's evictable decoded-image cache. Live images, Java
/// rendering, exact proofs, workspace data and Android behaviour stay intact.
const desktopCacheBudgets=[16,32,64,128,256,512,1024,2048,4096];
const desktopDiskBudgets=[0,8,32,64,128];
const _desktopDefaultMemoryMiB=512;
String _diskLabel(int gib)=>gib==0?tr('Off'):'$gib GiB';
int desktopCacheBudget(Object? value)=>value is int&&desktopCacheBudgets.contains(value)?value:32;
int get _desktopCacheMiB=>desktopCacheBudget(PaintingBinding.instance.imageCache.maximumSizeBytes~/1048576);
void _applyDesktopCacheBudget(Object? value){
  if(!_desktop)return;
  PaintingBinding.instance.imageCache.maximumSizeBytes=desktopCacheBudget(value)*1048576;
}
Future<void> _restoreDesktopCacheBudget()async{
  final owner=_accentOwner;
  Object? value;
  try{value=await bridge.invokeMethod<int>('desktopCacheMiB');}catch(_){/* Legacy host: default. */}
  if(identical(owner,_accentOwner))_applyDesktopCacheBudget(value??_desktopDefaultMemoryMiB);
}

// Windows geometry is independent of the palette. See UIPRINCICPLES.
abstract final class _WinSpace {
  static const micro=4.0, related=_gap, panel=12.0, group=_inset, section=24.0;
  static const command=38.0, toolbar=_target, icon=20.0;
  static const rail=EdgeInsets.symmetric(horizontal:related);
  static const panelInsets=EdgeInsets.all(panel);
  static const pageInsets=EdgeInsets.all(group);
  static const gutter=related;
  static const editorButton=Size(36,32);
  static const editorIcon=18.0, statusButton=34.0;
  // The numeric row starts after the 8 px dot and its 4 px gap.
  static const inspectorLabel=EdgeInsetsDirectional.only(start:related+panel,end:related);
  static double commandHeight(BuildContext context)=>
    command+Theme.of(context).visualDensity.baseSizeAdjustment.dy;
  static double toolbarHeight(BuildContext context)=>
    math.max(toolbar,MediaQuery.textScalerOf(context).scale(icon)+group);
}

// Keep hit rectangles in logical units. Round only painted rule thickness.
double desktopRuleWidth(double dpr)=>math.max(1,dpr.round())/dpr;
const _desktopInsetRadius=BorderRadius.all(Radius.circular(4));
const _desktopControlRadius = BorderRadius.all(Radius.circular(6));
const _desktopControlShape = RoundedRectangleBorder(borderRadius: _desktopControlRadius);
const _desktopPanelRadius = BorderRadius.all(Radius.circular(8));

ButtonStyle _desktopSaveStyle() => FilledButton.styleFrom(
  visualDensity: VisualDensity.standard, minimumSize: const Size(0,44), shape: _desktopControlShape,
  padding: const EdgeInsets.symmetric(horizontal:_WinSpace.panel,vertical:8),
);

ThemeData _desktopTheme(ThemeData base) {
  final colors = base.colorScheme;
  final compact = _desktopVisual.density == 'Compact';
  final density=compact ? const VisualDensity(horizontal:-1,vertical:-1) : VisualDensity.standard;
  final edge = highContrast ? colors.onSurface : colors.outlineVariant;
  final label = base.textTheme.labelLarge!.copyWith(fontSize:14);
  final title = base.dialogTheme.titleTextStyle!.copyWith(fontSize:18,height:1.25);
  final body=base.textTheme.bodyMedium!.copyWith(fontSize:14,height:1.35,fontWeight:FontWeight.w400,color:colors.onSurface);
  final detail=base.textTheme.bodySmall!.copyWith(fontSize:12,height:1.35,color:colors.onSurfaceVariant);
  final group=base.textTheme.titleSmall!.copyWith(fontSize:14,height:1.3,fontWeight:FontWeight.w600);
  final icon = base.iconTheme.copyWith(size:_WinSpace.icon);
  const panel = RoundedRectangleBorder(borderRadius:_desktopPanelRadius);
  const field = OutlineInputBorder(borderRadius:_desktopControlRadius);
  // Flutter subtracts four logical pixels from minima at density -1.
  // Leave height unconstrained so translated labels can wrap.
  final focusRing = WidgetStateProperty.resolveWith<BorderSide?>((states) =>
    states.contains(WidgetState.focused) && !states.contains(WidgetState.disabled)
      ? BorderSide(color:colors.onSurface, width:2, strokeAlign:BorderSide.strokeAlignOutside)
      : null);
  // Use the corresponding foreground for ink on solid and surface actions.
  WidgetStateProperty<Color?> ink(Color color)=>WidgetStateProperty.resolveWith<Color?>((states){
    if(states.contains(WidgetState.disabled))return Colors.transparent;
    if(states.contains(WidgetState.pressed))return color.withAlpha(highContrast?92:46);
    if(states.contains(WidgetState.focused))return color.withAlpha(highContrast?76:36);
    if(states.contains(WidgetState.hovered))return color.withAlpha(highContrast?56:24);
    return null;
  });
  final command = ButtonStyle(
    overlayColor:ink(colors.primary),
    mouseCursor:WidgetStateProperty.resolveWith<MouseCursor?>((states)=>
      states.contains(WidgetState.disabled)?SystemMouseCursors.basic:SystemMouseCursors.click),
    side: focusRing,
    shape: const WidgetStatePropertyAll(_desktopControlShape),
    minimumSize: const WidgetStatePropertyAll(Size(0,_WinSpace.command)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal:_WinSpace.panel,vertical:6)),
    textStyle: WidgetStatePropertyAll(label),
    animationDuration: const Duration(milliseconds:_Motion.instant),
  );
  return base.copyWith(
    visualDensity:density,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    iconTheme: icon,
    primaryIconTheme: base.primaryIconTheme.copyWith(size:_WinSpace.icon),
    dividerColor:edge,
    dividerTheme:base.dividerTheme.copyWith(color:edge),
    dialogTheme:base.dialogTheme.copyWith(titleTextStyle:title,
      elevation:highContrast?0:8,shadowColor:colors.shadow.withAlpha(64)),
    textTheme:base.textTheme.copyWith(
      headlineSmall:base.textTheme.headlineSmall!.copyWith(fontSize:24,height:1.2,fontWeight:FontWeight.w600),
      titleLarge:title,titleMedium:title,titleSmall:group,labelLarge:label,
      bodyMedium:body,bodySmall:detail,labelSmall:detail,
      labelMedium:body.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()])),

    appBarTheme: base.appBarTheme.copyWith(
      centerTitle:false,toolbarHeight:_WinSpace.toolbar,titleTextStyle:title,iconTheme:icon,actionsIconTheme:icon),
    filledButtonTheme: FilledButtonThemeData(style:command.copyWith(overlayColor:ink(colors.onPrimary))),
    outlinedButtonTheme: OutlinedButtonThemeData(style:command),
    textButtonTheme: TextButtonThemeData(style:command),
    elevatedButtonTheme: ElevatedButtonThemeData(style:command),
    iconButtonTheme: IconButtonThemeData(style:IconButton.styleFrom(
      visualDensity:density,shape:_desktopControlShape,iconSize:_WinSpace.icon,minimumSize:const Size.square(_WinSpace.command),
      padding:const EdgeInsets.all(6)).copyWith(side:focusRing,mouseCursor:command.mouseCursor,overlayColor:ink(colors.onSurface))),
    listTileTheme: base.listTileTheme.copyWith(
      dense:compact,shape:_desktopControlShape,
      iconColor:colors.onSurfaceVariant,selectedColor:colors.onSurface,
      selectedTileColor:Color.alphaBlend(colors.primary.withAlpha(highContrast?54:28),colors.surface),
      horizontalTitleGap:_WinSpace.related,
      contentPadding:EdgeInsets.symmetric(horizontal:compact?_WinSpace.panel:_WinSpace.group),
      titleAlignment:ListTileTitleAlignment.center,
      minLeadingWidth:_WinSpace.icon,
      titleTextStyle:body,
      subtitleTextStyle:detail),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      isDense:true,border:field,
      enabledBorder:field.copyWith(borderSide:BorderSide(color:highContrast?colors.onSurface:colors.outline)),
      focusedBorder:field.copyWith(borderSide:BorderSide(color:colors.primary,width:2)),
      contentPadding:EdgeInsets.symmetric(horizontal:_WinSpace.panel,vertical:compact?8:10)),
    tooltipTheme:base.tooltipTheme.copyWith(
      waitDuration:const Duration(milliseconds:450),exitDuration:const Duration(milliseconds:100),
      preferBelow:true,verticalOffset:18),
    popupMenuTheme: base.popupMenuTheme.copyWith(
      elevation:highContrast?0:4,shadowColor:colors.shadow.withAlpha(64),
      color:colors.surface,surfaceTintColor:Colors.transparent,
      shape:panel.copyWith(side:BorderSide(color:edge))),
    menuTheme: MenuThemeData(style:MenuStyle(
      elevation:WidgetStatePropertyAll<double>(highContrast?0:4),
      shadowColor:WidgetStatePropertyAll(colors.shadow.withAlpha(64)),
      backgroundColor:WidgetStatePropertyAll(colors.surface),
      surfaceTintColor:const WidgetStatePropertyAll(Colors.transparent),
      side:WidgetStatePropertyAll(BorderSide(color:edge)),
      shape:const WidgetStatePropertyAll(panel))),
    snackBarTheme: base.snackBarTheme.copyWith(shape:panel),
  );
}

// This is the surround only. No image transformation or blend layer.
Color desktopCanvasColor(ThemeData theme,{required bool contrast}){
  final dark=theme.brightness==Brightness.dark;
  if(contrast)return dark?Colors.black:Colors.white;
  return dark?const Color(0xff202020):const Color(0xffe5e5e5);
}
