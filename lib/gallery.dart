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
        child:InkWell(onTap:onTap,child:ConstrainedBox(
          constraints:const BoxConstraints(minHeight:72),
          child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:10),
            child:Row(children:[
              Container(width:34,height:34,alignment:Alignment.center,
                decoration:BoxDecoration(color:primary&&enabled?scheme.primary:_interactive,
                  borderRadius:BorderRadius.circular(11)),
                child:Icon(icon,color:primary&&enabled?scheme.onPrimary:foreground,size:22)),
              const SizedBox(width:8),
              Expanded(child:Column(mainAxisSize:MainAxisSize.min,
                crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(tr(label),style:theme.titleSmall?.copyWith(
                    color:enabled?scheme.onSurface:scheme.onSurfaceVariant)),
                  const SizedBox(height:2),
                  Text(tr(detail),style:theme.bodySmall?.copyWith(fontSize:12)),
                ])),
            ])))),

      );
    }
    final photo=action(key:'home-choose-photo',label:'Choose photo',detail:'Single photo',
      icon:Icons.add_photo_alternate_outlined,primary:true,
      onTap:picking||busy||returningHome?null:catalog.isEmpty?load:pick);
    final collage=action(key:'home-create-collage',label:'Create collage',detail:'2–12 photos',
      icon:Icons.dashboard_outlined,onTap:picking||busy||returningHome||catalog.isEmpty?null:createCollage);
    return LayoutBuilder(builder:(context,constraints){
      final scale=MediaQuery.textScalerOf(context).scale(17)/17;
      if(constraints.maxWidth<300||scale>1.3){
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          photo,const SizedBox(height:8),collage,
        ]);
      }
      return IntrinsicHeight(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Expanded(child:photo),const SizedBox(width:10),Expanded(child:collage),
      ]));
    });
  }

  Future<void> fullPreview()async{
    if(!ready||!editing)return;
    final frame=editorFrame;
    if(frame!=null)await openPage<void>(context,_GalleryPreview(frame));
  }
}

/// A shelf remembers artwork identity and the fraction of one stride, not
/// physical pixels. The three Home tabs each own one small bookmark.
class _HomeShelfBookmark {
  String? _generation,_id;
  double _position=0;
  void reset(){_generation=null;_id=null;_position=0;}
  double offset(String generation,List<String> ids,double stride){
    if(_generation!=generation){reset();_generation=generation;}
    if(ids.isEmpty||_position==0)return 0;
    final index=_id==null?-1:ids.indexOf(_id!);
    final position=index<0?_position:index+(_position-_position.floor());
    return position.clamp(0.0,ids.length-1.0).toDouble()*stride;
  }
  void remember(String generation,List<String> ids,double offset,double stride){
    if(ids.isEmpty)return;
    _generation=generation;
    _position=(offset/stride).clamp(0.0,ids.length-1.0).toDouble();
    // At the start, stay at the start even if new artwork is inserted.
    _id=_position==0?null:ids[_position.floor()];
  }
}

/// The artwork shelf remains swipeable. A compact range and page buttons
/// below it make longer histories discoverable without taking space above art.
class _HomeArtworkShelf extends StatefulWidget {
  final String storageId;
  final List<String> ids;
  final _HomeShelfBookmark bookmark;
  int get count=>ids.length;
  final double tileWidth,height;
  final bool enabled,projects;
  final IndexedWidgetBuilder itemBuilder;
  const _HomeArtworkShelf({super.key,required this.storageId,required this.ids,required this.bookmark,
    required this.tileWidth,required this.height,required this.enabled,required this.itemBuilder,this.projects=true});
  @override State<_HomeArtworkShelf> createState()=>_HomeArtworkShelfState();
}

