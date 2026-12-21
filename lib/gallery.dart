part of 'main.dart';

extension _Gallery on _StudioState {
  Widget homeActions(BuildContext ctx){
    final scheme=Theme.of(ctx).colorScheme;
    final theme=Theme.of(ctx).textTheme;
    Widget action({required String key,required String label,required String detail,
      required IconData icon,required VoidCallback? onTap,bool primary=false}){
      final enabled=onTap!=null;
      final tinted=primary&&!highContrast&&!_oled;
      final foreground=enabled?_accentInk:scheme.onSurfaceVariant;
      return Material(
        key:ValueKey(key),
        color:tinted?_lilacWash:surface,
        shape:RoundedRectangleBorder(borderRadius:_panelRadius,
          side:BorderSide(color:primary&&enabled?scheme.primary.withAlpha(highContrast?255:105):_hairline)),
        clipBehavior:Clip.antiAlias,
        child:InkWell(onTap:onTap,child:Padding(padding:const EdgeInsets.all(16),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[
              Container(width:44,height:44,alignment:Alignment.center,
                decoration:BoxDecoration(color:primary&&enabled?scheme.primary:_interactive,
                  borderRadius:BorderRadius.circular(13)),
                child:Icon(icon,color:primary&&enabled?scheme.onPrimary:foreground,size:26)),
              const Spacer(),
              Icon(Icons.arrow_forward_rounded,color:foreground,size:19),
            ]),
            const SizedBox(height:18),
            Text(tr(label),style:theme.titleMedium?.copyWith(
              color:enabled?scheme.onSurface:scheme.onSurfaceVariant)),
            const SizedBox(height:4),
            Text(tr(detail),style:theme.bodySmall),
          ]))),
      );
    }
    final photo=action(key:'home-choose-photo',label:'Choose photo',detail:'Single photo',
      icon:Icons.add_photo_alternate_outlined,primary:true,
      onTap:picking||busy?null:catalog.isEmpty?load:pick);
    final collage=action(key:'home-create-collage',label:'Create collage',detail:'2–12 photos',
      icon:Icons.dashboard_outlined,onTap:picking||busy||catalog.isEmpty?null:createCollage);
    return LayoutBuilder(builder:(context,constraints){
      final scale=MediaQuery.textScalerOf(context).scale(17)/17;
      if(constraints.maxWidth<300||scale>1.3){
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          photo,const SizedBox(height:12),collage,
        ]);
      }
      return IntrinsicHeight(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Expanded(child:photo),const SizedBox(width:12),Expanded(child:collage),
      ]));
    });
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
