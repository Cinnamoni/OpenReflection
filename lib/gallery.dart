part of 'main.dart';

// The shelf, its placeholder, decode size and scroll anchor share one stride.
double get _artworkGap=>_desktop?_WinSpace.gutter:_gap;
BorderRadius get _artworkRadius=>_desktop?_desktopPanelRadius:_cardRadius;

// One desktop semantic node describes an existing Home action InkWell.
// Observe that control's own focus callback; do not add a second FocusNode,
// duplicate its tap action, alter geometry or affect Android's touch branch.
class _WindowsHomeActionButton extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget child;
  final Key? actionKey;
  final BorderRadius? borderRadius;
  final String? tooltip;
  const _WindowsHomeActionButton({required this.onTap,required this.child,
    this.actionKey,this.borderRadius,this.tooltip});
  @override State<_WindowsHomeActionButton> createState()=>_WindowsHomeActionButtonState();
}

class _WindowsHomeActionButtonState extends State<_WindowsHomeActionButton> {
  bool focused=false;
  @override Widget build(BuildContext context){
    final enabled=widget.onTap!=null;
    final ink=InkWell(key:widget.actionKey,borderRadius:widget.borderRadius,onTap:widget.onTap,
      onFocusChange:(value){if(focused!=value)setState(()=>focused=value);},child:widget.child);
    // Merge the heading's existing shortcut tooltip into the same button
    // node, rather than reporting it as an unrelated semantic ancestor.
    return MergeSemantics(child:Semantics(button:true,enabled:enabled,focusable:enabled,
      focused:enabled&&focused,child:widget.tooltip==null?ink:
        Tooltip(message:widget.tooltip!,child:ink)));
  }
}

extension _Gallery on _StudioState {
  Widget homeActions(BuildContext ctx){
    final scheme=Theme.of(ctx).colorScheme;
    final theme=Theme.of(ctx).textTheme;
    Widget action({required String key,required String label,required String detail,
      required IconData icon,required VoidCallback? onTap,bool primary=false,String? command}){
      final enabled=onTap!=null;
      final tinted=primary&&!highContrast&&!_oled;
      final foreground=enabled&&(_desktop||primary)?_regularAccentInk:scheme.onSurfaceVariant;
      final quiet=!_desktop&&!primary&&!highContrast;
      final visual=ConstrainedBox(
          constraints:const BoxConstraints(minHeight:72),
          child:Padding(padding:_desktop?_WinSpace.panelInsets:const EdgeInsets.all(10),
            child:Row(children:[
              Container(width:34,height:34,alignment:Alignment.center,
                decoration:BoxDecoration(color:quiet?Colors.transparent:primary&&enabled?scheme.primary:_interactive,
                  borderRadius:_desktop?_desktopControlRadius:BorderRadius.circular(11)),
                child:_StudioIcon(icon,color:primary&&enabled?scheme.onPrimary:foreground,size:22)),
              const SizedBox(width:8),
              Expanded(child:Column(mainAxisSize:MainAxisSize.min,
                crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(tr(label),style:theme.titleSmall?.copyWith(
                    color:enabled?scheme.onSurface:scheme.onSurfaceVariant)),
                  const SizedBox(height:2),
                  Text(tr(detail),style:theme.bodySmall?.copyWith(fontSize:12)),
                ])),
            ])));
      final content=_desktop?_WindowsHomeActionButton(onTap:onTap,child:visual):
        InkWell(onTap:onTap,child:visual);
      final tile=Material(
        key:ValueKey(key),
        color:tinted?_regularWash:surface,
        shape:RoundedRectangleBorder(borderRadius:_artworkRadius,
          side:BorderSide(color:quiet?Colors.transparent:primary&&enabled?scheme.primary.withAlpha(highContrast?255:105):_regularHairline)),
        clipBehavior:Clip.antiAlias,
        child:content,
      );
      // The custom creation tile is an actionable button, not a heading
      // followed by unrelated text. Keep its detail available to TalkBack.
      if(!_desktop)return Semantics(key:ValueKey('$key-semantics'),
        container:true,button:true,enabled:enabled,label:tr(label),hint:tr(detail),
        excludeSemantics:true,onTap:onTap,child:tile);
      return command==null?tile:desktopCommandHint(label,command,tile,enabled:enabled);
    }
    final photo=action(key:'home-choose-photo',label:'Choose photo',detail:'Single photo',
      icon:Icons.add_photo_alternate_outlined,primary:true,command:'open',
      onTap:(!homeVisualReady&&(picking||busy))||(returningHome&&!homeReturnPrepared)?null:catalog.isEmpty?load:pick);
    final collage=action(key:'home-create-collage',label:'Create collage',detail:'2–12 photos',
      icon:Icons.dashboard_outlined,command:'collage',onTap:(!homeVisualReady&&(picking||busy))||(returningHome&&!homeReturnPrepared)||catalog.isEmpty?null:createCollage);
    return LayoutBuilder(builder:(context,constraints){
      final scaler=MediaQuery.textScalerOf(context);
      final scale=scaler.scale(17)/17;
      // Keep the normal phone and Windows layouts unchanged. Enlarged
      // Android labels normally need a vertical pair, but avoid spending
      // two rows on creation when a wider touch viewport can fit both.
      bool expandedPairFits(){
        if(_desktop||constraints.maxWidth<300*scale)return false;
        // Same horizontal padding, icon and gap as the actual action tile.
        final textWidth=(constraints.maxWidth-_artworkGap)/2-20-34-8;
        final defaults=DefaultTextStyle.of(context).style;
        bool fits(String label,TextStyle? style){
          final painter=TextPainter(text:TextSpan(text:tr(label),style:defaults.merge(style)),
            textDirection:Directionality.of(context),textScaler:scaler,
            locale:Localizations.maybeLocaleOf(context),maxLines:2)..layout(maxWidth:textWidth);
          final result=!painter.didExceedMaxLines;
          painter.dispose();
          return result;
        }
        final detail=theme.bodySmall?.copyWith(fontSize:12);
        return fits('Choose photo',theme.titleSmall)&&fits('Create collage',theme.titleSmall)&&
          fits('Single photo',detail)&&fits('2–12 photos',detail);
      }
      if(constraints.maxWidth<300||(scale>1.3&&!expandedPairFits())){
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          photo,const SizedBox(height:8),collage,
        ]);
      }
      return IntrinsicHeight(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Expanded(child:photo),SizedBox(width:_artworkGap),Expanded(child:collage),
      ]));
    });
  }

  Future<void> fullPreview({bool immersive=false})async{
    if(!ready||!editing)return;
    final frame=editorFrame;
    if(frame!=null)await openPage<void>(context,_GalleryPreview(frame,
      fromEditor:!motionConserve&&_decorativeMotionEnabled(context),conserveMotion:motionConserve,
      immersive:immersive&&!MediaQuery.accessibleNavigationOf(context)),conserveMotion:motionConserve);
  }
}

