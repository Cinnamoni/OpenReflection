part of 'main.dart';

const _inset=16.0;
const _gap=8.0;
const _target=48.0;
const _cardRadius=BorderRadius.all(Radius.circular(16));
const accent=Color(0xffd2afff);
const surface=Color(0xff1e1d24);
const _panelRadius=BorderRadius.all(Radius.circular(20));

ThemeData studioTheme(Brightness brightness){
  if(highContrast)brightness=Brightness.dark;
  final dark=brightness==Brightness.dark;
  final colors=ColorScheme.fromSeed(seedColor:accent,brightness:brightness).copyWith(
    primary:dark?accent:const Color(0xff6436a1),
    surface:highContrast?Colors.black:dark?surface:Colors.white,
    onSurface:dark?const Color(0xfffaf9ff):const Color(0xff18171c),
    onSurfaceVariant:highContrast?Colors.white:dark?const Color(0xffd4d0dc):const Color(0xff45414e));
  return ThemeData(useMaterial3:true,colorScheme:colors,
    materialTapTargetSize:MaterialTapTargetSize.padded,
    iconButtonTheme:IconButtonThemeData(style:IconButton.styleFrom(
      minimumSize:const Size.square(_target),padding:const EdgeInsets.all(_gap))),
    outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(
      minimumSize:const Size(0,_target),shape:const RoundedRectangleBorder(borderRadius:_cardRadius))),
    dialogTheme:const DialogTheme(shape:RoundedRectangleBorder(borderRadius:_panelRadius)),
    popupMenuTheme:const PopupMenuThemeData(shape:RoundedRectangleBorder(borderRadius:_cardRadius)),
    dividerTheme:const DividerThemeData(space:_inset,thickness:1),
    textTheme:TextTheme(
      titleMedium:TextStyle(fontSize:17,height:1.22,fontWeight:FontWeight.w600,color:colors.onSurface),
      bodyLarge:TextStyle(fontSize:16,height:1.3,color:colors.onSurface),
      bodyMedium:TextStyle(fontSize:15,height:1.3,color:colors.onSurfaceVariant),
      labelLarge:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
    textButtonTheme:TextButtonThemeData(style:TextButton.styleFrom(
      minimumSize:const Size.square(_target),textStyle:const TextStyle(fontSize:16,fontWeight:FontWeight.w600))),
    scaffoldBackgroundColor:dark?const Color(0xff0c0b10):const Color(0xfff5f3fa),
    appBarTheme:const AppBarTheme(backgroundColor:Colors.transparent,surfaceTintColor:Colors.transparent,
      centerTitle:true,elevation:0),
    listTileTheme:ListTileThemeData(contentPadding:const EdgeInsets.symmetric(horizontal:_inset),
      horizontalTitleGap:12,minLeadingWidth:24,minVerticalPadding:highContrast?16:8,iconColor:colors.primary,
      titleTextStyle:TextStyle(fontSize:16,fontWeight:FontWeight.w500,color:colors.onSurface),
      subtitleTextStyle:TextStyle(fontSize:14,height:1.3,color:colors.onSurfaceVariant),shape:const RoundedRectangleBorder(borderRadius:_panelRadius)),
    bottomSheetTheme:const BottomSheetThemeData(shape:RoundedRectangleBorder(
      borderRadius:BorderRadius.vertical(top:Radius.circular(26)))),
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
        backgroundColor:Colors.white12,strokeCap:StrokeCap.round,strokeWidth:5,
        semanticsLabel:tr('Transfer progress'))),
      Text('$percent%',style:const TextStyle(fontWeight:FontWeight.bold)),
    ]));
}
