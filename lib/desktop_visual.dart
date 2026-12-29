// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Device-local visual preferences. The Android appearance key stays portable.
class DesktopVisualSettings {
  static const styles=['Shared','Fluent Light','Fluent Dark','Fluent System'];
  static const densities=['Comfortable','Compact'];
  final String style,density;
  final bool systemAccent;
  const DesktopVisualSettings({this.style='Shared',this.density='Comfortable',this.systemAccent=false});
  factory DesktopVisualSettings.fromJson(Object? raw){
    final map=raw is Map?raw:const {};
    return DesktopVisualSettings(
      style:styles.contains(map['style'])?map['style'] as String:'Shared',
      density:densities.contains(map['density'])?map['density'] as String:'Comfortable',
      systemAccent:map['systemAccent']==true);
  }
  Map<String,Object> toJson()=>{'style':style,'density':density,'systemAccent':systemAccent};
  bool get fluent=>style!='Shared';
  Brightness brightness(Brightness inherited,Brightness system)=>style=='Fluent Light'?Brightness.light:
    style=='Fluent Dark'?Brightness.dark:style=='Fluent System'?system:inherited;
  DesktopVisualSettings copyWith({String? style,String? density,bool? systemAccent})=>DesktopVisualSettings(
    style:style??this.style,density:density??this.density,systemAccent:systemAccent??this.systemAccent);
}

DesktopVisualSettings _desktopVisual=const DesktopVisualSettings();
final _desktopVisualRevision=ValueNotifier<int>(0);
Color? _windowsSystemAccent;
Brightness _windowsBrightness=Brightness.dark;
bool get _fluentDesktop=>_desktop&&_desktopVisual.fluent;
Brightness get _effectiveBrightness=>_desktop?_desktopVisual.brightness(
  appearance.value=='Light'?Brightness.light:Brightness.dark,_windowsBrightness):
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
  final brightness=WidgetsBinding.instance.platformDispatcher.platformBrightness;
  Color? accent;
  if(_desktopVisual.systemAccent){
    try{
      final value=await WindowsFileActions.picker.invokeMethod<int>('systemAccent');
      if(value!=null)accent=Color(value);
    }catch(_){/* Older runner or system API unavailable: use the Fluent default. */}
  }
  if(_windowsBrightness!=brightness||_windowsSystemAccent!=accent){
    _windowsBrightness=brightness;_windowsSystemAccent=accent;
    _desktopVisualRevision.value++;
  }
}

Future<void> _restoreDesktopVisual()async{
  try{
    final raw=await bridge.invokeMethod<String>('desktopVisual');
    _setDesktopVisual(raw==null?const DesktopVisualSettings():DesktopVisualSettings.fromJson(jsonDecode(raw)));
  }catch(_){_setDesktopVisual(const DesktopVisualSettings());}
  await _refreshWindowsSystemAppearance();
}