/// The library toolbar offers a fast way back to the first visible row.
/// Use a jump rather than animating past dozens of lazy-loaded thumbnails.
class _LibraryBackToTop extends StatelessWidget {
  final ScrollController scroll;
  final bool enabled;
  const _LibraryBackToTop({required this.scroll,required this.enabled,super.key});
  @override Widget build(BuildContext context)=>AnimatedBuilder(
    animation:scroll,builder:(ctx,_){
      if(!scroll.hasClients||!scroll.position.hasContentDimensions||
        scroll.offset<math.max(1.0,scroll.position.viewportDimension))return const SizedBox.shrink();
      return IconButton(
        tooltip:tr('Back to top'),onPressed:enabled?(){if(scroll.hasClients)scroll.jumpTo(0);}:null,
        icon:const _StudioIcon(Icons.vertical_align_top_rounded));
    });
}

/// A full library grid preserves its first browsed item when its row size or
/// column count changes (rotation, split screen, accessibility text size).
/// Normal scrolling, filtering and explicit back-to-top do not use this path.
class _LibraryGridAnchor {
  ({int columns,double stride})? _geometry;
  ({int index,double fraction})? _pending;
  int _epoch=0;
  void cancel(){_pending=null;_epoch++;}
  ({int index,double fraction})? _browsing(ScrollController scroll,
      ({int columns,double stride}) geometry){
    if(_pending!=null)return _pending;
    if(!scroll.hasClients||!scroll.position.hasContentDimensions)return null;
    final offset=scroll.offset.clamp(0.0,scroll.position.maxScrollExtent).toDouble();
    // Stay at the start when fresh items are inserted there.
    if(offset<=.5)return null;
    final row=offset/geometry.stride;
    return (index:row.floor()*geometry.columns,fraction:row-row.floor());
  }
  void _restore(ScrollController scroll,({int index,double fraction}) anchor){
    _pending=anchor;
    final epoch=++_epoch;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(epoch!=_epoch)return;
      _pending=null;
      final geometry=_geometry;
      if(geometry==null||!scroll.hasClients||!scroll.position.hasContentDimensions)return;
      final target=(anchor.index~/geometry.columns+anchor.fraction)*geometry.stride;
      final clamped=target.clamp(0.0,scroll.position.maxScrollExtent).toDouble();
      if((scroll.offset-clamped).abs()>.01)scroll.jumpTo(clamped);
    });
  }
  void layout(ScrollController scroll,int columns,double stride){
    final next=(columns:columns,stride:stride),previous=_geometry;
    if(previous==next)return;
    _geometry=next;
    // A simultaneous index update already reserved a post-layout anchor;
    // use the newly measured geometry when that restore runs.
    if(previous==null||_pending!=null)return;
    final anchor=_browsing(scroll,previous);
    if(anchor!=null)_restore(scroll,anchor);
  }
  // The Gallery and grid share record identities. Prefer the remembered
  // focused item when its row is still visible; otherwise begin at a visible
  // row (including a tall card which cannot fit entirely in the viewport).
  int? visibleIndex(ScrollController scroll,int count,int preferred,{required double padding,required double gap}){
    final geometry=_geometry;
    if(count==0||geometry==null||!scroll.hasClients||!scroll.position.hasContentDimensions)return null;
    final viewport=scroll.position.viewportDimension;
    if(viewport<=0)return null;
    final offset=scroll.offset.clamp(0.0,scroll.position.maxScrollExtent).toDouble();
    final height=geometry.stride-gap,last=(count-1)~/geometry.columns;
    double overlap(int row){
      final top=padding+row*geometry.stride;
      return math.max(0.0,math.min(top+height,offset+viewport)-math.max(top,offset));
    }
    if(preferred>=0&&preferred<count&&overlap(preferred~/geometry.columns)>=math.min(height,viewport)-.5){
      return preferred;
    }
    final first=((offset-padding)/geometry.stride).ceil().clamp(0,last);
    if(overlap(first)>=height-.5)return first*geometry.columns;
    final nearest=((offset+viewport/2-padding-height/2)/geometry.stride).round().clamp(0,last);
    return nearest*geometry.columns;
  }

  // Keep the grid's previous viewport if the focused card fits there.
  // Otherwise reveal that row, or centre a card taller than the available
  // height, using the latest column geometry after the grid is laid out.
  double revealIndexOffset(ScrollController scroll,double remembered,int index,{required double padding,required double gap}){
    final pos=scroll.position,geometry=_geometry;
    var target=remembered.clamp(0.0,pos.maxScrollExtent).toDouble();
    if(index>=0&&geometry!=null&&pos.hasContentDimensions){
      final height=geometry.stride-gap,top=padding+(index~/geometry.columns)*geometry.stride;
      final bottom=top+height,viewport=pos.viewportDimension;
      if(height>viewport){
        if(top>target||bottom<target+viewport)target=top+(height-viewport)/2;
      }else if(top<target){
        target=top-padding;
      }else if(bottom>target+viewport){
        target=bottom+padding-viewport;
      }
    }
    return target.clamp(0.0,pos.maxScrollExtent).toDouble();
  }

  /// Preserve the first visible photo rather than its old numeric index.
  /// If it vanished, prefer the next surviving neighbour, then the previous.
  void remap(ScrollController scroll,List<String> before,List<String> after){
    final geometry=_geometry;
    if(geometry==null||before.isEmpty||after.isEmpty||listEquals(before,after))return;
    final anchor=_browsing(scroll,geometry);
    if(anchor==null)return;
    final first=anchor.index.clamp(0,before.length-1);
    final destinations={for(var i=0;i<after.length;i++)after[i]:i};
    int? target;
    for(var i=first;i<before.length&&target==null;i++)target=destinations[before[i]];
    for(var i=first-1;i>=0&&target==null;i--)target=destinations[before[i]];
    _restore(scroll,(index:target??first.clamp(0,after.length-1),fraction:anchor.fraction));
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
  final bool enabled,projects,animate;
  final int columns;
  final IndexedWidgetBuilder itemBuilder;
  const _HomeArtworkShelf({super.key,required this.storageId,required this.ids,required this.bookmark,
    required this.tileWidth,required this.height,required this.enabled,required this.itemBuilder,required this.animate,this.projects=true,this.columns=0});
  @override State<_HomeArtworkShelf> createState()=>_HomeArtworkShelfState();
}

