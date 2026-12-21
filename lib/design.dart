part of 'main.dart';

const _inset=16.0;
const _gap=8.0;
const _target=48.0;
const _cardRadius=BorderRadius.all(Radius.circular(16));
const accent=Color(0xffceadff);
const _appearances=['Dark','Light','OLED'];
final appearance=ValueNotifier<String>('Dark');
void _readAppearance(Map? prefs){
  final name=prefs?['appearance'];
  appearance.value=_appearances.contains(name)?name as String:'Dark';
}
bool get _light=>appearance.value=='Light';
bool get _oled=>appearance.value=='OLED';
Color get _accentInk=>_light?const Color(0xff63329e):accent;
Color get _onAccent=>_light?Colors.white:Colors.black;
Color get surface=>_light?Colors.white:_oled||highContrast?Colors.black:const Color(0xff1c1a23);
Color get _canvas=>_light?const Color(0xfff6f4fa):_oled||highContrast?Colors.black:const Color(0xff0c0b10);
Color get _interactive=>_light?const Color(0xffefeaf6):_oled?const Color(0xff111014):const Color(0xff302c3b);
Color get _primaryText=>_light?const Color(0xff1d1924):const Color(0xfffaf9ff);
Color get _secondaryText=>highContrast?_primaryText:_light?const Color(0xff51485e):const Color(0xffc1bbcd);
Color get _lilacWash=>_light?const Color(0xffe5d5ff):_oled?const Color(0xff231832):const Color(0xff403253);
Color get _hairline=>highContrast?_primaryText:_light?const Color(0x40542d7a):_oled?const Color(0x55ceadff):const Color(0x33ceadff);
const _sheetShape=RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(26)));
const _panelRadius=BorderRadius.all(Radius.circular(20));

ThemeData studioTheme(Brightness brightness){

  final dark=brightness==Brightness.dark;
  final colors=ColorScheme.fromSeed(seedColor:accent,brightness:brightness).copyWith(
    onPrimary:dark?Colors.black:Colors.white,
    primary:dark?accent:const Color(0xff6436a1),
    surface:dark?surface:Colors.white,
    surfaceContainer: _oled?Colors.black:null,
    surfaceContainerLow: _oled?Colors.black:null,
    surfaceContainerHigh: _oled?_interactive:null,
    surfaceTint: _oled?Colors.transparent:null,
    onSurface:dark?_primaryText:const Color(0xff18171c),
    onSurfaceVariant:highContrast?(dark?Colors.white:Colors.black):dark?_secondaryText:const Color(0xff45414e));
  return ThemeData(useMaterial3:true,colorScheme:colors,
    iconTheme:IconThemeData(size:23,color:colors.onSurface),
    primaryIconTheme:IconThemeData(size:23,color:colors.primary),
    materialTapTargetSize:MaterialTapTargetSize.padded,
    splashFactory:InkRipple.splashFactory,
    progressIndicatorTheme:ProgressIndicatorThemeData(color:colors.primary,
      linearTrackColor:colors.primary.withAlpha(36),linearMinHeight:4),
    sliderTheme:SliderThemeData(thumbColor:colors.primary,activeTrackColor:colors.primary,
      inactiveTrackColor:colors.primary.withAlpha(60),overlayColor:colors.primary.withAlpha(32)),
    iconButtonTheme:IconButtonThemeData(style:IconButton.styleFrom(
      minimumSize:const Size.square(_target),padding:const EdgeInsets.all(_gap))),
    outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(
      minimumSize:const Size(0,_target),shape:const RoundedRectangleBorder(borderRadius:_cardRadius))),
    dialogTheme:const DialogTheme(shape:RoundedRectangleBorder(borderRadius:_panelRadius)),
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
      bodyMedium:TextStyle(fontSize:15,height:1.3,color:colors.onSurfaceVariant),
      labelLarge:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
    textButtonTheme:TextButtonThemeData(style:TextButton.styleFrom(
      minimumSize:const Size.square(_target),textStyle:const TextStyle(fontSize:16,fontWeight:FontWeight.w600))),
    scaffoldBackgroundColor:dark?_canvas:highContrast?Colors.white:const Color(0xfff6f4fa),
    appBarTheme:AppBarTheme(systemOverlayStyle:(dark?SystemUiOverlayStyle.light:SystemUiOverlayStyle.dark).copyWith(
      statusBarColor:Colors.transparent,systemNavigationBarColor:colors.surface),
      titleTextStyle:TextStyle(fontSize:20,letterSpacing:-.35,
        fontWeight:FontWeight.w600,color:colors.onSurface),
      iconTheme:IconThemeData(color:colors.onSurface,size:23),
      backgroundColor:Colors.transparent,surfaceTintColor:Colors.transparent,
      centerTitle:true,elevation:0),
    listTileTheme:ListTileThemeData(contentPadding:const EdgeInsets.symmetric(horizontal:_inset),
      horizontalTitleGap:12,minLeadingWidth:24,minVerticalPadding:highContrast?16:8,iconColor:colors.primary,
      titleTextStyle:TextStyle(fontSize:16,fontWeight:FontWeight.w500,color:colors.onSurface),
      subtitleTextStyle:TextStyle(fontSize:14,height:1.3,color:colors.onSurfaceVariant),shape:const RoundedRectangleBorder(borderRadius:_panelRadius)),
    bottomSheetTheme:BottomSheetThemeData(shape:_sheetShape,clipBehavior:Clip.antiAlias,
      showDragHandle:true,dragHandleSize:const Size(42,5),dragHandleColor:colors.onSurfaceVariant,
      backgroundColor:colors.surface,modalBackgroundColor:colors.surface,
      surfaceTintColor:Colors.transparent,elevation:0,modalElevation:0),
    snackBarTheme:const SnackBarThemeData(behavior:SnackBarBehavior.floating,
      shape:RoundedRectangleBorder(borderRadius:_panelRadius)),
    filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(
      minimumSize:const Size(0,52),shape:const RoundedRectangleBorder(borderRadius:_panelRadius),
      textStyle:const TextStyle(fontSize:16,fontWeight:FontWeight.w600))));
}

class _TransferRing extends StatelessWidget{
  final int percent;
  const _TransferRing(this.percent);
  @override Widget build(BuildContext context)=>TweenAnimationBuilder<double>(
    tween:Tween<double>(begin:0,end:(percent/100).clamp(0.0,1.0).toDouble()),
    duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:170),
    builder:(_,value,__)=>Stack(alignment:Alignment.center,children:[
      SizedBox.square(dimension:60,child:CircularProgressIndicator(value:value,
        backgroundColor:_hairline,strokeCap:StrokeCap.round,strokeWidth:5,
        semanticsLabel:tr('Transfer progress'))),
      Text('$percent%',style:const TextStyle(fontWeight:FontWeight.bold)),
    ]));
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