class _HomeArtworkShelfState extends State<_HomeArtworkShelf> {
  static const gap=10.0;
  late final ScrollController scroll;
  bool restoring=true;
  int restoreEpoch=0;
  double get stride=>widget.tileWidth+gap;
  double get savedOffset=>widget.bookmark.offset(widget.storageId,widget.ids,stride);
  @override void initState(){
    super.initState();
    scroll=ScrollController(initialScrollOffset:savedOffset,keepScrollOffset:false,onAttach:(_){
      _restore();
    })..addListener(_remember);
  }
  void _remember(){
    if(restoring||!scroll.hasClients||!scroll.position.hasContentDimensions)return;
    final pos=scroll.position;
    widget.bookmark.remember(widget.storageId,widget.ids,
      pos.pixels.clamp(0.0,pos.maxScrollExtent).toDouble(),stride);
  }
  void _restore(){
    restoring=true;
    final epoch=++restoreEpoch;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||epoch!=restoreEpoch||!scroll.hasClients||!scroll.position.hasContentDimensions)return;
      final target=savedOffset.clamp(0.0,scroll.position.maxScrollExtent).toDouble();
      if((scroll.offset-target).abs()>.01)scroll.jumpTo(target);
      restoring=false;
      _remember();
      setState((){});
    });
  }
  @override void didUpdateWidget(covariant _HomeArtworkShelf old){
    super.didUpdateWidget(old);
    if(old.tileWidth!=widget.tileWidth||old.storageId!=widget.storageId||
      !listEquals(old.ids,widget.ids))_restore();
  }
  @override void dispose(){scroll.removeListener(_remember);scroll.dispose();super.dispose();}
  void advance(int direction){
    if(!scroll.hasClients||!scroll.position.hasContentDimensions)return;
    final pos=scroll.position,stride=widget.tileWidth+gap;
    final page=math.max(1,((pos.viewportDimension+gap+.01)/stride).floor());
    final target=(pos.pixels+direction*page*stride).clamp(0.0,pos.maxScrollExtent).toDouble();
    final duration=_motion(context,220);
    if(duration==Duration.zero)scroll.jumpTo(target);
    else scroll.animateTo(target,duration:duration,curve:Curves.easeOutCubic);
  }
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(ctx,box){
    final stride=widget.tileWidth+gap;
    final maxOffset=math.max(0.0,widget.count*stride-gap-box.maxWidth);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      SizedBox(key:ValueKey(widget.projects?'home-project-gallery':'home-saved-gallery'),height:widget.height,
        child:ListView.separated(
          key:ValueKey('home-artwork-scroll-${widget.storageId}'),
          controller:scroll,scrollDirection:Axis.horizontal,
          itemCount:widget.count,separatorBuilder:(_,i)=>const SizedBox(width:gap),
          itemBuilder:widget.itemBuilder)),
      if(maxOffset>.5)AnimatedBuilder(animation:scroll,builder:(ctx,_){
        final offset=scroll.hasClients&&scroll.position.hasContentDimensions?
          scroll.offset.clamp(0.0,maxOffset).toDouble():0.0;
        // Include partially visible images; a tiny floating-point difference
        // at an exact boundary should not count a completely hidden image.
        final first=((offset+gap+.01)/stride).floor().clamp(0,widget.count-1)+1;
        final last=((offset+box.maxWidth-.01)/stride).ceil().clamp(first,widget.count);
        return Row(children:[
          Expanded(child:Text('$first–$last / ${widget.count}',
            key:ValueKey(widget.projects?'home-recent-range':'home-saved-range'),style:Theme.of(context).textTheme.bodySmall)),
          IconButton(key:ValueKey(widget.projects?'home-recent-previous':'home-saved-previous'),
            tooltip:tr(widget.projects?'Previous projects':'Previous photos'),
            onPressed:widget.enabled&&offset>.5?()=>advance(-1):null,
            icon:const Icon(Icons.chevron_left_rounded)),
          IconButton(key:ValueKey(widget.projects?'home-recent-next':'home-saved-next'),
            tooltip:tr(widget.projects?'Next projects':'Next photos'),
            onPressed:widget.enabled&&offset<maxOffset-.5?()=>advance(1):null,
            icon:const Icon(Icons.chevron_right_rounded)),
        ]);
      }),
    ]);
  });
}

class _GalleryPreview extends StatefulWidget{
  final _ProofFrame image;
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
          child:Center(child:AspectRatio(aspectRatio:.75,child:widget.image.image())))),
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


/// Keep compressed thumbnails bounded in both Home and the full library.
Future<Uint8List?> _cachedSavedThumbnail(Map<String,Future<Uint8List?>> cache,
    String name,bool stars,int limit){
  final cached=cache.remove(name);
  final result=cached??bridge.invokeMethod<Uint8List>('thumb',{'name':name,'stars':stars});
  cache[name]=result;
  while(cache.length>limit){cache.remove(cache.keys.first);}
  return result;
}

/// A failed thumbnail never prevents opening the original saved photo.
class _SavedPhotoPreview extends StatelessWidget{
  final Future<Uint8List?> thumbnail;
  final int decodeWidth;
  final VoidCallback? retry;
  final Key retryKey;
  final AlignmentGeometry retryAlignment;
  const _SavedPhotoPreview({required this.thumbnail,required this.decodeWidth,
    required this.retry,required this.retryKey,this.retryAlignment=Alignment.bottomRight});
  @override Widget build(BuildContext context)=>FutureBuilder<Uint8List?>(future:thumbnail,
    builder:(_,state){
      Widget unavailable()=>Stack(fit:StackFit.expand,children:[
        const Center(child:Icon(Icons.broken_image_outlined)),
        Align(alignment:retryAlignment,child:IconButton(key:retryKey,
          tooltip:tr('Retry thumbnail'),onPressed:retry,icon:const Icon(Icons.refresh_rounded))),
      ]);
      if(state.connectionState!=ConnectionState.done)
        return const Center(child:Icon(Icons.hourglass_empty_rounded));
      final bytes=state.data;
      if(state.hasError||bytes==null||bytes.isEmpty)return unavailable();
      return Image.memory(bytes,fit:BoxFit.contain,cacheWidth:decodeWidth,
        excludeFromSemantics:true,errorBuilder:(_,__,___)=>unavailable());
    });
}