// Windows wheel and trackpad bursts can keep ScrollAwareImageProvider
// postponing uncached frames. Keep the platform's normal scrolling behaviour.
class _ArtworkGridPhysics extends ScrollPhysics {
  const _ArtworkGridPhysics({super.parent});
  @override _ArtworkGridPhysics applyTo(ScrollPhysics? ancestor)=>
    _ArtworkGridPhysics(parent:buildParent(ancestor));
  @override bool recommendDeferredLoading(double velocity,ScrollMetrics metrics,BuildContext context)=>false;
}

SliverGridDelegateWithFixedCrossAxisCount _homeGrid(int columns,double height)=>
  SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:columns,mainAxisExtent:height,
    mainAxisSpacing:_artworkGap,crossAxisSpacing:_artworkGap);

class _HomeArtworkShelfState extends State<_HomeArtworkShelf> {
  double get gap=>_artworkGap;
  late final ScrollController scroll;
  bool restoring=true;
  int restoreEpoch=0;
  double get stride=>widget.tileWidth+gap;
  double get savedOffset{
    if(widget.columns==0)return widget.bookmark.offset(widget.storageId,widget.ids,stride);
    final index=widget.bookmark.offset(widget.storageId,widget.ids,1);
    return ((index.floor()~/widget.columns)+(index-index.floor()))*(widget.height+gap);
  }
  @override void initState(){
    super.initState();
    scroll=ScrollController(initialScrollOffset:savedOffset,keepScrollOffset:false,onAttach:(_){
      _restore();
    })..addListener(_remember);
  }
  void _remember(){
    if(restoring||!scroll.hasClients||!scroll.position.hasContentDimensions)return;
    final pos=scroll.position;
    final offset=pos.pixels.clamp(0.0,pos.maxScrollExtent).toDouble();
    if(widget.columns>0){
      final row=offset/(widget.height+gap);
      widget.bookmark.remember(widget.storageId,widget.ids,
        row.floor()*widget.columns+(row-row.floor()),1);
    }else{
      widget.bookmark.remember(widget.storageId,widget.ids,offset,stride);
    }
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
    if(old.columns!=widget.columns||old.tileWidth!=widget.tileWidth||old.storageId!=widget.storageId||
      !listEquals(old.ids,widget.ids))_restore();
  }
  @override void dispose(){scroll.removeListener(_remember);scroll.dispose();super.dispose();}
  void advance(int direction){
    if(!scroll.hasClients||!scroll.position.hasContentDimensions)return;
    final pos=scroll.position,stride=widget.tileWidth+gap;
    final page=math.max(1,((pos.viewportDimension+gap+.01)/stride).floor());
    final target=(pos.pixels+direction*page*stride).clamp(0.0,pos.maxScrollExtent).toDouble();
    final duration=widget.animate?_motion(context,_Motion.normal):Duration.zero;
    if(duration==Duration.zero)scroll.jumpTo(target);
    else scroll.animateTo(target,duration:duration,curve:_Motion.settle);
  }
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(ctx,box){
    final stride=widget.tileWidth+gap;
    if(widget.columns>0){
      final grid=GridView.builder(
        key:ValueKey(widget.projects?'home-project-gallery':'home-saved-gallery'),
        controller:scroll,primary:false,
        physics:_desktop?const _ArtworkGridPhysics():null,
        cacheExtent:widget.height,
        padding:const EdgeInsetsDirectional.only(end:_WinSpace.panel,bottom:_WinSpace.panel),
        gridDelegate:_homeGrid(widget.columns,widget.height),
        itemCount:widget.count,itemBuilder:widget.itemBuilder);
      if(!_desktop)return grid;
      // A long artwork shelf needs a persistent, draggable scroll cue, even
      // before the first wheel movement. The existing 12 px trailing gutter
      // keeps the thumb off the artwork; own exactly one scrollbar rather
      // than also asking desktop ScrollBehavior to build its automatic one.
      return Scrollbar(
        key:ValueKey(widget.projects?'windows-home-project-scrollbar':'windows-home-saved-scrollbar'),
        controller:scroll,thumbVisibility:true,interactive:true,
        thickness:8,radius:const Radius.circular(4),
        scrollbarOrientation:Directionality.of(ctx)==TextDirection.rtl?
          ScrollbarOrientation.left:ScrollbarOrientation.right,
        child:ScrollConfiguration(
          behavior:ScrollConfiguration.of(ctx).copyWith(scrollbars:false),
          child:grid));
    }
    final maxOffset=math.max(0.0,widget.count*stride-gap-box.maxWidth);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      SizedBox(key:ValueKey(widget.projects?'home-project-gallery':'home-saved-gallery'),height:widget.height,
        child:ListView.separated(
          key:ValueKey('home-artwork-scroll-${widget.storageId}'),
          controller:scroll,scrollDirection:Axis.horizontal,
          itemCount:widget.count,separatorBuilder:(_,i)=>SizedBox(width:gap),
          itemBuilder:(ctx,i){
            final tile=SizedBox(width:widget.tileWidth,child:widget.itemBuilder(ctx,i));
            return widget.enabled&&widget.animate&&!highContrast&&_decorativeMotionEnabled(ctx)?
              _TouchPrint(tile):tile;
          })),
      if(maxOffset>.5)AnimatedBuilder(animation:scroll,builder:(ctx,_){
        final offset=scroll.hasClients&&scroll.position.hasContentDimensions?
          scroll.offset.clamp(0.0,maxOffset).toDouble():0.0;
        // Include partially visible images; a tiny floating-point difference
        // at an exact boundary should not count a completely hidden image.
        final first=((offset+gap+.01)/stride).floor().clamp(0,widget.count-1)+1;
        final last=((offset+box.maxWidth-.01)/stride).ceil().clamp(first,widget.count);
        return _HomeShelfPager(projects:widget.projects,first:first,last:last,count:widget.count,
          accessibleRange:!_desktop,
          onPrevious:widget.enabled&&offset>.5?()=>advance(-1):null,
          onNext:widget.enabled&&offset<maxOffset-.5?()=>advance(1):null);
      }),
    ]);
  });
}

// Also used in the read-only Home guide: the actual range and full-size
// navigation targets communicate that the artwork strip can be browsed.
class _HomeShelfPager extends StatelessWidget{
  final bool projects,accessibleRange;
  final int first,last,count;
  final VoidCallback? onPrevious,onNext;
  const _HomeShelfPager({required this.projects,required this.first,required this.last,
    required this.count,required this.onPrevious,required this.onNext,this.accessibleRange=false});
  @override Widget build(BuildContext context){
    final range=Text('$first–$last / $count',
      key:ValueKey(projects?'home-recent-range':'home-saved-range'),style:Theme.of(context).textTheme.bodySmall);
    // Keep the compact painted count and its geometry, but make its meaning
    // readable with the existing translated range format. This is not a live
    // region: dragging the shelf should not announce every intermediate range.
    return Row(children:[
      Expanded(child:accessibleRange?Semantics(container:true,excludeSemantics:true,
        label:trFormat('{current} of {total}',{'current':'$first–$last','total':count}),
        child:range):range),
      IconButton(key:ValueKey(projects?'home-recent-previous':'home-saved-previous'),
        tooltip:tr(projects?'Previous projects':'Previous photos'),onPressed:onPrevious,
        icon:const _StudioIcon(Icons.chevron_left_rounded)),
      IconButton(key:ValueKey(projects?'home-recent-next':'home-saved-next'),
        tooltip:tr(projects?'Next projects':'Next photos'),onPressed:onNext,
        icon:const _StudioIcon(Icons.chevron_right_rounded)),
    ]);
  }
}

