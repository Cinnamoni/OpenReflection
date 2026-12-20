part of 'main.dart';

// Vector artwork for the empty photo frame on the home screen.
class _Hills extends CustomPainter {
  const _Hills();
  @override void paint(Canvas canvas,Size size){
    canvas.save();
    canvas.scale(size.width/100,size.height/72);
    final paint=Paint()..color=const Color(0xff705398);
    canvas.drawRect(const Rect.fromLTWH(0,0,100,72),paint);
    canvas.drawCircle(const Offset(70,20),10,paint..color=const Color(0xffffebcf));
    canvas.drawPath(Path()..moveTo(0,47)..lineTo(33,17)..lineTo(68,53)..lineTo(100,31)
      ..lineTo(100,72)..lineTo(0,72)..close(),paint..color=accent);
    canvas.drawPath(Path()..moveTo(0,37)..quadraticBezierTo(31,70,62,48)
      ..quadraticBezierTo(86,31,100,40)..lineTo(100,72)..lineTo(0,72)..close(),
      paint..color=const Color(0xff403253));
    canvas.drawPath(Path()..moveTo(0,65)..quadraticBezierTo(60,38,100,68)
      ..lineTo(100,72)..lineTo(0,72)..close(),paint..color=const Color(0xff302c3b));
    canvas.restore();
  }
  @override bool shouldRepaint(_Hills old)=>false;
}

extension _Gallery on _StudioState {
  Widget photoCard(BuildContext ctx){
    final scheme=Theme.of(ctx).colorScheme;
    final dark=scheme.brightness==Brightness.dark;
    final large=projects.isEmpty;
    return AnimatedScale(scale:cardPressed ? 0.985 : 1,duration:_motion(ctx,150),curve:Curves.easeOutCubic,
      child:Material(clipBehavior:Clip.antiAlias,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(26),
        side:BorderSide(color:highContrast?_primaryText:scheme.primary.withAlpha(62))),
      child:Ink(decoration:BoxDecoration(gradient:LinearGradient(
        begin:Alignment.topLeft,end:Alignment.bottomRight,
        colors:highContrast||_oled?[surface,surface]:dark?
          [_lilacWash,_interactive,surface]:const [Color(0xffede1ff),Colors.white])),
        child:InkWell(onTap:picking?null:catalog.isEmpty?load:pick,
          onHighlightChanged:(pressed){if(mounted)setState(()=>cardPressed=pressed);},
          child:Padding(padding:EdgeInsets.all(large?24:16),child:Column(children:[
            if(large)...[
              SizedBox(height:108,width:138,child:Stack(alignment:Alignment.center,children:[
                Transform.rotate(angle:-.14,child:Container(width:106,height:80,
                  decoration:BoxDecoration(borderRadius:_cardRadius,color:scheme.primary.withAlpha(95)))),
                Transform.rotate(angle:.07,child:Container(width:106,height:80,
                  decoration:const BoxDecoration(color:Colors.white,borderRadius:_cardRadius,
                    boxShadow:[BoxShadow(color:Colors.black26,blurRadius:14,offset:Offset(0,5))]),
                  padding:const EdgeInsets.all(4),child:ClipRRect(borderRadius:BorderRadius.circular(12),
                    child:const CustomPaint(painter:_Hills())))),
              ])),
              const SizedBox(height:10),
              Text(tr('Choose a photo to preview it on E Ink.'),textAlign:TextAlign.center,
                style:Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height:18),
            ],
            Container(padding:const EdgeInsets.symmetric(vertical:14,horizontal:12),
              decoration:BoxDecoration(color:scheme.primary,borderRadius:_cardRadius),
              child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
                Icon(Icons.add_photo_alternate_outlined,color:scheme.onPrimary),
                const SizedBox(width:10),
                Flexible(child:Text(tr('Choose photo'),textAlign:TextAlign.center,
                  style:Theme.of(ctx).textTheme.titleMedium!.copyWith(color:scheme.onPrimary))),
              ])),
          ]))))));
  }

  Future<void> fullPreview()async{
    final ticket=generation;
    final bytes=await snapshot();
    if(!mounted||ticket!=generation||!editing||bytes==null)return;
    await openPage<void>(context,_GalleryPreview(bytes));
  }
}

class _GalleryPreview extends StatefulWidget{
  final Uint8List image;
  const _GalleryPreview(this.image);
  @override State<_GalleryPreview> createState()=>_GalleryPreviewState();
}
class _GalleryPreviewState extends State<_GalleryPreview>{
  bool controls=true;
  final transform=TransformationController();
  @override void dispose(){transform.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:Colors.black,
    body:Stack(fit:StackFit.expand,children:[
      GestureDetector(onTap:()=>setState(()=>controls=!controls),
        child:InteractiveViewer(transformationController:transform,maxScale:10,
          child:Image.memory(widget.image,fit:BoxFit.contain,filterQuality:FilterQuality.none))),
      SafeArea(child:Align(alignment:Alignment.topCenter,child:IgnorePointer(ignoring:!controls,
        child:AnimatedOpacity(opacity:controls?1:0,duration:_motion(context,160),
          child:Padding(padding:const EdgeInsets.all(12),child:Row(
            mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
              IconButton.filled(tooltip:tr('Close'),style:IconButton.styleFrom(backgroundColor:Colors.black87,
                foregroundColor:Colors.white),onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close_outlined)),
              IconButton.filled(tooltip:tr('Reset zoom'),style:IconButton.styleFrom(backgroundColor:Colors.black87,
                foregroundColor:Colors.white),onPressed:()=>transform.value=Matrix4.identity(),
                icon:const Icon(Icons.fit_screen_outlined)),
            ])))))),
    ]));
}