/// Shared library status and reserved artwork space on first load.
class _HomeLibraryMessage extends StatelessWidget{
  final IconData icon;
  final String title,detail;
  final VoidCallback? retry;
  const _HomeLibraryMessage({super.key,required this.icon,required this.title,required this.detail,this.retry});
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(14),
    decoration:BoxDecoration(color:surface,border:Border.all(color:_hairline),borderRadius:_panelRadius),
    child:Row(children:[
      Icon(icon,size:24,color:Theme.of(context).colorScheme.onSurfaceVariant),const SizedBox(width:12),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr(title),style:Theme.of(context).textTheme.titleSmall),
        const SizedBox(height:3),Text(tr(detail),style:Theme.of(context).textTheme.bodySmall),
        if(retry!=null)TextButton(onPressed:retry,child:Text(tr('Retry'))),
      ])),
    ]));
}
class _HomeShelfLoading extends StatelessWidget{
  final String label;
  final double tileWidth,height;
  const _HomeShelfLoading({super.key,required this.label,required this.tileWidth,required this.height});
  @override Widget build(BuildContext context)=>Semantics(label:tr(label),excludeSemantics:true,
    child:SizedBox(height:height,child:LayoutBuilder(builder:(ctx,box){
      final width=math.min(tileWidth,box.maxWidth);
      final cards=math.max(1,((box.maxWidth+10+.01)/(width+10)).floor());
      return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        for(int index=0;index<cards;index++)...[
          if(index!=0)const SizedBox(width:10),
          Container(width:width,decoration:BoxDecoration(color:surface,
            borderRadius:_panelRadius,border:Border.all(color:_hairline)),
            child:Center(child:index==0?
              const SizedBox.square(dimension:22,child:CircularProgressIndicator(strokeWidth:2)):
              Icon(Icons.photo_outlined,color:Theme.of(context).colorScheme.onSurfaceVariant))),
        ],
      ]);
    })));
}

/// Saved-photo shelf loads only when selected. The complete collection remains
/// available through View all, with the same review and send workflow.
class _HomeSavedPhotos extends StatefulWidget {
  final bool stars,enabled;
  final double tileWidth;
  final ValueChanged<String> onPhoto;
  final _HomeShelfBookmark bookmark;
  const _HomeSavedPhotos({super.key,required this.stars,required this.tileWidth,required this.enabled,required this.onPhoto,required this.bookmark});
  @override State<_HomeSavedPhotos> createState()=>_HomeSavedPhotosState();
}
class _HomeSavedPhotosState extends State<_HomeSavedPhotos> {
  late Future<List<String>> names;
  // Bounded LRU of lazy thumbnail requests. Long saved collections do
  // not allocate previews for every file or retain the complete history.
  final previews=<String,Future<Uint8List?>>{};
  Future<Uint8List?> thumbnail(String name)=>_cachedSavedThumbnail(previews,name,widget.stars,24);
  @override void initState(){super.initState();names=load();}
  Future<List<String>> load()async{
    final result=await bridge.invokeListMethod<String>('list',widget.stars);
    if(result==null)throw StateError('Missing saved photo list');
    return result;
  }
  void refresh()=>setState((){
    previews.clear();names=load();
  });
  @override Widget build(BuildContext context)=>FutureBuilder<List<String>>(future:names,builder:(ctx,state){
    if(state.connectionState!=ConnectionState.done)
      return _HomeShelfLoading(key:const ValueKey('home-saved-loading'),label:'Loading photos',
        tileWidth:widget.tileWidth,height:widget.tileWidth*4/3);
    if(state.hasError)return _HomeLibraryMessage(icon:Icons.error_outline,
      title:'Could not load photos',detail:'Please try again.',retry:refresh);
    final files=state.data??[];
    if(files.isEmpty){widget.bookmark.reset();return _HomeLibraryMessage(icon:widget.stars?Icons.favorite_border:Icons.history_outlined,
      title:widget.stars?'No favourites yet':'No sent photos yet',
      detail:widget.stars?'Save a favourite from a photo preview.':'Photos sent to your frame appear here.');}
    final decodeWidth=(widget.tileWidth*MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1,360).toInt();
    return _HomeArtworkShelf(
        storageId:'saved-${widget.stars}',bookmark:widget.bookmark,ids:files,
        projects:false,enabled:widget.enabled,
        tileWidth:widget.tileWidth,height:widget.tileWidth*4/3,
        itemBuilder:(_,i){
          final name=files[i];
          return SizedBox(key:ValueKey('home-saved-photo-$name'),width:widget.tileWidth,child:Material(color:surface,
            shape:RoundedRectangleBorder(borderRadius:_panelRadius,side:BorderSide(color:_hairline)),
            clipBehavior:Clip.antiAlias,
            child:Semantics(label:tr('Saved photo')+' ${i+1}',button:true,
              enabled:widget.enabled,explicitChildNodes:true,
              onTap:widget.enabled?()=>widget.onPhoto(name):null,
              child:InkWell(onTap:widget.enabled?()=>widget.onPhoto(name):null,
                excludeFromSemantics:true,
                child:_SavedPhotoPreview(thumbnail:this.thumbnail(name),decodeWidth:decodeWidth,
                  retryKey:ValueKey('home-retry-thumbnail-$name'),
                  retry:widget.enabled?()=>setState((){previews.remove(name);}):null)))));
        });
  });
}