final _proofFlight = Object();

// A quiet glass-like backing leaves a hint of the inspected artwork visible
// while keeping white glyphs legible even over white, without a blur layer.
ButtonStyle _galleryChromeStyle()=>IconButton.styleFrom(
  foregroundColor:Colors.white,backgroundColor:highContrast?Colors.black:const Color(0xb8000000),
  shape:const CircleBorder(),side:BorderSide(color:Colors.white.withAlpha(highContrast?255:72),
    width:highContrast?2:1));

class _GalleryPreview extends StatefulWidget{
  final _ProofFrame image;
  final bool fromEditor,immersive,conserveMotion;
  const _GalleryPreview(this.image,{this.fromEditor=false,this.immersive=false,this.conserveMotion=false});
  @override State<_GalleryPreview> createState()=>_GalleryPreviewState();
}
class _GalleryPreviewState extends State<_GalleryPreview> with SingleTickerProviderStateMixin{
  bool focusHighlight=false;
  late bool controls=!widget.immersive;
  var transform=TransformationController();
  final artworkKey=GlobalKey();
  int resetTicket=0;
  bool resetting=false;
  Matrix4Tween? resetTween;
  late final AnimationController resetMotion=AnimationController(vsync:this)..addListener((){
    final value=resetMotion.value;
    transform.value=value>=1?Matrix4.identity():resetTween!.transform(_Motion.settle.transform(value));
    if(value>=1){
      resetting=false;
      if(mounted&&!_desktop)setState((){});
    }
  });
  bool get animate=>!_visualMotionConserve(context,widget.conserveMotion)&&_decorativeMotionEnabled(context);
  void stopReset(){
    resetTicket++;
    resetting=false;
    if(resetMotion.isAnimating)resetMotion.stop();
  }
  void resetZoom(){
    stopReset();
    final previous=transform,start=Matrix4.copy(transform.value),ticket=resetTicket;
    final duration=animate?const Duration(milliseconds:_Motion.normal):Duration.zero;
    resetting=duration!=Duration.zero&&!start.isIdentity();
    // Isolate old gesture inertia before easing the same proof back to fit.
    // Retain its Hero and texture/image subtree when the viewer changes.
    setState(()=>transform=TransformationController(resetting?start:Matrix4.identity()));
    WidgetsBinding.instance.addPostFrameCallback((_)=>previous.dispose());
    if(!resetting)return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||ticket!=resetTicket)return;
      if(!animate){stopReset();transform.value=Matrix4.identity();return;}
      resetTween=Matrix4Tween(begin:start,end:Matrix4.identity());
      resetMotion.duration=duration;
      resetMotion.forward(from:0);
    });
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(resetting&&!animate){stopReset();transform.value=Matrix4.identity();}
  }
  Size? viewportSize;
  Rect fittedProof(Size size){
    final width=math.min(size.width,size.height*.75);
    return Rect.fromCenter(center:size.center(Offset.zero),width:width,height:width/.75);
  }
  void resizeProof(Size size){
    final previous=viewportSize;
    viewportSize=size;
    if(previous==null||previous==size||previous.isEmpty||size.isEmpty)return;
    if(resetting){
      stopReset();transform.value=Matrix4.identity();
      // The semantics node is above this layout callback. Refresh its
      // available zoom commands after the resized proof has fitted.
      if(!_desktop)WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)setState((){});});
      return;
    }
    final scale=transform.value.getMaxScaleOnAxis();
    if(scale<=1){transform.value=Matrix4.identity();return;}
    // InteractiveViewer stores a translation in logical pixels of its
    // old scene. Centre the same point of the fitted artwork in the new
    // scene, then respect the viewer's zero boundary margin.
    final old=fittedProof(previous),next=fittedProof(size);
    final focus=transform.toScene(previous.center(Offset.zero));
    final normalized=Offset((focus.dx-old.left)/old.width,(focus.dy-old.top)/old.height);
    final target=next.topLeft+Offset(normalized.dx*next.width,normalized.dy*next.height);
    final shift=size.center(Offset.zero)-target*scale;
    transform.value=Matrix4.identity()
      ..translate(shift.dx.clamp(size.width*(1-scale),0.0),
          shift.dy.clamp(size.height*(1-scale),0.0))
      ..scale(scale);
  }
  bool get accessibleVisit=>mounted&&!_desktop&&ModalRoute.isCurrentOf(context)==true;
  void accessibleZoom(double factor){
    final size=viewportSize;
    if(!accessibleVisit||size==null||size.isEmpty)return;
    final old=transform.value.getMaxScaleOnAxis();
    final scale=(old*factor).clamp(1.0,10.0).toDouble();
    if((scale-old).abs()<.001)return;
    stopReset();
    final previous=transform;
    final focus=previous.toScene(size.center(Offset.zero));
    final shift=size.center(Offset.zero)-focus*scale;
    // Replace only the gesture controller (as for Reset) so old pointer
    // inertia cannot change an accessibility-inspected position.
    setState(()=>transform=TransformationController(Matrix4.identity()
      ..translate(shift.dx.clamp(size.width*(1-scale),0.0),
          shift.dy.clamp(size.height*(1-scale),0.0))
      ..scale(scale)));
    WidgetsBinding.instance.addPostFrameCallback((_)=>previous.dispose());
  }
  Map<semantics.CustomSemanticsAction,VoidCallback>? accessibleZoomActions(){
    if(!accessibleVisit)return null;
    final scale=transform.value.getMaxScaleOnAxis();
    return {
      if(scale<9.999)semantics.CustomSemanticsAction(label:tr('Zoom in')):()=>accessibleZoom(2),
      if(scale>1.001)semantics.CustomSemanticsAction(label:tr('Zoom out')):()=>accessibleZoom(.5),
      if(scale>1.001)semantics.CustomSemanticsAction(label:tr('Reset zoom')):(){
        if(accessibleVisit)resetZoom();
      },
    };
  }
  void toggleControls()=>setState(()=>controls=!controls);
  @override void dispose(){resetMotion.dispose();transform.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>_desktopActions(Scaffold(backgroundColor:Colors.black,
    body:Stack(fit:StackFit.expand,children:[
      Semantics(key:_desktop?null:const ValueKey('android-fullscreen-proof-semantics'),
        container:true,button:true,label:tr(controls?'Hide controls':'Show controls'),
        customSemanticsActions:accessibleZoomActions(),onTap:toggleControls,child:FocusableActionDetector(
          onShowFocusHighlight:(visible)=>setState(()=>focusHighlight=visible),
          shortcuts:const {
            SingleActivator(LogicalKeyboardKey.enter):ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.space):ActivateIntent(),
          },
          actions:{ActivateIntent:CallbackAction<ActivateIntent>(onInvoke:(_){toggleControls();return null;})},
          child:DecoratedBox(position:DecorationPosition.foreground,
            decoration:BoxDecoration(border:Border.all(width:2,
              color:focusHighlight?Colors.white:Colors.transparent)),
            child:GestureDetector(onTap:toggleControls,excludeFromSemantics:true,
              child:LayoutBuilder(builder:(_,box){
                final size=box.biggest;
                resizeProof(size);
                // Cancel any in-flight pan inertia using old viewport
                // coordinates without resetting the rebased controller.
                return Listener(onPointerDown:(_)=>stopReset(),child:InteractiveViewer(
                  key:ValueKey((size,transform)),transformationController:transform,maxScale:10,
                  onInteractionEnd:_desktop?null:(_){if(mounted)setState((){});},
                  child:Center(child:KeyedSubtree(key:artworkKey,child:widget.fromEditor
                    ?Hero(tag:_proofFlight,flightShuttleBuilder:(_,__,___,____,_____)=>widget.image.image(),
                      child:AspectRatio(aspectRatio:.75,child:widget.image.image()))
                    :AspectRatio(aspectRatio:.75,child:widget.image.image())))));
              }))))),
      SafeArea(child:Align(alignment:Alignment.topCenter,child:ExcludeFocus(excluding:!controls,
        child:ExcludeSemantics(excluding:!controls,child:IgnorePointer(ignoring:!controls,
          child:AnimatedOpacity(opacity:controls?1:0,
            duration:_visualMotionConserve(context,widget.conserveMotion)?Duration.zero:_motion(context,controls?_Motion.normal:_Motion.fast),
            curve:_Motion.settle,
            child:Padding(padding:const EdgeInsets.all(12),child:Row(
              mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
                IconButton.filled(tooltip:tr('Close'),style:_galleryChromeStyle(),onPressed:()=>Navigator.pop(context),icon:const _StudioIcon(Icons.close_outlined)),
                IconButton.filled(tooltip:tr('Reset zoom'),style:_galleryChromeStyle(),onPressed:resetZoom,
                  icon:const _StudioIcon(Icons.fit_screen_outlined)),
              ])))))))),
    ])),{
      (controls?'Hide controls':'Show controls'):toggleControls,
      'Reset zoom':resetZoom,
      'Close':()=>Navigator.pop(context),
    });
}


