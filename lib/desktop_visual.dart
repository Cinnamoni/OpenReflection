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
const desktopCacheBudgets=[16,32,64,128];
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
  if(identical(owner,_accentOwner))_applyDesktopCacheBudget(value);
}