// The Windows host reads thumbnails serially. Keep cold requests in the
// mounted grid until the host has capacity. A skipped row never enters the
// native FIFO or displaces a completed image from the byte cache.
class _ThumbnailQueue {
  // MemoryImage keys compare the byte object by identity. Reuse it while
  // Flutter still holds a decoded frame without pinning a second RAM cache.
  final warm=<String,WeakReference<Uint8List>>{};
  void evicted(String id,Uint8List? bytes){
    if(!_desktop||bytes==null)return;
    warm[id]=WeakReference(bytes);
    while(warm.length>PaintingBinding.instance.imageCache.maximumSize&&warm.isNotEmpty){
      warm.remove(warm.keys.first);
    }
  }
  final _waiting=<_WaitingThumbnailState>{};
  bool _busy=false;

  Widget tile(String id,{required bool cached,required Future<Uint8List?> Function() read,
      required Widget Function(Future<Uint8List?>) paint}){
    if(!_desktop||cached||warm[id]?.target!=null)return paint(read());
    return _WaitingThumbnail(key:ValueKey((this,id)),queue:this,read:read,paint:paint);
  }

  void _pump(){
    if(_busy||_waiting.isEmpty)return;
    final tile=_waiting.first;
    _waiting.remove(tile);
    _busy=true;
    final request=Future<Uint8List?>.sync(tile.widget.read);
    tile.result.complete(request);
    void release(){_busy=false;_pump();}
    unawaited(request.then<void>((_)=>release(),onError:(Object _,StackTrace __)=>release()));
  }
}

class _WaitingThumbnail extends StatefulWidget{
  final _ThumbnailQueue queue;
  final Future<Uint8List?> Function() read;
  final Widget Function(Future<Uint8List?>) paint;
  const _WaitingThumbnail({required super.key,required this.queue,required this.read,required this.paint});
  @override State<_WaitingThumbnail> createState()=>_WaitingThumbnailState();
}

class _WaitingThumbnailState extends State<_WaitingThumbnail>{
  var result=Completer<Uint8List?>();
  void enqueue(){
    widget.queue._waiting.add(this);
    widget.queue._pump();
  }
  @override void initState(){super.initState();enqueue();}
  @override void didUpdateWidget(_WaitingThumbnail old){
    super.didUpdateWidget(old);
    // A cache hit bypasses this widget. A second miss for an admitted
    // tile means its entry was evicted or explicitly removed for retry.
    if(result.isCompleted){result=Completer<Uint8List?>();enqueue();}
  }
  @override void dispose(){widget.queue._waiting.remove(this);super.dispose();}
  @override Widget build(BuildContext context)=>widget.paint(result.future);
}

/// Keep completed thumbnails at the original cache limits. A short scroll
/// reversal can also reuse up to eight recently evicted *pending* requests,
/// without retaining completed preview bytes outside the main cache.
class _SavedThumbnailRequest {
  final Future<Uint8List?> future;
  bool pending;
  Uint8List? bytes;
  int? paintedWidth;
  _SavedThumbnailRequest(this.future,{this.pending=true,this.bytes});
}
class _SavedThumbnailCache {
  final queue=_ThumbnailQueue();
  final int limit;
  _SavedThumbnailCache(this.limit);
  final _entries=<String,_SavedThumbnailRequest>{};
  final _evicted=<String,_SavedThumbnailRequest>{};
  static const pendingLimit=8;

  Future<Uint8List?>? operator [](String name)=>_entries[name]?.future;
  bool containsKey(String name)=>_entries.containsKey(name);
  // These are references to the same immutable bytes already held by the
  // bounded request, plus one last successfully decoded width. A cache hit
  // must not briefly revert to a loading plate on a new presentation.
  Uint8List? readyBytes(String name)=>_entries[name]?.bytes;
  int? paintedWidth(String name)=>_entries[name]?.paintedWidth;
  void recordPaint(String name,Uint8List bytes,int width){
    final entry=_entries[name];
    if(entry!=null&&identical(entry.bytes,bytes))entry.paintedWidth=width;
  }
  void seed(String name,Uint8List bytes){
    if(_entries.containsKey(name)||_evicted.containsKey(name))return;
    _entries[name]=_SavedThumbnailRequest(Future<Uint8List?>.value(bytes),pending:false,bytes:bytes);
    trim();
  }
  Future<Uint8List?> load(String name,bool stars,{String? identity}){
    final key=identity??name;
    final bytes=queue.warm.remove(key)?.target;
    var entry=_entries.remove(key)??_evicted.remove(key);
    if(entry==null&&bytes!=null){
      entry=_SavedThumbnailRequest(Future.value(bytes),pending:false,bytes:bytes);
    }
    if(entry==null){
      final request=bridge.invokeMethod<Uint8List>('thumb',{'name':name,'stars':stars});
      final created=_SavedThumbnailRequest(request);
      entry=created;
      // Settling never repopulates an evicted cache entry, even after a
      // revision change or retry. In either result path drop any retained handle.
      void settled(){
        created.pending=false;
        if(identical(_evicted[key],created))_evicted.remove(key);
      }
      unawaited(request.then<void>((bytes){
        if(bytes!=null&&bytes.isNotEmpty)created.bytes=bytes;
        settled();
      },onError:(Object _,StackTrace __)=>settled()));
    }
    _entries[key]=entry;
    trim();
    return entry.future;
  }
  void trim(){
    while(_entries.length>limit){
      final key=_entries.keys.first;
      final item=_entries.remove(key)!;
      queue.evicted(key,item.bytes);
      if(item.pending){
        _evicted[key]=item;
        while(_evicted.length>pendingLimit){_evicted.remove(_evicted.keys.first);}
      }
    }
  }
  void remove(String name){queue.warm.remove(name);_entries.remove(name);_evicted.remove(name);}
  void retain(Set<String> names){
    queue.warm.removeWhere((name,_)=>!names.contains(name));
    _entries.removeWhere((name,_)=>!names.contains(name));
    _evicted.removeWhere((name,_)=>!names.contains(name));
  }
  void clear(){queue.warm.clear();_entries.clear();_evicted.clear();}
}

// Only mounted failed tiles request a source. Keep full PNGs out of
// the thumbnail caches and bound both dimensions of the decoded image.
class _DesktopThumbnailSource extends StatefulWidget{
  final Object source;
  final Widget failure;
  final int width;
  final Object revision;
  const _DesktopThumbnailSource(this.source,this.width,this.failure,{required this.revision,required super.key});
  @override State<_DesktopThumbnailSource> createState()=>_DesktopThumbnailSourceState();
}
class _RecoveryRequest {
  int users=0;
  late final Future<Uint8List?> future;
}
class _DesktopThumbnailSourceState extends State<_DesktopThumbnailSource>{
  // The primary future identifies a shelf revision. Let its recovery bytes
  // expire with it, and skip queued work if every interested tile has left.
  static final _recoveries=Expando<_RecoveryRequest>();
  static Future<void> _tail=Future<void>.value();
  late _RecoveryRequest entry;
  late Future<Uint8List?> request;
  @override void initState(){
    super.initState();
    final revision=widget.revision;
    final existing=_recoveries[revision];
    if(existing!=null){
      entry=existing;
    }else{
      final source=widget.source,edge=(widget.width*4/3).ceil();
      final created=_RecoveryRequest();
      entry=created;
      _recoveries[revision]=created;
      created.future=_tail.then((_)async{
        if(created.users==0)return null;
        return bridge.invokeMethod<Uint8List>('desktopThumbnailSource',{'source':source,'edge':edge});
      });
      void discard(){if(identical(_recoveries[revision],created))_recoveries[revision]=null;}
      _tail=created.future.then<void>((bytes){
        if(bytes==null||bytes.isEmpty)discard();
      },onError:(Object _,StackTrace __)=>discard());
    }
    entry.users++;
    request=entry.future;
  }
  @override void dispose(){entry.users--;super.dispose();}
  @override Widget build(BuildContext context)=>FutureBuilder<Uint8List?>(
    future:request,builder:(_,snapshot){
      if(snapshot.connectionState!=ConnectionState.done)
        return const Center(child:_StudioIcon(Icons.hourglass_empty_rounded));
      final bytes=snapshot.data;
      if(bytes==null||bytes.isEmpty)return widget.failure;
      return Image(image:ResizeImage(MemoryImage(bytes),width:widget.width,
        height:(widget.width*4/3).ceil(),policy:ResizeImagePolicy.fit),
        fit:BoxFit.contain,excludeFromSemantics:true,errorBuilder:(_,__,___)=>widget.failure);
    });
}

/// A failed thumbnail never prevents opening the original saved photo.
class _SavedPhotoPreview extends StatelessWidget{
  final Object? recoverySource;
  final Future<Uint8List?> thumbnail;
  final int decodeWidth;
  final VoidCallback? retry;
  final Key retryKey;
  final AlignmentGeometry retryAlignment;
  final Uint8List? initialBytes;
  final int? warmDecodeWidth;
  final void Function(Uint8List,int)? onDecoded;
  const _SavedPhotoPreview({this.recoverySource,required this.thumbnail,required this.decodeWidth,
    required this.retry,required this.retryKey,this.retryAlignment=Alignment.bottomRight,this.initialBytes,
    this.warmDecodeWidth,this.onDecoded});
  @override Widget build(BuildContext context)=>FutureBuilder<Uint8List?>(future:thumbnail,initialData:initialBytes,
    builder:(_,state){
      const waiting=Center(child:_StudioIcon(Icons.hourglass_empty_rounded));
      Widget failure()=>Stack(fit:StackFit.expand,children:[
        const Center(child:_StudioIcon(Icons.broken_image_outlined)),
        Align(alignment:retryAlignment,child:IconButton(key:retryKey,
          tooltip:tr('Retry thumbnail'),onPressed:retry,icon:const _StudioIcon(Icons.refresh_rounded))),
      ]);
      Widget unavailable()=>_desktop&&recoverySource!=null?
        _DesktopThumbnailSource(recoverySource!,decodeWidth,failure(),revision:thumbnail,key:ObjectKey(thumbnail)):failure();
      if(state.connectionState!=ConnectionState.done&&initialBytes==null)
        return waiting;
      final bytes=state.data;
      if(state.hasError||bytes==null||bytes.isEmpty)return unavailable();
      Widget warm(){
        final width=warmDecodeWidth;
        if(width==null||width==decodeWidth)return waiting;
        // MemoryImage and ResizeImage have synchronous keys. Only reuse
        // a painted frame that Flutter still has cached; never launch a
        // second decode merely to serve a fallback after cache eviction.
        final provider=ResizeImage.resizeIfNeeded(width,null,MemoryImage(bytes));
        bool cached=false;
        unawaited(provider.obtainKey(ImageConfiguration.empty).then<void>((key){
          final status=PaintingBinding.instance.imageCache.statusForKey(key);
          cached=!status.pending&&(status.keepAlive||status.live);
        }));
        if(!cached)return waiting;
        return Image(image:provider,fit:BoxFit.contain,excludeFromSemantics:true,
          errorBuilder:(_,__,___)=>waiting,
          frameBuilder:(_,child,frame,__)=>frame==null?waiting:child);
      }
      return Image.memory(bytes,fit:BoxFit.contain,cacheWidth:decodeWidth,
        excludeFromSemantics:true,errorBuilder:(_,__,___)=>unavailable(),
        // Preserve a cached frame of this exact raster while a larger or
        // smaller decode prepares; then paint the requested resolution
        // immediately. No extra native request or crossfade of two photos.
        frameBuilder:(_,child,frame,synchronous){
          if(frame==null)return warm();
          onDecoded?.call(bytes,decodeWidth);
          return child;
        });
    });
}

/// Shared library status and reserved artwork space on first load.
class _HomeLibraryMessage extends StatelessWidget{
  final IconData icon;
  final String title,detail;
  final VoidCallback? retry;
  const _HomeLibraryMessage({super.key,required this.icon,required this.title,required this.detail,this.retry});
  @override Widget build(BuildContext context){
    final error=icon==Icons.error_outline;
    final colors=Theme.of(context).colorScheme;
    final content=Container(padding:EdgeInsets.all(_desktop?_WinSpace.panel:14),
    decoration:BoxDecoration(color:surface,border:Border.all(color:_regularHairline),borderRadius:_artworkRadius),
    child:Row(children:[
      _StudioIcon(icon,size:24,color:error?colors.error:colors.onSurfaceVariant),const SizedBox(width:12),
      Expanded(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr(title),style:Theme.of(context).textTheme.titleSmall),
        const SizedBox(height:3),Text(tr(detail),style:Theme.of(context).textTheme.bodySmall),
        if(retry!=null)TextButton(onPressed:retry,child:Text(tr('Retry'))),
      ])),
    ]));
    return Semantics(liveRegion:true,container:true,
      child:SingleChildScrollView(primary:false,child:content));
  }
}
class _HomeShelfLoading extends StatelessWidget{
  final String label;
  final double tileWidth,height;
  final int columns;
  final bool sent;
  const _HomeShelfLoading({this.columns=0,this.sent=false,super.key,required this.label,required this.tileWidth,required this.height});
  @override Widget build(BuildContext context){
    if(_desktop&&columns>0){
      final animate=_decorativeMotionEnabled(context);
      final grid=LayoutBuilder(builder:(ctx,box)=>ScrollConfiguration(
        behavior:ScrollConfiguration.of(ctx).copyWith(scrollbars:false),
        child:GridView.builder(primary:false,physics:const NeverScrollableScrollPhysics(),
          padding:const EdgeInsetsDirectional.only(end:_WinSpace.panel,bottom:_WinSpace.panel),
          gridDelegate:_homeGrid(columns,height),
          itemCount:columns*(box.maxHeight/(height+_artworkGap)).ceil(),
          itemBuilder:(_,i)=>DecoratedBox(key:ValueKey('windows-loading-tile-$i'),
            decoration:BoxDecoration(color:surface,borderRadius:_artworkRadius,
              border:Border.all(color:_regularHairline)),
            child:Center(child:i==0&&animate?
              const SizedBox.square(dimension:22,child:CircularProgressIndicator(strokeWidth:2)):
              const _StudioIcon(Icons.photo_outlined))))));
      return Semantics(liveRegion:true,label:tr(label),excludeSemantics:true,child:sent?
        Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          ExcludeFocus(child:Opacity(opacity:0,child:TextButton.icon(onPressed:null,
            icon:const _StudioIcon(Icons.history),label:Text(tr('Last export'))))),
          Expanded(child:grid)]):grid);
    }
    return Semantics(liveRegion:true,label:tr(label),excludeSemantics:true,
    child:SizedBox(height:height,child:LayoutBuilder(builder:(ctx,box){
      final width=math.min(tileWidth,box.maxWidth);
      final cards=math.max(1,((box.maxWidth+_artworkGap+.01)/(width+_artworkGap)).floor());
      return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        for(int index=0;index<cards;index++)...[
          if(index!=0)SizedBox(width:_artworkGap),
          Container(width:width,decoration:BoxDecoration(color:surface,
            borderRadius:_artworkRadius,border:Border.all(color:_regularHairline)),
            child:Center(child:index==0&&_decorativeMotionEnabled(ctx)?
              const SizedBox.square(dimension:22,child:CircularProgressIndicator(strokeWidth:2)):
              _StudioIcon(Icons.photo_outlined,color:Theme.of(context).colorScheme.onSurfaceVariant))),
        ],
      ]);
    })));
  }
}

/// A pair of small, revision-scoped caches belongs to Home rather than to
/// its currently mounted tab. Returning to a shelf avoids rereading its list
/// and artwork; changes to the library invalidate them before they are used.
class _HomeSavedCache {
  final bool stars;
  _HomeSavedCache(this.stars);
  int _revision=-1;
  int indexVersion=0;
  Future<List<String>>? _names;
  List<String>? resolved;
  final previews=_SavedThumbnailCache(24);
  final ready=<String,Uint8List>{};
  void _clear(int revision){
    _revision=revision;_names=null;resolved=null;previews.clear();ready.clear();
  }
  Future<List<String>> load(int revision,{bool refresh=false}){
    if(_revision!=revision||refresh)_clear(revision);
    if(_names!=null)return _names!;
    final request=_read();
    _names=request;
    // An old, superseded response must never repopulate a cleared cache.
    unawaited(request.then<void>((files){
      if(identical(_names,request))resolved=files;
    },onError:(Object _,StackTrace __){
      if(identical(_names,request)){_names=null;resolved=null;}
    }));
    return request;
  }
  // The full library already fetched an authoritative index. Adopt it rather
  // than re-reading native storage or showing stale artwork on returning Home.
  // Keep successful cached thumbnails for names still present, and let any
  // superseded request finish without overwriting this newer snapshot.
  bool reconcile(int revision,List<String> files){
    if(_revision!=revision||listEquals(resolved,files))return false;
    final snapshot=List<String>.unmodifiable(files),names=files.toSet();
    previews.retain(names);
    ready.removeWhere((name,_)=>!names.contains(name));
    resolved=snapshot;_names=Future<List<String>>.value(snapshot);
    indexVersion++;
    return true;
  }
  Future<List<String>> _read()async{
    final result=await bridge.invokeListMethod<String>('list',stars);
    if(result==null)throw StateError('Missing saved photo list');
    return List<String>.unmodifiable(result);
  }
  Future<Uint8List?> thumbnail(String name){
    final existing=previews[name];
    final result=previews.load(name,stars);
    if(existing==null){
      ready.removeWhere((key,_)=>!previews.containsKey(key));
      unawaited(result.then<void>((bytes){
        if(identical(previews[name],result)&&bytes!=null&&bytes.isNotEmpty)ready[name]=bytes;
      },onError:(Object _,StackTrace __){}));
    }
    return result;
  }
  // Only completed, successful thumbnails from the current shelf revision are
  // portable. Copy the map so the full library has its own eviction policy.
  Map<String,Uint8List> warmPreviews(int revision)=>_revision==revision?
    Map<String,Uint8List>.of(ready):const {};
  void forgetThumbnail(String name){previews.remove(name);ready.remove(name);}
}

const _otherSentOnly='Direct sends only';
const _otherSentEmpty='Shared images are not added to Sent. Save a prepared photo to Favourites for quick access.';

/// Saved-photo shelf loads only when selected. The complete collection remains
/// available through View all, with the same review and send workflow.
class _HomeSavedPhotos extends StatefulWidget {
  final _StudioState studio;
  final ValueChanged<String> onSelect;
  final bool stars,enabled,otherDevice,animate;
  final double tileWidth;
  final ValueChanged<String> onPhoto;
  final _HomeShelfBookmark bookmark;
  final _HomeSavedCache cache;
  final int revision,columns;
  const _HomeSavedPhotos({required this.studio,this.columns=0,required this.onSelect,super.key,required this.stars,required this.otherDevice,required this.tileWidth,required this.enabled,
    required this.onPhoto,required this.bookmark,required this.cache,required this.revision,required this.animate});
  @override State<_HomeSavedPhotos> createState()=>_HomeSavedPhotosState();
}
class _HomeSavedPhotosState extends State<_HomeSavedPhotos> {
  late Future<List<String>> names;
  @override void initState(){super.initState();names=widget.cache.load(widget.revision);}
  @override void didUpdateWidget(covariant _HomeSavedPhotos old){
    super.didUpdateWidget(old);
    if(old.cache!=widget.cache||old.revision!=widget.revision)names=widget.cache.load(widget.revision);
  }
  void refresh()=>setState(()=>names=widget.cache.load(widget.revision,refresh:true));
  @override Widget build(BuildContext context)=>FutureBuilder<List<String>>(
    future:names,initialData:widget.cache.resolved,builder:(ctx,state){
    if(state.connectionState!=ConnectionState.done&&widget.cache.resolved==null)
      return _HomeShelfLoading(key:const ValueKey('home-saved-loading'),label:'Loading photos',columns:widget.columns,sent:!widget.stars,
        tileWidth:widget.tileWidth,height:widget.tileWidth*4/3);
    if(state.hasError)return _HomeLibraryMessage(icon:Icons.error_outline,
      title:'Could not load photos',detail:'Please try again.',retry:refresh);
    final files=(state.connectionState==ConnectionState.done?state.data:widget.cache.resolved)??[];
    if(files.isEmpty){widget.bookmark.reset();return _HomeLibraryMessage(icon:widget.stars?Icons.favorite_border:Icons.history_outlined,
      title:widget.stars?'No favourites yet':_desktop?'No exported photos yet':'No sent photos yet',
      detail:widget.stars?'Save a favourite from a photo preview.':_desktop?'Photos saved to file appear here.':widget.otherDevice?_otherSentEmpty:'Photos sent to your frame appear here.');}
    final decodeWidth=(widget.tileWidth*MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1,360).toInt();
    final shelf=_GroupedShelf(studio:widget.studio,tab:widget.stars?1:2,revision:widget.revision,
        ids:files,enabled:widget.enabled,open:widget.onPhoto,
        shelf:(ids,builder)=>_HomeArtworkShelf(
        storageId:'saved-${widget.stars}',bookmark:widget.bookmark,ids:ids,
        projects:false,columns:widget.columns,enabled:widget.enabled,animate:widget.animate,
        tileWidth:widget.tileWidth,height:widget.tileWidth*4/3,
        itemBuilder:builder),tile:(_,i,openGroup){
          final name=files[i];
          final photo=Semantics(label:tr('Saved photo')+' ${i+1}',button:true,
              enabled:widget.enabled,explicitChildNodes:true,
              onTap:widget.enabled?openGroup:null,
              child:_desktopActions(InkWell(onTap:widget.enabled?openGroup:null,
                onLongPress:widget.enabled?()=>widget.onSelect(name):null,
                excludeFromSemantics:true,
                child:widget.cache.previews.queue.tile(name,cached:widget.cache.previews.containsKey(name),
                  read:()=>widget.cache.thumbnail(name),
                  paint:(request)=>_SavedPhotoPreview(recoverySource:{'name':name,'stars':widget.stars},thumbnail:request,decodeWidth:decodeWidth,initialBytes:widget.cache.previews.readyBytes(name),
                  retryKey:ValueKey('home-retry-thumbnail-$name'),
                  retry:widget.enabled?()=>setState(()=>widget.cache.forgetThumbnail(name)):null))),{
                    if(widget.enabled)'Open':openGroup,
                    if(widget.enabled)'Select':()=>widget.onSelect(name),
                  }));
          // A long press still works, but mobile users need a visible,
          // independently accessible route to selecting one saved photo.
          // Keep the glyph small and the actual touch target full-size.
          return SizedBox(key:ValueKey('home-saved-photo-$name'),width:widget.tileWidth,child:Material(color:surface,
            shape:RoundedRectangleBorder(borderRadius:_artworkRadius,side:BorderSide(color:_regularHairline)),
            clipBehavior:Clip.antiAlias,
            child:_desktop?photo:Stack(fit:StackFit.expand,children:[
              photo,
              PositionedDirectional(end:0,top:0,child:SizedBox.square(dimension:48,
                child:IconButton(key:ValueKey('home-select-saved-$name'),
                  tooltip:'${tr('Select')}: ${tr('Saved photo')} ${i+1}',
                  icon:_projectActionIcon(Icons.check_circle_outline),
                  onPressed:widget.enabled?()=>widget.onSelect(name):null))),
            ])));
        });
    if(widget.stars)return shelf;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      TextButton.icon(icon:const _StudioIcon(Icons.history),label:Text(tr(_desktop?'Last export':'Last sent')),
        onPressed:widget.enabled?()=>widget.onPhoto(files.first):null),
      if(widget.columns>0)Expanded(child:shelf)else shelf,
    ]);
  });
}
