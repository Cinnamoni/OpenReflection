// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

class AndroidLibraryStatus extends StatelessWidget {
  final bool busy;
  final String label;
  final VoidCallback? clear;
  const AndroidLibraryStatus({super.key,required this.busy,required this.label,this.clear});
  @override Widget build(BuildContext context)=>Center(child:SingleChildScrollView(
    primary:false,padding:const EdgeInsets.all(_gap),
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      ExcludeSemantics(child:_StudioIcon(busy?Icons.hourglass_empty_rounded:
        clear!=null?Icons.search_off:Icons.inbox_outlined,
        color:Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height:_gap),
      Semantics(liveRegion:true,child:Text(busy?tr('Loading photos'):label,
        textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleSmall)),
      if(!busy&&clear!=null)TextButton(onPressed:clear,child:Text(tr('Clear filters'))),
    ])));
}

// A legacy host returns true without a recovery handle.
void _undoLibraryRemoval(BuildContext context,List<String> tokens,Future<void> Function() refresh){
  if(tokens.isEmpty||!context.mounted)return;
  ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(SnackBar(
    content:Text(tr('Recently deleted')),action:SnackBarAction(label:tr('Undo'),onPressed:()async{
      try{
        for(final token in tokens)await bridge.invokeMethod('libraryRestore',token);
      }catch(e){if(context.mounted)notice(context,e);}
      finally{if(context.mounted)await refresh();}
    })));
}

// Names are scoped by collection. Never infer a project from a matching
// date, title or thumbnail. Older standalone photos remain independent.
typedef _RowData=Map<String,dynamic>;

/// Independent Windows-only classification. The existing 'star' boolean
/// means favourite; it is never read as a rating or changed by this feature.
class DesktopLibraryClassification {
  final int rating;
  final String label;
  const DesktopLibraryClassification(this.rating,this.label);
  static const empty=DesktopLibraryClassification(0,'');
  static const ratingNames=['Unrated','1 star','2 stars','3 stars','4 stars','5 stars'];
  static const labelNames={'':'No colour label','red':'Red','orange':'Orange','yellow':'Yellow',
    'green':'Green','blue':'Blue','purple':'Purple'};
  static const labelColors={'red':Color(0xffd64b4b),'orange':Color(0xffde8b34),'yellow':Color(0xffe5c135),
    'green':Color(0xff43a866),'blue':Color(0xff478dde),'purple':Color(0xffa269d4)};
  static const filterKeys=['Star rating','Colour label'];
  static const sortKeys=['Highest rating','Colour label'];
  bool get assigned=>rating>0||label.isNotEmpty;
  String get ratingName=>ratingNames[rating];
  String get labelName=>labelNames[label]!;
  int get colourOrder=>switch(label){'red'=>0,'orange'=>1,'yellow'=>2,'green'=>3,'blue'=>4,'purple'=>5,_=>6};
  static bool validKey(String key)=>RegExp(r'^project/[0-9]{12,20}$').hasMatch(key)||
    RegExp(r'^(favorite|sent)/[a-f0-9-]{1,200}\.e13$').hasMatch(key);

  static Map<String,DesktopLibraryClassification>? decode(Object? encoded){
    if(encoded is! String)return null;
    try{
      final raw=jsonDecode(encoded);
      if(raw is! Map||raw.length>20000)return null;
      final result=<String,DesktopLibraryClassification>{};
      for(final entry in raw.entries){
        final key=entry.key,value=entry.value;
        if(key is! String||!validKey(key)||value is! Map||value.length!=2||
          value['rating'] is! int||value['rating']<0||value['rating']>5||
          value['label'] is! String||!labelNames.containsKey(value['label']))return null;
        result[key]=DesktopLibraryClassification(value['rating'],value['label']);
      }
      return Map.unmodifiable(result);
    }catch(_){return null;}
  }
}

String _identity(Map r)=>"${r['kind']}/${r['id']}";
String _dateLabel(int time)=>DateTime.fromMillisecondsSinceEpoch(time).toString().substring(0,16);
String _memoryLabel(num bytes)=>'${(bytes/1048576).toStringAsFixed(1)} MB';

Widget _libraryBrowseSummary(BuildContext context,String count,String order,{bool showSort=true})=>Wrap(
  alignment:WrapAlignment.spaceBetween,spacing:12,runSpacing:4,children:[
    Text(count,style:Theme.of(context).textTheme.bodySmall),
    if(showSort)Text(tr(order),style:Theme.of(context).textTheme.bodySmall),
  ]);

// The same contextual dock appears in the live Library and its read-only
// Help illustration. Only the inner controls settle; the dock always
// reserves its complete height, independently of selection count.
Widget _librarySelectionDock({required Duration duration,required bool showFavourite,
    required bool showDelete,required bool trash,VoidCallback? favourite,
    VoidCallback? delete,VoidCallback? actions})=>Material(
  color:surface,borderRadius:const BorderRadius.vertical(top:Radius.circular(20)),
  clipBehavior:Clip.antiAlias,child:SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(12),
    child:TweenAnimationBuilder<double>(tween:Tween(begin:0,end:1),duration:duration,curve:_Motion.settle,
      builder:(_,value,child)=>Transform.translate(
        key:const ValueKey('library-selection-dock-motion'),
        offset:Offset(0,6*(1-value)),child:Opacity(opacity:.8+.2*value,child:child)),
      child:Row(children:[
        if(showFavourite)IconButton(tooltip:tr('Favourite'),icon:const _StudioIcon(Icons.favorite_border),onPressed:favourite),
        if(showDelete)IconButton(tooltip:tr(trash?'Restore':'Delete selected'),
          icon:_StudioIcon(trash?Icons.restore:Icons.delete_outline),onPressed:delete),
        Expanded(child:FilledButton(onPressed:actions,child:Text(tr('Actions')))),
      ])))));

// Deleted records deliberately show a collection and title, not artwork.
// The Help illustration uses the same label as the real recovery grid.
Widget _libraryDeletedLabel(Object? kind,Object? name)=>Center(child:Padding(padding:const EdgeInsets.all(6),
  child:Text('${tr(switch(kind){"project"=>"Projects","sent"=>"Sent",_=>"Favourites"})}\n$name',
    textAlign:TextAlign.center,maxLines:4,overflow:TextOverflow.ellipsis)));


List<Map<String,dynamic>> libraryRecords(List projects,Map index){
  final tags=index['tags'] as Map;
  final originals=index['originals'];
  final rows=<_RowData>[],byId=<String,_RowData>{};
  for(final p in projects){
    final id=p[0] as String;
    final row=<String,dynamic>{...?tags[id] as Map?,'id':id,'project':id,'date':p[1],
      'name':_projectTitle(p,tags),'kind':'project','size':p.length>3?p[3]:0,'row':p,'count':0};
    if(originals is Map&&originals[id] is String)row['original']=originals[id];
    final created=int.tryParse(id);
    row['created']=created!=null&&id.length==16?created~/1000:p[1];
    rows.add(row);byId[id]=row;
  }
  final favorites=<String,_RowData>{};
  final counts=<String,int>{},lastSent=<String,int>{};
  for(final raw in index['photos']){
    final r=Map<String,dynamic>.from(raw as Map);
    final p=byId[r['project']];
    r['linked']=p!=null;
    if(p?['original']!=null)r['original']=p!['original'];
    r['name']=p?['name']??_dateLabel(r['date']);
    r['album']??=p?['album'];
    if(r['kind']=='favorite'){
      if(r['hash']!=null)favorites[r['hash']]=r;
      if(p!=null){p['pinned']=true;p['star']=true;}
      r['star']=true;
    }else{
      if(p!=null){
        p['count']++;
        if((p['sent']??0)<r['date']){
          p['sent']=r['date'];p['frame']=r['frame'];
        }
      }
      if(r['hash']!=null){
        counts.update(r['hash'],(v)=>v+1,ifAbsent:()=>1);
        lastSent.update(r['hash'],(v)=>math.max(v,r['date'] as int),ifAbsent:()=>r['date'] as int);
      }
    }
    rows.add(r);
  }
  for(final r in rows.where((r)=>r['kind']!='project')){
    final f=favorites[r['hash']];
    r['count']=counts[r['hash']]??0;
    if(f!=null){r['star']=true;r['pin']=f['id'];}
    r['sent']=r['kind']=='sent'?r['date']:lastSent[r['hash']];
  }
  return rows;
}

extension _LibraryAccess on _StudioState{
  // Home's recent and saved shelves now enter the same indexed Library.
  // Older hosts without libraryIndex retain their existing navigation contract.
  Future<bool> libraryManager({String? select,bool legacyFallback=false,bool restoreDesktopTab=false})async{
    if(picking||busy||catalog.isEmpty||openingLibrary)return true;
    openingLibrary=true;
    String? destination;
    try{
      String? initialIndex;
      if(legacyFallback){
        try{
          initialIndex=await bridge.invokeMethod<String>('libraryIndex');
          if(initialIndex==null)return false;
        }on MissingPluginException{return false;}
        catch(_){/* An index failure is not an unsupported host. Show retry. */}
      }
      if(!mounted||ModalRoute.isCurrentOf(context)!=true)return true;
      final start=_desktop&&restoreDesktopTab?desktopLibraryTab??homeShelf:homeShelf;
      final id=await openPage<String>(context,_LibraryManager(this,start,select,
        onNavigate:(id)=>destination=id,initialIndex:initialIndex),
        conserveMotion:motionConserve,waitForExit:_desktop);
      if(!mounted)return true;
      setState(()=>savedShelfVersion++);
      if(id!=null&&id.startsWith('collage:')){
        if(await openPage<bool>(context,LayoutEditor(catalog:catalog,projectKey:id.substring(8),
          conserveMotion:motionConserve))==true&&mounted)await newPhoto();
        return true;
      }
      if(id!=null){
        await resumeProject(id);
        if(!mounted||editing)return true;
      }
      await load();
      if(mounted)await refreshProjects();
      return true;
    }finally{
      openingLibrary=false;
      if(mounted&&destination!=null)desktopNavigate(destination!);
    }
  }
}

class _LibraryManager extends StatefulWidget{
  final _StudioState studio;
  final int start;
  final String? select;
  final String? initialIndex;
  final ValueChanged<String> onNavigate;
  const _LibraryManager(this.studio,this.start,this.select,{this.initialIndex,required this.onNavigate});
  @override State<_LibraryManager> createState()=>_LibraryManagerState();
}

/// Desktop-only presentation density. Each Library collection remembers its
/// choice for the current app session; no project, recipe, or workspace write.
enum DesktopLibraryThumbnailSize {
  compact('Compact thumbnails',112.0,24),
  standard('Standard',184.0,16),
  large('Large thumbnails',288.0,10);
  const DesktopLibraryThumbnailSize(this.label,this.targetWidth,this.limit);
  final String label;
  final double targetWidth;
  final int limit;

  int columns(double width,double textScale,{double gap=8.0}){
    final target=targetWidth*math.max(1.0,textScale);
    return math.max(1,math.min(limit,((width+gap)/(target+gap)).floor()));
  }
}
int androidLibraryColumns(double width,double scale,double gap,DesktopLibraryThumbnailSize size){
  final target=switch(size){
    DesktopLibraryThumbnailSize.compact=>64.0,
    DesktopLibraryThumbnailSize.standard=>64.0,
    DesktopLibraryThumbnailSize.large=>128.0,
  };
  return ((width+gap)/(target*math.max(1.0,scale)+gap)).floor().clamp(1,size==DesktopLibraryThumbnailSize.standard?4:12).toInt();
}
final _desktopLibraryThumbnailSizes=Expando<Map<int,DesktopLibraryThumbnailSize>>();

/// A presentation choice, independent of collection filtering and editing.
enum DesktopLibraryView {
  grid('Grid view',Icons.grid_view_outlined),
  list('List view',Icons.view_list_outlined),
  details('Detailed',Icons.view_column_outlined);
  const DesktopLibraryView(this.label,this.icon);
  final String label;
  final IconData icon;

  // A fixed extent keeps row browsing lazy and the same index/scroll anchor
  // valid across grid and row layouts. Respect larger accessibility text.
  double rowHeight(double textScale)=>switch(this){
    grid=>0.0,
    list=>math.max(80.0,48.0*math.max(1.0,textScale)+16),
    details=>math.max(96.0,72.0*math.max(1.0,textScale)+16),
  };
}
final _desktopLibraryViews=Expando<Map<int,DesktopLibraryView>>();

/// Geometry of the existing fixed-extent lazy Library grid, expressed in
/// viewport coordinates. Select by stable IDs, not instantiated widget keys.
class DesktopLibraryMarqueeGeometry {
  final Size viewport;
  final double offset,padding,gap,tileWidth,tileHeight;
  final int columns;
  final bool rtl;
  const DesktopLibraryMarqueeGeometry({required this.viewport,required this.offset,
    required this.padding,required this.gap,required this.tileWidth,required this.tileHeight,
    required this.columns,this.rtl=false});

  Rect tile(int index){
    final row=index~/columns,col=index%columns;
    final visualColumn=rtl?columns-1-col:col;
    return Rect.fromLTWH(padding+visualColumn*(tileWidth+gap),
      padding+row*(tileHeight+gap)-offset,tileWidth,tileHeight);
  }

  List<String> hits(Rect rect,List<String> ids){
    final clipped=rect.intersect(Offset.zero&viewport);
    if(clipped.isEmpty||ids.isEmpty||columns<1)return [];
    final stride=tileHeight+gap;
    final first=math.max(0,((clipped.top+offset-padding)/stride).floor());
    final last=math.min((ids.length-1)~/columns,((clipped.bottom+offset-padding)/stride).floor());
    return [
      for(var row=first;row<=last;row++)
        for(var col=0;col<columns&&row*columns+col<ids.length;col++)
          if(clipped.overlaps(tile(row*columns+col)))ids[row*columns+col],
    ];
  }
}

/// Mouse-only drag from unoccupied grid space. The existing InkWell still
/// owns tile taps and all touch interactions; no selection is mutated until
/// an explicit pointer-up after a real drag. Scroll/layout changes cancel it.
class _DesktopLibraryMarquee extends StatefulWidget {
  final Widget child;
  final List<String> ids;
  final ScrollController scroll;
  final Size viewport;
  final double padding,gap,tileWidth,tileHeight;
  final int columns;
  final bool rtl,enabled;
  final void Function(List<String>,bool) onSelection;
  const _DesktopLibraryMarquee({super.key,required this.child,required this.ids,required this.scroll,
    required this.viewport,required this.padding,required this.gap,required this.tileWidth,
    required this.tileHeight,required this.columns,required this.rtl,required this.enabled,
    required this.onSelection});
  @override State<_DesktopLibraryMarquee> createState()=>_DesktopLibraryMarqueeState();
}

class _DesktopLibraryMarqueeState extends State<_DesktopLibraryMarquee> with WidgetsBindingObserver {
  final focus=FocusNode(debugLabel:'Library marquee');
  int? pointer;
  Offset? origin;
  Rect? rectangle;
  bool additive=false;
  double? startOffset;
  @override void initState(){
    super.initState();widget.scroll.addListener(scrolled);WidgetsBinding.instance.addObserver(this);
  }
  double? get scrollOffset=>widget.scroll.positions.length==1?widget.scroll.offset:null;
  DesktopLibraryMarqueeGeometry geometry(double offset)=>DesktopLibraryMarqueeGeometry(
    viewport:widget.viewport,offset:offset,padding:widget.padding,gap:widget.gap,
    tileWidth:widget.tileWidth,tileHeight:widget.tileHeight,columns:widget.columns,rtl:widget.rtl);
  void clear(){pointer=null;origin=null;rectangle=null;startOffset=null;additive=false;}
  void cancel(){if(pointer!=null&&mounted)setState(clear);}
  void scrolled(){if(pointer!=null&&scrollOffset!=startOffset)cancel();}
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    if(state!=AppLifecycleState.resumed)cancel();
  }
  @override void didUpdateWidget(covariant _DesktopLibraryMarquee old){
    super.didUpdateWidget(old);
    if(old.scroll!=widget.scroll){old.scroll.removeListener(scrolled);widget.scroll.addListener(scrolled);}
    if(!widget.enabled||old.scroll!=widget.scroll||old.viewport!=widget.viewport||
      old.columns!=widget.columns||old.tileWidth!=widget.tileWidth||old.tileHeight!=widget.tileHeight||
      old.rtl!=widget.rtl||!listEquals(old.ids,widget.ids))clear();
  }
  @override void dispose(){
    WidgetsBinding.instance.removeObserver(this);widget.scroll.removeListener(scrolled);
    clear();focus.dispose();super.dispose();
  }
  void down(PointerDownEvent event){
    if(!widget.enabled||pointer!=null||event.kind!=PointerDeviceKind.mouse||
      event.buttons!=kPrimaryMouseButton)return;
    final offset=scrollOffset,at=event.localPosition;
    if(offset==null||geometry(offset).hits(Rect.fromCenter(center:at,width:.1,height:.1),widget.ids).isNotEmpty)return;
    pointer=event.pointer;origin=at;startOffset=offset;
    final keys=HardwareKeyboard.instance;
    additive=keys.isControlPressed||keys.isShiftPressed;
    focus.requestFocus();
  }
  void move(PointerMoveEvent event){
    if(event.pointer!=pointer)return;
    if(!widget.enabled||event.buttons!=kPrimaryMouseButton||scrollOffset!=startOffset){cancel();return;}
    final at=event.localPosition;
    if(rectangle==null&&(at-origin!).distance<6)return;
    final clipped=Offset(at.dx.clamp(0.0,widget.viewport.width).toDouble(),
      at.dy.clamp(0.0,widget.viewport.height).toDouble());
    setState(()=>rectangle=Rect.fromPoints(origin!,clipped));
  }
  void up(PointerUpEvent event){
    if(event.pointer!=pointer)return;
    final rect=rectangle,offset=startOffset,add=additive;
    final valid=widget.enabled&&rect!=null&&offset!=null&&scrollOffset==offset;
    final hits=valid?geometry(offset!).hits(rect!,widget.ids):const <String>[];
    setState(clear);
    if(valid)widget.onSelection(hits,add);
  }
  @override Widget build(BuildContext context)=>Focus(focusNode:focus,skipTraversal:true,
    onFocusChange:(focused){if(!focused)cancel();},
    onKeyEvent:(_,event){
      if(event is KeyDownEvent&&event.logicalKey==LogicalKeyboardKey.escape&&pointer!=null){
        cancel();return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    },child:Listener(key:const ValueKey('windows-library-marquee'),behavior:HitTestBehavior.opaque,
      onPointerDown:down,onPointerMove:move,onPointerUp:up,
      onPointerCancel:(event){if(event.pointer==pointer)cancel();},
      child:Stack(fit:StackFit.expand,children:[
        widget.child,
        if(rectangle!=null)Positioned.fromRect(rect:rectangle!,child:IgnorePointer(
          child:DecoratedBox(key:const ValueKey('windows-library-marquee-rectangle'),
            decoration:BoxDecoration(color:_accentInk.withOpacity(.12),
              border:Border.all(color:_accentInk,width:1.5))))),
      ])));
}

// One lazy grid, not a duplicate outgoing grid. Match cards by their
// unchanged position in the stable ID list, then paint from their old
// viewport rectangles toward the new layout. Only explicit density changes
// animate; the existing scroll anchor owns layout and scrolling.
class _DesktopLibraryThumbnailReflow extends StatefulWidget{
  final int revision,columns;
  final List<String> ids;
  final Size viewport;
  final double padding,gap,tileWidth,tileHeight;
  final bool rtl,allowMotion;
  final ScrollController scroll;
  final Widget Function(Widget Function(int,Widget),bool) builder;
  const _DesktopLibraryThumbnailReflow({super.key,required this.revision,required this.ids,
    required this.viewport,required this.columns,required this.padding,required this.gap,
    required this.tileWidth,required this.tileHeight,required this.rtl,required this.allowMotion,
    required this.scroll,required this.builder});
  DesktopLibraryMarqueeGeometry geometry(double offset)=>DesktopLibraryMarqueeGeometry(
    viewport:viewport,offset:offset,padding:padding,gap:gap,tileWidth:tileWidth,
    tileHeight:tileHeight,columns:columns,rtl:rtl);
  double get maxOffset=>math.max(0.0,2*padding+((ids.length+columns-1)~/columns)*
    (tileHeight+gap)-gap-viewport.height);
  @override State<_DesktopLibraryThumbnailReflow> createState()=>_DesktopLibraryThumbnailReflowState();
}
class _DesktopLibraryThumbnailReflowState extends State<_DesktopLibraryThumbnailReflow>
    with SingleTickerProviderStateMixin{
  late final AnimationController travel=AnimationController(vsync:this,
    duration:const Duration(milliseconds:_Motion.normal),value:1)..addStatusListener(status);
  DesktopLibraryMarqueeGeometry? from,to;
  bool preparing=false;
  int ticket=0;
  bool get moving=>from!=null&&travel.value<1;
  bool get animate=>widget.allowMotion&&_decorativeMotionEnabled(context);
  double get offset=>widget.scroll.hasClients?widget.scroll.offset:0;
  @override void initState(){super.initState();widget.scroll.addListener(scrolled);}
  void status(AnimationStatus value){
    if(value==AnimationStatus.completed&&from!=null){
      from=to=null;preparing=false;
      if(mounted)setState((){});
    }
  }
  void finish(){
    ticket++;preparing=false;
    if(from!=null){from=to=null;travel.stop();travel.value=1;if(mounted)setState((){});}
  }
  void scrolled(){if(moving&&!preparing)finish();}
  @override void didChangeDependencies(){
    super.didChangeDependencies();if(!animate)finish();
  }
  @override void didUpdateWidget(covariant _DesktopLibraryThumbnailReflow old){
    super.didUpdateWidget(old);
    if(old.scroll!=widget.scroll){old.scroll.removeListener(scrolled);widget.scroll.addListener(scrolled);}
    final sameContext=old.scroll==widget.scroll&&old.viewport==widget.viewport&&old.rtl==widget.rtl&&
      listEquals(old.ids,widget.ids);
    final sameGeometry=old.columns==widget.columns&&old.tileWidth==widget.tileWidth&&old.tileHeight==widget.tileHeight;
    if(!animate||!sameContext){finish();return;}
    if(old.revision==widget.revision){if(!sameGeometry)finish();return;}
    if(sameGeometry||!widget.scroll.hasClients){finish();return;}
    // Layout has reserved the identical first-row/fraction anchor in
    // _LibraryGridAnchor. Predict the post-frame offset so the transition
    // can begin on its very first painted frame, without a jump.
    final oldOffset=offset.clamp(0.0,old.maxOffset).toDouble();
    final row=oldOffset/(old.tileHeight+old.gap);
    final anchor=row.floor()*old.columns;
    final target=(oldOffset<=.5?0.0:
      (anchor~/widget.columns+row-row.floor())*(widget.tileHeight+widget.gap))
      .clamp(0.0,widget.maxOffset).toDouble();
    from=old.geometry(oldOffset);to=widget.geometry(target);
    preparing=true;final start=++ticket;
    travel.forward(from:0);
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||start!=ticket||!moving)return;
      preparing=false;
      // The anchor has committed. Use its authoritative clamped offset.
      to=widget.geometry(offset.clamp(0.0,widget.maxOffset).toDouble());
    });
  }
  Widget card(int index,Widget child)=>AnimatedBuilder(animation:travel,child:child,builder:(_,child){
    final matrix=Matrix4.identity();
    double visibility=1;
    if(moving){
      final start=from!.tile(index),target=to!.tile(index);
      final viewport=Offset.zero&widget.viewport;
      final t=_Motion.settle.transform(travel.value);
      // Newly exposed cards settle within their new slots; don't animate an
      // offscreen record across the entire viewport.
      final wasVisible=start.overlaps(viewport);
      if(!wasVisible)visibility=(.45+.55*t).clamp(0.0,1.0);
      final previous=wasVisible?start:Rect.fromCenter(center:target.center,
        width:target.width*.94,height:target.height*.94);
      final rect=Rect.lerp(previous,target,t)!;
      final actual=widget.geometry(offset.clamp(0.0,widget.maxOffset).toDouble()).tile(index);
      matrix..translate(rect.left-actual.left,rect.top-actual.top)
        ..scale(rect.width/actual.width,rect.height/actual.height);
    }
    return IgnorePointer(ignoring:moving,child:Transform(key:ValueKey('windows-thumbnail-reflow-$index'),
      alignment:Alignment.topLeft,transform:matrix,child:Opacity(opacity:visibility,child:child)));
  });
  @override Widget build(BuildContext context)=>ClipRect(child:Listener(
    // Direct input owns the grid. Finish the visual reflow before any new
    // selection; cards and marquee cannot act against moving geometry.
    onPointerDown:(_)=>finish(),onPointerSignal:(_)=>finish(),
    child:widget.builder(card,moving)));
  @override void dispose(){ticket++;widget.scroll.removeListener(scrolled);travel.dispose();super.dispose();}
}

mixin _ArtworkGroups<T extends StatefulWidget> on State<T>{
  int get tab;
  bool get stackView;
  bool get variationView;
  Future<void> changeStack(List<_RowData> items,{bool split=false,bool removeOne=false});

  // Resolve the visible covers in saved stack order. A family remains one
  // tile and is handed back to the usual variation picker after dismissal.
  Future<_RowData?> mobileStack(List<String> group,Iterable<_RowData> source)async{
    final lookup={for(final row in source)keyOf(row):row};
    final members=[for(final id in group)if(lookup.containsKey(id))lookup[id]!];
    if(members.isEmpty||ModalRoute.isCurrentOf(context)!=true)return null;
    final scope=tab;
    final duration=studio.motionConserve?Duration.zero:_motion(context,_Motion.normal);
    final route=RawDialogRoute<(_RowData,String)>(
      barrierDismissible:true,barrierLabel:MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration:duration,
      transitionBuilder:(_,animation,__,child){
        final eased=animation.drive(CurveTween(curve:_Motion.settle));
        return FadeTransition(opacity:eased,child:ScaleTransition(
          scale:eased.drive(Tween(begin:.88,end:1.0)),child:child));
      },
      pageBuilder:(ctx,_,__)=>_StackFolder(members:members,artwork:libraryArtwork,
        conserveMotion:studio.motionConserve,
        counts:{for(final row in members)row:variations[keyOf(row)]?.length??1}),
    );
    final result=await Navigator.of(context).push(route);
    await route.completed;
    if(result==null||!mounted||scope!=tab||!studio.foreground||ModalRoute.isCurrentOf(context)!=true)return null;
    final (row,action)=result;
    if(!listEquals(stackFor[keyOf(row)],group))return null;
    if(action=='open')return row;
    await changeStack([row],split:action=='split',removeOne:action=='remove');
    return null;
  }

  _StudioState get studio;
  String keyOf(Map row);
  Widget libraryArtwork(_RowData row,int decodeWidth);

  // Keep the underlying records independent. Filtering happens before this
  // projection so a matching variation is never hidden by another edit.
  final variations=<String,List<_RowData>>{};
  final variationCover=<String,String>{};
  List<_RowData> consolidate(List<_RowData> list){
    variations.clear();
    variationCover.clear();
    if(!variationView)return list;
    final families=<String,List<_RowData>>{};
    for(final row in list){
      final source=row['original'];
      if(source is String)(families[source]??=[]).add(row);
    }
    for(final family in families.values){
      if(family.length<2)continue;
      final cover=keyOf(family.first);
      variations[cover]=family;
      for(final member in family)variationCover[keyOf(member)]=cover;
    }
    return [for(final row in list)
      if(!variationCover.containsKey(keyOf(row))||variations.containsKey(keyOf(row)))row];
  }

  Future<_RowData?> chooseVariation(List<_RowData> family,{String title='Variations'})async{
    ModalRoute<dynamic>? route;
    final choice=await _adaptiveTool<_RowData>(context:context,showDragHandle:true,isScrollControlled:true,
      sheetAnimationStyle:studio.motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
      builder:(ctx){
        route=ModalRoute.of(ctx);
        final theme=Theme.of(ctx);
        return SafeArea(child:ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.78),
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            Padding(padding:_desktop?const EdgeInsetsDirectional.fromSTEB(
              _WinSpace.panel,_WinSpace.related,_WinSpace.related,_WinSpace.related):
              const EdgeInsetsDirectional.fromSTEB(16,8,8,8),child:Row(children:[
              Expanded(child:Text(tr(title),style:theme.textTheme.titleLarge)),
              IconButton(tooltip:tr('Close'),onPressed:()=>Navigator.pop(ctx),icon:const _StudioIcon(Icons.close)),
            ])),
            Flexible(child:ListView.separated(
              key:_desktop?const ValueKey('windows-variation-list'):null,
              shrinkWrap:true,padding:const EdgeInsets.only(bottom:12),
              itemCount:family.length,separatorBuilder:(_,__)=>const Divider(height:1),
              itemBuilder:(_,i){
                final row=family[i];
                final detail=[_dateLabel(row['date']),...labels(row).values].join(' · ');
                return InkWell(key:ValueKey('variation-${keyOf(row)}'),onTap:()=>Navigator.pop(ctx,row),
                  child:Padding(padding:_desktop?const EdgeInsets.symmetric(
                    horizontal:_WinSpace.panel,vertical:_WinSpace.related):
                    const EdgeInsets.symmetric(horizontal:16,vertical:8),child:Row(children:[
                    SizedBox(key:_desktop?ValueKey('windows-variation-thumb-${keyOf(row)}'):null,
                      width:_desktop?64:80,height:_desktop?80:100,
                      child:ClipRRect(borderRadius:_desktop?_desktopControlRadius:BorderRadius.circular(8),
                      child:libraryArtwork(row,240))),
                    SizedBox(width:_desktop?_WinSpace.related:12),
                    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                      Text('${i+1}. ${row["name"]}',
                        key:_desktop?ValueKey('windows-variation-name-${keyOf(row)}'):null,
                        style:_desktop?theme.textTheme.titleSmall:theme.textTheme.titleMedium,
                        maxLines:_desktop?null:2,overflow:_desktop?null:TextOverflow.ellipsis),
                      const SizedBox(height:4),
                      Text(detail,key:_desktop?ValueKey('windows-variation-detail-${keyOf(row)}'):null,
                        style:theme.textTheme.bodySmall,
                        maxLines:_desktop?null:3,overflow:_desktop?null:TextOverflow.ellipsis),
                    ])),
                    if(_desktop)const SizedBox(width:_WinSpace.related),
                    _StudioIcon(Icons.chevron_right,size:_desktop?_WinSpace.icon:null),
                  ])));
              })),
          ])));
      });
    await route?.completed;
    return choice;
  }

  // Stacks are local to a collection. A starred project can be organised
  // independently in Projects and Favourites. The first member is the cover.
  Map<String,List<List<String>>> stacks={};
  final expandedStacks=<String>{};
  final stackFor=<String,List<String>>{};
  void readStacks(Object? data){
    stacks={};
    if(data is! Map)return;
    for(final scope in ['0','1','2']){
      final groups=data[scope];
      if(groups is! List)continue;
      final seen=<String>{};
      for(final group in groups){
        if(group is! List||group.length<2||group.any((id)=>id is! String||seen.contains(id))||
            group.toSet().length!=group.length)continue;
        final ids=group.cast<String>();
        seen.addAll(ids);
        (stacks[scope]??=[]).add(ids);
      }
    }
  }

  List<_RowData> grouped(List<_RowData> list){
    stackFor.clear();
    if(!stackView||stacks['$tab']==null)return list;
    final records={for(final row in list)keyOf(row):row};
    for(final group in stacks['$tab']!){
      final live=group.map((id)=>variationCover[id]??id)
        .where((id)=>records.containsKey(id)&&!stackFor.containsKey(id)).toSet().toList();
      if(live.length>1)for(final id in live)stackFor[id]=live;
    }
    final result=<_RowData>[];
    for(final row in list){
      final id=keyOf(row),group=stackFor[id];
      if(group==null){result.add(row);continue;}
      if(group.first!=id)continue;
      result.add(row);
      if(expandedStacks.contains(id))result.addAll(group.skip(1).map((key)=>records[key]!));
    }
    return result;
  }

  Map<String,String> labels(Map r){
    final edit=r['edit']??r['summary'];
    final values=<String,String>{};
    if(edit is Map){
      for(final k in ['Profile','Color','Dither']){
        final profiles=studio.catalog['Profile'],profile=edit['Profile'];
        final mono=profiles is List&&profile is int&&profile>=0&&profile<profiles.length&&profiles[profile]=='Manga';
        final key=k=='Dither'&&mono?'Mono':k;
        final names=studio.catalog[key],i=edit[k];
        if(names is List&&i is int&&i>=0&&i<names.length&&names[i] is String){
          // Archived proofs retain their original numeric recipe. A retired
          // catalogue slot is unavailable, not an empty label or the name
          // of the replacement look used if a project is edited again.
          final name=names[i] as String;
          values[k]=name.isEmpty?tr('Unavailable'):recipeLabel(k,name,studio.catalog,edit);
        }
      }
    }
    if(r['frame']!=null)values['Frame']=r['frame'];
    if(r['album']!=null&&r['album']!='')values['Album']=r['album'];
    return values;
  }

  Map<String,List<List<String>>>? updatedStacks(List<_RowData> items,
      {required bool split,required bool removeOne}){
    final keys=items.map((r)=>variationCover[keyOf(r)]??keyOf(r)).toList();
    final affected=<String>{};
    for(final key in keys){
      final group=stackFor[key];
      if(group!=null&&!removeOne&&(split||key==keys.first||!expandedStacks.contains(group.first))){
        affected.addAll(group);
      }else{
        affected.add(key);
      }
    }
    if(!removeOne&&affected.length<2)return null;
    // A manual stack holds the whole original even when its cover changes.
    for(final id in affected.toList()){
      final family=variations[id];
      if(family!=null)affected.addAll(family.map(keyOf));
    }
    final groups=<List<String>>[];
    for(final group in stacks['$tab']??const <List<String>>[]){
      final rest=group.where((id)=>!affected.contains(id)).toList();
      if(rest.length>1)groups.add(rest);
    }
    if(!split&&!removeOne)groups.add(affected.toList());
    return {...stacks,'$tab':groups};
  }

  Future<bool> saveStacks(Map<String,List<List<String>>> next)async{
    if(await bridge.invokeMethod<bool>('libraryStacks',jsonEncode(next))!=true)return false;
    stacks=next;
    expandedStacks.removeWhere((id)=>!(next['$tab']??const <List<String>>[]).any((g)=>g.first==id));
    return true;
  }
}

class _LibraryManagerState extends State<_LibraryManager> with _ArtworkGroups<_LibraryManager>{
  @override bool get variationView=>tab!=3&&!showingGallery&&!temporarySelectionScope;
  late int tab=widget.start;
  final selected=<String>{};
  List<DesktopSmartCollection> smartCollections=const [];
  bool smartCollectionsAvailable=false,smartCollectionsFailed=false;
  String? activeSmartId;
  int? ordinarySmartTab;
  String ordinarySmartSearch='';
  DesktopSmartCollection? get activeSmart{
    if(activeSmartId==null)return null;
    for(final collection in smartCollections)if(collection.id==activeSmartId)return collection;
    return null;
  }
  String get browseOrder=>activeSmart?.order??order;

  Future<void> loadSmartCollections()async{
    if(!_desktop)return;
    try{
      final raw=await bridge.invokeMethod<String>('desktopSmartCollections');
      final next=DesktopSmartCollection.decode(raw);
      if(!mounted)return;
      smartCollectionsAvailable=next!=null;
      smartCollectionsFailed=raw!=null&&next==null;
      if(next!=null){
        smartCollections=next;
        if(activeSmartId!=null&&activeSmart==null)leaveSmart();
      }
    }catch(_){if(mounted){smartCollectionsAvailable=false;smartCollectionsFailed=true;}}
  }

  String? smartProfile(Map row){
    final edit=row['edit']??row['summary'];
    final profiles=studio.catalog['Profile'];
    final index=edit is Map?edit['Profile']:null;
    return profiles is List&&index is int&&index>=0&&index<profiles.length&&profiles[index] is String
      ?profiles[index] as String:null;
  }
  bool belongsToSmartScope(Map row,int scope)=>switch(scope){
    0=>row['kind']=='project',
    1=>row['kind']=='favorite'||row['kind']=='project'&&row['star']==true&&row['pinned']!=true,
    2=>row['kind']=='sent',
    _=>false,
  };
  Map<int,Map<String,Set<String>>> smartRuleOptions()=>{for(int scope=0;scope<3;scope++)scope:{
    if(classificationAvailable)...{
      'Star rating':DesktopLibraryClassification.ratingNames.toSet(),
      'Colour label':DesktopLibraryClassification.labelNames.values.toSet(),
    },
    'Favourites':{'Favourites'},'Sent':{'Sent','Never sent'},
    'Album':{for(final row in rows.where((r)=>belongsToSmartScope(r,scope)))
      if(row['album'] is String&&DesktopSmartCollection.validRule('Album',row['album']))row['album'] as String},
    'Profile':{for(final row in rows.where((r)=>belongsToSmartScope(r,scope)))
      if(smartProfile(row)!=null&&smartProfile(row)!.isNotEmpty)smartProfile(row)!},
  }};

  void jumpSmart(int target,double offset){
    anchors[target].cancel();visibleIds.remove(target);
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||tab!=target||!scrolls[target].hasClients)return;
      final c=scrolls[target];
      c.jumpTo(offset.clamp(0.0,c.position.maxScrollExtent).toDouble());
    });
  }
  void openSmart(DesktopSmartCollection collection){
    if(!desktopCanNavigate||!smartCollectionsAvailable)return;
    final was=tab;
    if(activeSmartId==null){
      rememberBrowse();
      ordinarySmartTab=tab;ordinarySmartSearch=search.text;
      if(scrolls[tab].hasClients)offsets[tab]=scrolls[tab].offset;
    }
    setState((){
      endSelection();search.clear();activeSmartId=collection.id;tab=collection.scope;restoreBrowse();
      collectionDirection=was==tab?0:tab>was?1:-1;collectionRevision++;
    });
    jumpSmart(tab,0);
  }
  void leaveSmart({bool restoreOriginal=true}){
    if(activeSmartId==null)return;
    final target=restoreOriginal?(ordinarySmartTab??tab):tab;
    final text=target==ordinarySmartTab?ordinarySmartSearch:'';
    setState((){
      activeSmartId=null;ordinarySmartTab=null;ordinarySmartSearch='';
      endSelection();tab=target;restoreBrowse();search.text=text;
      collectionDirection=0;collectionRevision++;
    });
    jumpSmart(target,offsets[target]??0.0);
  }

  Future<void> editSmartCollection([DesktopSmartCollection? existing])async{
    if(!smartCollectionsAvailable||!desktopCanNavigate||tab==3)return;
    if(rows.any((r)=>r['kind']=='project'&&r['summary']==null)){
      setState(()=>busy=true);
      try{await loadSummaries();}catch(_){/* Unavailable profile metadata cannot match a saved rule. */}
      finally{if(mounted)setState(()=>busy=false);}
      if(!mounted||!currentLibrary)return;
    }
    final rules=<String,String>{
      for(final entry in filters.entries)
        if(entry.key!='Profile'&&DesktopSmartCollection.validRule(entry.key,entry.value))entry.key:entry.value,
    };
    if(filters['Profile']!=null){
      for(final row in rows.where(belongs)){
        final raw=smartProfile(row);
        if(raw!=null&&labels(row)['Profile']==filters['Profile']){rules['Profile']=raw;break;}
      }
    }
    final initial=existing??DesktopSmartCollection(id:DateTime.now().microsecondsSinceEpoch.toString(),
      name:'',scope:tab,order:DesktopSmartCollection.orders.contains(order)?order:'Recent',rules:rules);
    final result=await _motionActionDialog<DesktopSmartCollection>(context,(_)=>_DesktopSmartCollectionEditor(
      initial:initial,creating:existing==null,options:smartRuleOptions(),
      otherNames:{for(final item in smartCollections)if(item.id!=initial.id)item.name.toLowerCase()}),
      conserveMotion:studio.motionConserve);
    if(result==null||!mounted||!currentLibrary||busy||pinning)return;
    setState(()=>busy=true);
    try{
      final raw=await bridge.invokeMethod<String>('saveDesktopSmartCollection',jsonEncode(result.toJson()));
      final next=DesktopSmartCollection.decode(raw);
      if(next==null)throw StateError('Invalid smart collection response');
      if(!mounted)return;
      setState((){smartCollections=next;busy=false;});
      openSmart(result);
    }catch(_){if(mounted)notice(context,tr('Could not save smart collection'));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> removeSmartCollection(DesktopSmartCollection collection)async{
    if(!desktopCanNavigate||!smartCollectionsAvailable)return;
    final confirmed=await _desktopRemovalConfirmation('Remove smart collection',
      'Only the saved view is removed. Photos and albums are unchanged.',
      'Remove smart collection',const ValueKey('windows-smart-remove-confirm'));
    if(confirmed!=true||!mounted||!currentLibrary)return;
    setState(()=>busy=true);
    try{
      final raw=await bridge.invokeMethod<String>('removeDesktopSmartCollection',collection.id);
      final next=DesktopSmartCollection.decode(raw);
      if(next==null)throw StateError('Invalid smart collection response');
      if(!mounted)return;
      if(activeSmartId==collection.id)leaveSmart();
      setState(()=>smartCollections=next);
    }catch(_){if(mounted)notice(context,tr('Could not remove smart collection'));}
    finally{if(mounted)setState(()=>busy=false);}
  }

  Widget smartCollectionMenu()=>PopupMenuButton<String>(
    key:const ValueKey('windows-smart-menu'),
    enabled:desktopCanNavigate&&smartCollectionsAvailable,
    tooltip:tr('Smart collections'),icon:const _StudioIcon(Icons.folder_special_outlined),
    onSelected:(id){
      if(id=='new'){unawaited(editSmartCollection());return;}
      for(final item in smartCollections)if(item.id==id){openSmart(item);return;}
    },
    itemBuilder:(_)=>[
      PopupMenuItem(value:'new',enabled:tab!=3,
        child:Text(tr('New smart collection'))),
      if(smartCollections.isNotEmpty)const PopupMenuDivider(),
      for(final collection in smartCollections)
        CheckedPopupMenuItem(key:ValueKey('windows-smart-open:${collection.id}'),
          value:collection.id,checked:collection.id==activeSmartId,
          child:Text(collection.name,maxLines:2,overflow:TextOverflow.ellipsis)),
    ]);
  Widget smartCollectionBar(DesktopSmartCollection collection)=>Padding(
    padding:const EdgeInsets.symmetric(horizontal:12),child:Material(
      color:Theme.of(context).colorScheme.surfaceContainerLow,borderRadius:BorderRadius.circular(8),
      child:Padding(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),
        child:Wrap(key:const ValueKey('windows-smart-active'),spacing:6,runSpacing:2,
          crossAxisAlignment:WrapCrossAlignment.center,children:[
          Semantics(header:true,child:Text('${tr('Smart collection')}: ${collection.name}')),
          Text('· ${tr(DesktopSmartCollection.scopes[collection.scope])}',style:Theme.of(context).textTheme.bodySmall),
          IconButton(key:const ValueKey('windows-smart-edit'),tooltip:tr('Edit smart collection'),
            icon:const _StudioIcon(Icons.edit_outlined),
            onPressed:desktopCanNavigate&&smartCollectionsAvailable?()=>editSmartCollection(collection):null),
          IconButton(key:const ValueKey('windows-smart-remove'),tooltip:tr('Remove smart collection'),
            icon:const _StudioIcon(Icons.delete_outline),
            onPressed:desktopCanNavigate&&smartCollectionsAvailable?()=>removeSmartCollection(collection):null),
          IconButton(key:const ValueKey('windows-smart-close'),tooltip:tr('Close smart collection'),
            icon:const _StudioIcon(Icons.close),onPressed:desktopCanNavigate?()=>leaveSmart():null),
        ]))));


  Map<String,DesktopLibraryClassification> classifications=const {};
  bool classificationAvailable=false,classificationFailed=false;
  bool get desktopClassification=>_desktop&&tab!=3&&classificationAvailable;
  DesktopLibraryClassification classification(Map row)=>classifications[_identity(row)]??DesktopLibraryClassification.empty;
  Future<void> loadDesktopClassification()async{
    if(!_desktop)return;
    try{
      final raw=await bridge.invokeMethod<String>('desktopLibraryClassification');
      final loaded=DesktopLibraryClassification.decode(raw);
      if(!mounted)return;
      classificationAvailable=loaded!=null;classificationFailed=raw!=null&&loaded==null;
      if(loaded!=null)classifications=loaded;
    }catch(_){if(mounted){classificationAvailable=false;classificationFailed=true;}}
  }

  final libraryKeys=FocusNode(debugLabel:'Library records');
  final librarySearch=FocusNode(debugLabel:'Library search');
  String? cursor;
  int gridColumns=1;
  double gridStride=1;

  List<_RowData> desktopTargets(_RowData row)=>_desktop&&selected.contains(keyOf(row))
    ?visible().where((item)=>selected.contains(keyOf(item))).toList():[row];

  void selectVisible(List<String> ids,{bool invert=false}){
    libraryKeys.requestFocus();
    final next=ids.where((id)=>!invert||!selected.contains(id)).toList();
    setState((){
      if(next.isEmpty){endSelection();return;}
      selected.clear();
      selected.addAll(next);
      selectionMode=true;
      cursor=desktopSelectionAnchor=next.first;
    });
  }

  void revealRecord(int index){
    final controller=scrolls[tab];
    if(!controller.hasClients||!controller.position.hasContentDimensions)return;
    final top=gridPadding+(index~/gridColumns)*gridStride;
    final last=top+gridStride-gridGap-controller.position.viewportDimension;
    final offset=top<controller.offset?top:math.max(controller.offset,math.min(top,last));
    final target=offset.clamp(0.0,controller.position.maxScrollExtent).toDouble();
    if(target!=controller.offset)controller.jumpTo(target);
  }

  KeyEventResult libraryKey(KeyEvent event,List<_RowData> list,List<String> ids){
    const ignored=KeyEventResult.ignored,handled=KeyEventResult.handled;
    if(event is KeyUpEvent||busy||pinning||openingActions||openingMuseum||openingSlideshow||
        !currentLibrary||!studio.foreground||showingGallery)return ignored;
    final keys=HardwareKeyboard.instance,key=event.logicalKey;
    if(keys.isAltPressed||keys.isMetaPressed)return ignored;
    final ctrl=keys.isControlPressed,shift=keys.isShiftPressed;
    if(librarySearch.hasFocus){
      if(key!=LogicalKeyboardKey.escape)return ignored;
      libraryKeys.requestFocus();
      return handled;
    }
    if(studio.desktopTextInputFocused())return ignored;
    if(ctrl&&!shift&&key==LogicalKeyboardKey.keyF&&!selectionMode&&tab!=3){
      librarySearch.requestFocus();
      search.selection=TextSelection(baseOffset:0,extentOffset:search.text.length);
      return handled;
    }
    if(ids.isEmpty)return ignored;
    if(ctrl&&!shift&&(key==LogicalKeyboardKey.keyA||key==LogicalKeyboardKey.keyI)){
      if(event is KeyDownEvent)selectVisible(ids,invert:key==LogicalKeyboardKey.keyI);
      return handled;
    }
    final index=ids.indexOf(cursor??'');
    final scroll=scrolls[tab];
    if(!scroll.hasClients||!scroll.position.hasContentDimensions)return ignored;
    final page=math.max(1,(scroll.position.viewportDimension/gridStride).floor())*gridColumns;
    final direction=Directionality.of(context)==TextDirection.rtl?-1:1;
    final delta=switch(key){
      LogicalKeyboardKey.arrowLeft=>-direction,LogicalKeyboardKey.arrowRight=>direction,
      LogicalKeyboardKey.arrowUp=>-gridColumns,LogicalKeyboardKey.arrowDown=>gridColumns,
      LogicalKeyboardKey.pageUp=>-page,LogicalKeyboardKey.pageDown=>page,
      LogicalKeyboardKey.home=>-ids.length,LogicalKeyboardKey.end=>ids.length,
      _=>null,
    };
    if(delta!=null){
      final first=(scroll.offset/gridStride).floor()*gridColumns;
      final next=(index<0&&delta.abs()<ids.length?first:math.max(0,index)+delta).clamp(0,ids.length-1).toInt();
      libraryKeys.requestFocus();
      setState((){
        cursor=ids[next];
        if(shift){
          desktopSelectionAnchor??=ids[index<0?next:index];
          if(!ctrl)selected.clear();
          selected.addAll(desktopSelectionRange(ids,desktopSelectionAnchor,ids[next]));
        }else if(!ctrl){
          desktopSelectionAnchor=ids[next];
          selected..clear()..add(ids[next]);
        }
        selectionMode=selected.isNotEmpty;
      });
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(mounted&&currentLibrary&&cursor==ids[next])revealRecord(next);
      });
      return handled;
    }
    if(event is! KeyDownEvent||shift)return ignored;
    if(key==LogicalKeyboardKey.space&&index>=0&&libraryKeys.hasPrimaryFocus){
      toggle(list[index]);libraryKeys.requestFocus();
      return handled;
    }
    if(ctrl)return ignored;
    final picks=list.where((r)=>selected.contains(keyOf(r))).toList();
    if(key==LogicalKeyboardKey.delete&&tab!=1&&picks.isNotEmpty){
      run(()=>remove(picks));
      return handled;
    }
    if((key==LogicalKeyboardKey.enter||key==LogicalKeyboardKey.numpadEnter)&&picks.isNotEmpty){
      actions(picks);
      return handled;
    }
    return ignored;
  }

  Widget bulkTools(List<_RowData> picks,List<String> ids)=>SizedBox(height:56,
    child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:DesktopStripWheel(
      child:Row(key:const ValueKey('windows-library-bulk'),children:[
        IconButton(tooltip:'${tr("Invert selection")} (Ctrl+I)',icon:const _StudioIcon(Icons.flip_to_back),
          onPressed:busy||pinning?null:()=>selectVisible(ids,invert:true)),
        if(picks.isNotEmpty)for(final item in <(String,IconData)>[
          ('Set album',Icons.folder_outlined),
          if(picks.length>=2&&picks.length<=4)('Compare',Icons.compare_outlined),
          if(picks.length==1)('Export PNG',Icons.download_outlined) else ('Export ZIP',Icons.archive_outlined),
          if(desktopClassification&&picks.every((row)=>DesktopLibraryClassification.validKey(_identity(row))))...[
            ('Star rating',Icons.star_outline),('Colour label',Icons.label_outline),
          ],
        ])TextButton.icon(key:ValueKey('windows-bulk-${item.$1}'),
          icon:_StudioIcon(item.$2,size:18),label:Text(tr(item.$1)),
          onPressed:busy||pinning?null:()=>_applyActionChoice(item.$1,picks)),
      ]))));

  String? desktopSelectionAnchor;
  final search=TextEditingController();
  _SavedThumbnailCache get thumbnails=>studio.libraryPhotoPreviews;
  bool selectionMode=false;
  bool favouriteGallery=false,direct=false,immersive=false,galleryRoom=false;
  bool get full=>immersive&&showingGallery;
  String? galleryFocusedId;
  static const gridPadding=_WinSpace.panel,gridGap=_WinSpace.gutter;
  late final desktopThumbnailSizes=_desktopLibraryThumbnailSizes[studio]??=
    <int,DesktopLibraryThumbnailSize>{};
  DesktopLibraryThumbnailSize get desktopThumbnailSize=>
    desktopThumbnailSizes[tab]??DesktopLibraryThumbnailSize.standard;
  final desktopThumbnailReflowKey=GlobalKey<_DesktopLibraryThumbnailReflowState>();
  int desktopThumbnailRevision=0;
  Widget desktopThumbnailSizeMenu()=>PopupMenuButton<DesktopLibraryThumbnailSize>(
    key:ValueKey(_desktop?'windows-library-thumbnail-size':'android-library-thumbnail-size'),
    tooltip:tr('Size'),
    enabled:!busy&&!pinning,
    icon:const _StudioIcon(Icons.photo_size_select_actual_outlined),
    initialValue:desktopThumbnailSize,
    onOpened:()=>desktopThumbnailReflowKey.currentState?.finish(),
    onSelected:(value){
      if(value==desktopThumbnailSize)return;
      setState((){desktopThumbnailSizes[tab]=value;desktopThumbnailRevision++;});
    },
    itemBuilder:(_)=>[
      for(final value in DesktopLibraryThumbnailSize.values)
        CheckedPopupMenuItem<DesktopLibraryThumbnailSize>(value:value,checked:desktopThumbnailSize==value,
          child:Text(tr(value.label))),
    ]);
  late final desktopViews=_desktopLibraryViews[studio]??=<int,DesktopLibraryView>{};
  DesktopLibraryView get desktopView=>desktopViews[tab]??DesktopLibraryView.grid;
  Widget desktopViewMenu()=>PopupMenuButton<DesktopLibraryView>(
    key:const ValueKey('windows-library-view'),
    tooltip:tr(desktopView.label),
    enabled:!busy&&!pinning,
    icon:_StudioIcon(desktopView.icon),
    initialValue:desktopView,
    onSelected:(value)=>setState(()=>desktopViews[tab]=value),
    itemBuilder:(_)=>[
      for(final value in DesktopLibraryView.values)
        CheckedPopupMenuItem<DesktopLibraryView>(value:value,checked:desktopView==value,
          child:Text(tr(value.label))),
    ]);
  bool get showingGallery=>activeSmartId==null&&tab==1&&favouriteGallery&&!selectionMode&&selected.isEmpty;
  void restoreGalleryGrid(){
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||tab!=1||showingGallery||!scrolls[1].hasClients)return;
      final c=scrolls[1],ids=visibleIds[1]??const <String>[];
      final target=anchors[1].revealIndexOffset(c,offsets[1]??0.0,
        ids.indexOf(galleryFocusedId??''),padding:gridPadding,gap:gridGap);
      anchors[1].cancel();
      offsets[1]=target;c.jumpTo(target);
    });
  }
  void toggleGallery(){
    FocusManager.instance.primaryFocus?.unfocus();
    if(scrolls[1].hasClients){
      final c=scrolls[1],ids=visibleIds[1]??const <String>[];
      offsets[1]=c.offset;
      if(!favouriteGallery){
        final index=anchors[1].visibleIndex(c,ids.length,ids.indexOf(galleryFocusedId??''),
          padding:gridPadding,gap:gridGap);
        if(index!=null)galleryFocusedId=ids[index];
      }
    }
    setState((){
      favouriteGallery=!favouriteGallery;
      collectionDirection=(visibleIds[1]?.isNotEmpty??false)?(favouriteGallery?1:-1):0;
      collectionRevision++;
    });
    rememberBrowse(persist:true);
    if(!favouriteGallery)restoreGalleryGrid();
  }
  void switchGalleryRoom(bool next){
    if(galleryRoom==next)return;
    setState((){
      galleryRoom=next;
      collectionDirection=next?1:-1;
      collectionRevision++;
    });
  }
  // Home may preselect an artwork outside the saved collection filter.
  // Reveal the collection for that selection only; never edit its browse
  // preferences just to make the requested artwork actionable.
  bool temporarySelectionScope=false;
  void endSelection(){cursor=null;selected.clear();selectionMode=false;temporarySelectionScope=false;desktopSelectionAnchor=null;}
  final anchors=List.generate(4,(_)=>_LibraryGridAnchor());
  // Retain the same presentation/scroll element when the desktop rail
  // appears or disappears during window resizing or gallery fullscreen.
  final desktopPresentationKey=GlobalKey();
  final visibleIds=<int,List<String>>{};
  String thumbnailKey(Map r)=>r['hash'] is String?"raster/${r['hash']}":_identity(r);
  Future<Uint8List?> photoThumbnail(Map r)=>thumbnails.load(r['id'],r['kind']=='favorite',identity:thumbnailKey(r));
  final scrolls=List.generate(4,(_)=>ScrollController(keepScrollOffset:false));
  final filters=<String,String>{};
  String order='Recent';
  List<_RowData> rows=[],trash=[];
  final offsets=<int,double>{};
  late int previousTab=widget.start;
  int collectionRevision=0,collectionDirection=1;
  void switchTab(int next){
    final leavingSmart=activeSmartId!=null;
    if(leavingSmart)leaveSmart(restoreOriginal:false);
    if(next==tab)return;
    if(next==3)previousTab=tab;
    if(!leavingSmart&&scrolls[tab].hasClients)offsets[tab]=scrolls[tab].offset;
    setState((){
      rememberBrowse();endSelection();search.clear();
      collectionDirection=tab<3&&next<3?(next>tab?1:-1):0;collectionRevision++;
      tab=next;restoreBrowse();
    });
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||next!=tab||!scrolls[next].hasClients)return;
      final c=scrolls[next];
      c.jumpTo((offsets[next]??0.0).clamp(0.0,c.position.maxScrollExtent).toDouble());
    });
  }
  Map tags={};
  bool busy=true,openingActions=false,openingMuseum=false,openingSlideshow=false,pinning=false,loaded=false;
  // A project favourite renders a full-size immutable copy. Keep that work
  // serial on the native worker, without blocking taps on other thumbnails.
  final pinQueue=<String,_RowData>{};
  final confirmedPins=<String>{};
  // Identical deliveries linked to different editable projects still need
  // independent native acknowledgements to protect both project records.
  String pinKey(Map r)=>r['kind']=='project'||r['hash']==null?_identity(r):
    "raster/${r['hash']}/${r['project']??''}";
  bool isPinned(Map r)=>r['star']==true||confirmedPins.contains(pinKey(r));
  Object? failure;
  _StudioState get studio=>widget.studio;
  @override void initState(){
    super.initState();
    if(_desktop&&widget.select==null){
      offsets.addAll(studio.desktopLibraryOffsets);
      for(int i=0;i<scrolls.length;i++){
        scrolls[i].addListener((){
          if(tab==i&&activeSmartId==null&&search.text.isEmpty&&scrolls[i].positions.length==1){
            studio.desktopLibraryOffsets[i]=scrolls[i].offset;
          }
        });
      }
    }
    restoreBrowse();reload(first:true);
  }
  void rememberBrowse({bool persist=false}){
    if(tab==3||activeSmartId!=null)return;
    studio.libraryOrders[tab]=order;
    studio.libraryFilters[tab]=Map.of(filters);
    if(persist){
      final data=jsonEncode({'direct':direct,'gallery':favouriteGallery,'focus':galleryFocusedId,for(final i in studio.libraryOrders.keys)
        '$i':{'order':studio.libraryOrders[i],'filters':studio.libraryFilters[i]??{}}});
      unawaited(bridge.invokeMethod<bool>('libraryBrowse',data).then<void>((_) {},
        onError:(Object _,StackTrace __){}));
    }
  }
  static const orders=['Recent','Oldest first','Name','Size','Date created','Recently sent','Most sent'];
  void readBrowse(Map data){
    final raw=data['browse'];
    if(raw is! Map)return;
    direct=raw['direct']==true;favouriteGallery=raw['gallery']==true;
    if(raw['focus'] is String)galleryFocusedId=raw['focus'];
    for(final entry in raw.entries){
      final i=int.tryParse(entry.key.toString()),value=entry.value;
      if(i==null||i<0||i>2||value is! Map)continue;
      final sort=value['order'];
      if(sort is String&&(orders.contains(sort)||_desktop&&DesktopLibraryClassification.sortKeys.contains(sort)))studio.libraryOrders[i]=sort;
      final saved=value['filters'];
      if(saved is Map)studio.libraryFilters[i]={
        for(final e in saved.entries)
          if(e.key is String&&e.value is String&&(const ['Favourites','Sent','Profile','Color','Dither','Frame','Album'].contains(e.key)||
            _desktop&&(e.key=='Star rating'&&DesktopLibraryClassification.ratingNames.contains(e.value)||
              e.key=='Colour label'&&DesktopLibraryClassification.labelNames.containsValue(e.value))))
            e.key as String:e.value as String
      };
    }
    restoreBrowse();
  }
  void restoreBrowse(){
    order=studio.libraryOrders[tab]??'Recent';
    filters..clear()..addAll(studio.libraryFilters[tab]??const {});
  }
  static const desktopCollectionLabels=['Projects','Favourites','Sent','Recently deleted'];
  static const desktopCollectionSemantics=['All projects','Favourites','Sent photos','Recently deleted'];
  static const desktopCollectionKeys=['home-recent','home-favourites','home-sent','windows-library-trash'];
  static const desktopCollectionIcons=[Icons.photo_library_outlined,Icons.favorite_border,
    Icons.send_outlined,Icons.delete_outline];

  String? get desktopAlbum=>tab==3||temporarySelectionScope||activeSmartId!=null?null:filters['Album'];
  List<String> desktopAlbums(){
    if(tab==3)return const [];
    final albums=<String>{
      for(final row in rows.where(belongs))
        if(row['album'] is String&&(row['album'] as String).isNotEmpty)row['album'] as String,
    }.toList();
    albums.sort((a,b){
      final folded=a.toLowerCase().compareTo(b.toLowerCase());
      return folded==0?a.compareTo(b):folded;
    });
    return albums;
  }
  bool get desktopCanNavigate=>!busy&&!pinning&&!selectionMode&&selected.isEmpty;
  void desktopChooseAlbum(String? album){
    if(!desktopCanNavigate||tab==3)return;
    if(activeSmartId!=null)leaveSmart(restoreOriginal:false);
    if(desktopAlbum==album)return;
    // An album is exactly the existing Album filter, not a new collection,
    // storage operation or browse mode. Other filters and search stay intact.
    setState((){
      if(album==null)filters.remove('Album');else filters['Album']=album;
      resetGrid();rememberBrowse(persist:true);
    });
  }
  void desktopChooseCollection(int index){
    if(!desktopCanNavigate)return;
    if(index==tab){desktopChooseAlbum(null);return;}
    switchTab(index);
  }
  Future<void> assignAlbum(List<_RowData> list,String name)async{
    for(final row in list){
      if(row['kind']=='project'){
        await _saveProjectField(tags,row['id'],'album',name);
      }else{
        await bridge.invokeMethod('libraryAlbum',{'name':row['id'],'stars':row['kind']=='favorite','album':name});
      }
    }
  }
  bool get stackView=>tab!=3&&!showingGallery&&!temporarySelectionScope&&
    activeSmartId==null&&filters.isEmpty&&search.text.trim().isEmpty;

  Future<void> changeStack(List<_RowData> items,{bool split=false,bool removeOne=false})async{
    if(!currentLibrary||!studio.foreground||busy||pinning||!stackView||
        items.any((r)=>!rows.contains(r)||!belongs(r)))return;
    final next=updatedStacks(items,split:split,removeOne:removeOne);
    if(next==null)return;
    setState(()=>busy=true);
    try{
      if(!await saveStacks(next)){
        throw StateError('libraryStacks');
      }
      if(!mounted)return;
      endSelection();
    }catch(_){
      if(mounted)notice(context,tr('Could not save stacks'));
    }finally{
      if(mounted)setState(()=>busy=false);
    }
  }

  Future<void> openMobileStack(List<String> group)async{
    if(busy||pinning||openingActions||selectionMode||!stackView)return;
    final member=await mobileStack(group,rows);
    if(member!=null&&currentLibrary&&rows.contains(member)&&!busy&&!pinning)openArtwork(member);
  }

  void openArtwork(_RowData row){
    if(variations.containsKey(keyOf(row))||tab==3||(!direct&&!full)){actions([row]);return;}
    if(tab==0){Navigator.pop(context,row['project']);return;}
    run(()=>preview(row));
  }

  Widget stackTarget(_RowData row,Widget child){
    final id=keyOf(row),group=stackFor[id];
    final expanded=group!=null&&expandedStacks.contains(group.first);
    bool accepts(_RowData source)=>stackView&&currentLibrary&&studio.foreground&&
      !busy&&!pinning&&!openingActions&&rows.contains(source)&&belongs(source)&&
      keyOf(source)!=id&&!selected.contains(id)&&!(group?.contains(keyOf(source))??false);
    return DragTarget<_RowData>(
      onWillAcceptWithDetails:(drop)=>accepts(drop.data),
      onAcceptWithDetails:(drop){
        if(!accepts(drop.data))return;
        final sources=selected.contains(keyOf(drop.data))
          ?visible().where((item)=>selected.contains(keyOf(item))).toList():[drop.data];
        changeStack([row,...sources]);
      },
      builder:(_,hover,__)=>Stack(fit:StackFit.expand,children:[
        child,
        if(group!=null)Align(alignment:AlignmentDirectional.bottomStart,
          child:Tooltip(message:tr(expanded?'Collapse stack':'Expand stack'),child:InkResponse(
            onTap:busy||pinning||selectionMode?null:!_desktop?()=>openMobileStack(group):()=>setState((){
              if(expanded)expandedStacks.remove(group.first);else expandedStacks.add(group.first);
            }),
            child:Container(key:ValueKey('stack-$id'),height:48,width:56,alignment:Alignment.center,
              constraints:const BoxConstraints(minWidth:48,maxWidth:80),
              child:Material(color:Theme.of(context).colorScheme.inverseSurface,
                borderRadius:BorderRadius.circular(8),child:Padding(padding:const EdgeInsets.all(4),
                  child:Row(mainAxisSize:MainAxisSize.min,children:[
                    Icon(expanded?Icons.expand_less:Icons.layers_outlined,size:18,color:Theme.of(context).colorScheme.onInverseSurface),
                    Flexible(child:Text(expanded?'${group.indexOf(id)+1}/${group.length}':'${group.length}',
                      maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:Theme.of(context).colorScheme.onInverseSurface))),
                  ]))))))),
        if(hover.isNotEmpty)IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(
          border:Border.all(color:_accentInk,width:3),color:_accentInk.withOpacity(.24),
          borderRadius:_artworkRadius),child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Chip(label:Text(tr('Stack images'))))))),
      ]));
  }
  Widget albumTarget(String name,Widget child){
    bool accepts(_RowData row)=>currentLibrary&&studio.foreground&&!busy&&!pinning&&tab!=3&&
      rows.contains(row)&&belongs(row)&&(desktopCanNavigate||selected.contains(keyOf(row)))&&
      desktopAlbums().contains(name)&&desktopTargets(row).any((r)=>r['album']!=name);
    return DragTarget<_RowData>(
      onWillAcceptWithDetails:(drop)=>accepts(drop.data),
      onAcceptWithDetails:(drop){
        if(!accepts(drop.data))return;
        final targets=desktopTargets(drop.data).where((r)=>r['album']!=name).toList();
        run(()=>assignAlbum(targets,name));
      },
      builder:(_,hover,__)=>ColoredBox(
        color:hover.isEmpty?Colors.transparent:_accentInk.withOpacity(.25),child:child));
  }
  Widget albumDrag(_RowData row,Widget child,bool enabled)=>Draggable<_RowData>(
    data:row,maxSimultaneousDrags:enabled?1:0,affinity:_desktop?null:Axis.horizontal,
    allowedButtonsFilter:(buttons)=>buttons==kPrimaryMouseButton,
    dragAnchorStrategy:pointerDragAnchorStrategy,
    feedback:Material(elevation:4,borderRadius:BorderRadius.circular(8),
      child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:220),
        child:Padding(padding:const EdgeInsets.all(10),
          child:Text(selected.length>1&&selected.contains(keyOf(row))?
            trFormat('{count} selected',{'count':selected.length}):row['name'],maxLines:1,overflow:TextOverflow.ellipsis)))),
    child:child);

  Widget desktopNavigation(){
    final albums=desktopAlbums();
    final album=desktopAlbum;
    final enabled=desktopCanNavigate;
    final theme=Theme.of(context);
    Widget item(String key,String label,String semantic,IconData icon,bool active,VoidCallback action,
        {bool nested=false})=>Semantics(
      key:ValueKey(key),button:true,selected:active,enabled:enabled,label:semantic,
      excludeSemantics:true,onTap:enabled?action:null,
      child:Padding(padding:EdgeInsetsDirectional.only(start:nested?_inset:0,bottom:2),child:ListTile(
        dense:true,visualDensity:highContrast?null:const VisualDensity(vertical:-1),
        minVerticalPadding:highContrast?null:6,
        enabled:enabled,selected:active,
        selectedColor:highContrast?_onAccent:_accentInk,
        selectedTileColor:highContrast?_accentInk:_lilacWash,
        shape:_desktopControlShape,contentPadding:_WinSpace.rail,
        minLeadingWidth:_WinSpace.icon,horizontalTitleGap:_gap,
        leading:_StudioIcon(icon,size:18),
        title:Tooltip(message:label,
          child:Text(label,maxLines:2,overflow:TextOverflow.ellipsis,
            style:active?const TextStyle(fontWeight:FontWeight.w600):null)),
        onTap:enabled?action:null)));
    return Material(key:const ValueKey('windows-library-navigation'),
      color:highContrast?surface:theme.colorScheme.surfaceContainerLow,
      child:DecoratedBox(decoration:BoxDecoration(
        border:BorderDirectional(end:BorderSide(color:_hairline))),
        child:ListView.builder(key:const ValueKey('home-library-tabs'),
          padding:const EdgeInsets.all(_gap),
          itemCount:desktopCollectionLabels.length+(albums.isEmpty?0:1+albums.length),
          itemBuilder:(_,i){
            if(i<desktopCollectionLabels.length)return item(desktopCollectionKeys[i],
              tr(desktopCollectionLabels[i]),tr(desktopCollectionSemantics[i]),desktopCollectionIcons[i],
              tab==i&&album==null,()=>desktopChooseCollection(i));
            if(i==desktopCollectionLabels.length)return Padding(
              padding:const EdgeInsetsDirectional.fromSTEB(8,16,8,8),
              child:Semantics(header:true,child:Text(tr('Album'),
                style:theme.textTheme.labelMedium?.copyWith(fontWeight:FontWeight.w600))));
            final name=albums[i-desktopCollectionLabels.length-1];
            return albumTarget(name,item('windows-library-album:$name',name,name,Icons.folder_outlined,
              album==name,()=>desktopChooseAlbum(name),nested:true));
          })));
  }
  Widget desktopBreadcrumb(){
    final album=desktopAlbum,collection=tr(desktopCollectionLabels[tab]);
    final theme=Theme.of(context);
    return Padding(padding:const EdgeInsets.fromLTRB(12,4,12,0),
      child:Align(alignment:AlignmentDirectional.centerStart,child:Wrap(
        key:const ValueKey('windows-library-location'),spacing:4,runSpacing:2,
        crossAxisAlignment:WrapCrossAlignment.center,children:[
          Text(tr('Library'),style:theme.textTheme.bodySmall),
          const _StudioIcon(Icons.chevron_right,size:16),
          if(album==null)Semantics(header:true,child:Text(collection,style:theme.textTheme.titleSmall))
          else ...[
            TextButton(key:const ValueKey('windows-library-location-root'),
              onPressed:desktopCanNavigate?()=>desktopChooseAlbum(null):null,
              style:TextButton.styleFrom(minimumSize:const Size(0,36),
                padding:const EdgeInsets.symmetric(horizontal:8)),
              child:Text(collection)),
            const _StudioIcon(Icons.chevron_right,size:16),
            Semantics(header:true,child:Tooltip(message:album,triggerMode:TooltipTriggerMode.manual,
              child:Text(album,maxLines:1,overflow:TextOverflow.ellipsis,style:theme.textTheme.titleSmall))),
          ],
        ])));
  }
  Widget desktopEmptyCollection(String label,bool filtered){
    final theme=Theme.of(context);
    final icon=filtered?Icons.search_off:const [
      Icons.photo_library_outlined,Icons.favorite_border,Icons.send_outlined,Icons.delete_outline,
    ][tab];
    return LayoutBuilder(builder:(ctx,box)=>Center(child:SingleChildScrollView(
      primary:false,padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),
      child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:360),
        child:Column(key:const ValueKey('windows-library-empty'),mainAxisSize:MainAxisSize.min,children:[
          if(box.maxHeight>=100)...[
            ExcludeSemantics(child:_StudioIcon(icon,size:32,color:theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height:12),
          ],
          Text(label,textAlign:TextAlign.center,style:theme.textTheme.titleSmall),
        ])))));
  }
  void resetGrid(){
    if(activeSmartId!=null){jumpSmart(tab,0);return;}
    anchors[tab].cancel();visibleIds.remove(tab);offsets[tab]=0;
    if(scrolls[tab].hasClients)scrolls[tab].jumpTo(0);
  }
  @override void dispose(){
    if(_desktop&&loaded&&tab<3&&activeSmartId==null)studio.desktopLibraryTab=tab;
    rememberBrowse(persist:loaded&&favouriteGallery);search.dispose();librarySearch.dispose();libraryKeys.dispose();
    for(final c in scrolls)c.dispose();
    super.dispose();
  }
  Future<void> reload({bool first=false})async{
    try{
      final loadedIndex=await _libraryController.load(first?widget.initialIndex:null);
      final data=loadedIndex.index,projects=loadedIndex.projects;
      if(!mounted)return;
      if(first)readBrowse(data);
      rows=libraryRecords(projects,data);
      tags=data['tags'];
      readStacks(data['stacks']);
      if(_desktop){await loadDesktopClassification();await loadSmartCollections();}
      if(!mounted)return;
      // Persisted recipe filters must not produce false empty results.
      if(studio.libraryFilters.values.any((f)=>f.keys.any((k)=>const ['Profile','Color','Dither'].contains(k)))||
        smartCollections.any((view)=>view.rules.containsKey('Profile'))){
        try{await loadSummaries();}catch(e){if(mounted)notice(context,e);}
        if(!mounted)return;
      }
      confirmedPins.clear();
      trash=[for(final r in data['trash']){...Map<String,dynamic>.from(r),
        'name':r['tags']?['name']??_dateLabel(r['date'])}];
      if(first&&widget.select!=null&&rows.any((r)=>belongs(r)&&keyOf(r)==widget.select)){
        selected.add(widget.select!);selectionMode=true;temporarySelectionScope=true;
      }
      final active={for(final r in rows.where((r)=>r['kind']!='project'))thumbnailKey(r)};
      thumbnails.retain(active);
      // Warm immutable raster thumbnails already painted on the Home shelf.
      final warm=[for(final cache in studio.homeSavedCaches)cache.warmPreviews(studio.savedShelfVersion)];
      for(final r in rows.where((r)=>r['kind']!='project')){
        final key=thumbnailKey(r);
        if(thumbnails.containsKey(key))continue;
        final bytes=warm[r['kind']=='favorite'?0:1][r['id']];
        if(bytes!=null&&bytes.isNotEmpty)thumbnails.seed(key,bytes);
      }
      selected.retainAll({for(final r in (tab==3?trash:rows))keyOf(r)});
      if(temporarySelectionScope&&selected.isEmpty)endSelection();
      failure=null;loaded=true;
      if(first&&_desktop&&offsets.containsKey(tab)){
        final initial=tab;
        WidgetsBinding.instance.addPostFrameCallback((_){
          if(!mounted||tab!=initial||scrolls[tab].positions.length!=1)return;
          final c=scrolls[tab];
          c.jumpTo(offsets[tab]!.clamp(0.0,c.position.maxScrollExtent).toDouble());
        });
      }
    }catch(e){failure=e;}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> run(Future<void> Function() work)async{
    if(busy||pinning)return;
    setState(()=>busy=true);
    try{await work();}
    catch(e){if(mounted)notice(context,e);}
    finally{
      if(mounted&&ModalRoute.isCurrentOf(context)==true){endSelection();await reload();}
    }
  }
  Future<void> batchProfile(List<_RowData> list)async{
    final profiles=studio.catalog['Profile'] as List;
    ModalRoute<dynamic>? route;
    final id=await _adaptiveTool<int>(context:context,showDragHandle:true,
      sheetAnimationStyle:studio.motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
      builder:(ctx){
        route=ModalRoute.of(ctx);
        return SafeArea(child:ListView(shrinkWrap:true,children:[
          ListTile(title:Text(tr('Prepare favourites')),subtitle:Text(tr('Keep each project’s framing and save new images to Favourites.'))),
          for(final i in catalogOptionIds('Profile',profiles,catalog:studio.catalog))if(i!=0)ListTile(title:Text(optionName('Profile',profiles[i],studio.proEdit)),
            onTap:()=>Navigator.pop(ctx,i))
        ]));
      });
    // Leave the selected artwork and its controls steady while the picker exits.
    await route?.completed;
    if(!mounted||id==null||busy||pinning)return;
    queueFavorites([for(final r in list){...r,'batchProfile':id}]);
  }
  void queueFavorites(List<_RowData> list){
    if(!mounted||busy)return;
    final additions=<String,_RowData>{};
    for(final row in list){
      final key=pinKey(row);
      if((row['batchProfile']!=null||!isPinned(row))&&!pinQueue.containsKey(key))additions.putIfAbsent(key,()=>row);
    }
    if(additions.isEmpty)return;
    final start=!pinning;
    setState((){
      pinQueue.addAll(additions);
      endSelection();
      pinning=true;
    });
    if(start)unawaited(drainFavorites());
  }
  Future<void> drainFavorites()async{
    final failed=<String>{};
    try{
      do{
        while(mounted&&pinQueue.isNotEmpty){
          final entry=pinQueue.entries.first;
          var saved=false;
          try{
            final row=entry.value;
            await prepare(row);
            if(row['batchProfile']!=null){
              final original=Map<String,num>.from(row['edit']);
              row['edit']={...profileEdit(row['batchProfile'],studio.catalog,{...studio.defaults}),
                for(final key in _framing)if(original.containsKey(key))key:original[key]!};
            }
            saved=await bridge.invokeMethod<bool>('libraryPin',await prepare(row))==true;
          }catch(_){/* Keep this item retryable; continue with other requests. */}
          if(!mounted)return;
          setState((){
            pinQueue.remove(entry.key);
            if(saved){confirmedPins.add(entry.key);failed.remove(entry.key);}
            else{failed.add(entry.key);}
          });
        }
        if(!mounted)return;
        // Coalesce the expensive authoritative index/projects reads. Taps
        // during this refresh are accepted and processed in the next batch.
        await reload();
      }while(mounted&&pinQueue.isNotEmpty);
    }finally{
      if(mounted){
        setState(()=>pinning=false);
        if(failed.isNotEmpty)notice(context,tr('Could not save favourites'));
      }
    }
  }
  void clear(){
    search.clear();endSelection();
    if(activeSmartId!=null){jumpSmart(tab,0);return;}
    filters.clear();order='Recent';rememberBrowse(persist:true);resetGrid();
  }
  String keyOf(Map r)=>tab==3?r['token']:_identity(r);
  void toggle(Map r)=>setState((){
    selectionMode=true;
    if(_desktop){
      cursor=desktopSelectionAnchor=keyOf(r);libraryKeys.requestFocus();
    }else{FocusManager.instance.primaryFocus?.unfocus();}
    if(!selected.remove(keyOf(r)))selected.add(keyOf(r));
    if(selected.isEmpty)endSelection();
  });
  bool desktopModifierSelection(_RowData r){
    if(!_desktop||showingGallery||busy||pinning)return false;
    final keys=HardwareKeyboard.instance.logicalKeysPressed;
    final control=keys.contains(LogicalKeyboardKey.controlLeft)||keys.contains(LogicalKeyboardKey.controlRight);
    final shift=keys.contains(LogicalKeyboardKey.shiftLeft)||keys.contains(LogicalKeyboardKey.shiftRight);
    final id=keyOf(r);
    libraryKeys.requestFocus();
    cursor=id;
    if(!control&&!shift){desktopSelectionAnchor=id;return false;}
    setState((){
      selectionMode=true;
      if(shift){
        selected.addAll(desktopSelectionRange(visible().map(keyOf).toList(),desktopSelectionAnchor,id));
        desktopSelectionAnchor??=id;
      }else{
        if(!selected.remove(id))selected.add(id);
        desktopSelectionAnchor=id;
      }
      if(selected.isEmpty)endSelection();
    });
    return true;
  }
  void desktopMarqueeSelection(List<String> hits,bool additive){
    if(!currentLibrary||!studio.foreground||busy||pinning||showingGallery)return;
    final visibleKeys=visible().map(keyOf).toSet();
    final currentHits=hits.where(visibleKeys.contains).toList();
    setState((){
      if(!additive)selected.clear();
      selected.retainAll(visibleKeys);
      selected.addAll(currentHits);
      if(selected.isEmpty)endSelection();
      else{
        selectionMode=true;
        if(currentHits.isNotEmpty)cursor=desktopSelectionAnchor=currentHits.last;
      }
    });
  }
  bool belongs(Map r)=>switch(tab){
    0=>r['kind']=='project',
    1=>r['kind']=='favorite'||r['kind']=='project'&&r['star']==true&&r['pinned']!=true,
    2=>r['kind']=='sent',
    _=>true
  };
  List<_RowData> visible(){
    final query=_ProjectSearchQuery(search.text.toLowerCase().trim());
    final smart=activeSmart,chosenOrder=browseOrder;
    final list=(tab==3?trash:rows).where((r){
      if(!belongs(r))return false;
      final fields=labels(r);
      if(!query.matches([r['name'],...fields.values,_dateLabel(r['date'])].join(' ')))return false;
      if(smart!=null)return smart.matches(r,classification(r),classificationAvailable:classificationAvailable,profile:smartProfile(r));
      return temporarySelectionScope||filters.entries.every((e)=>switch(e.key){
        'Favourites'=>r['star']==true,
        'Sent'=>((r['count']??0)>0)==(e.value=='Sent'),
        'Star rating'=>!desktopClassification||classification(r).ratingName==e.value,
        'Colour label'=>!desktopClassification||classification(r).labelName==e.value,
        _=>fields[e.key]==e.value
      });
    }).toList();
    final field=switch(chosenOrder){'Size'=>'size','Most sent'=>'count','Recently sent'=>'sent','Date created'=>'created',_=>'date'};
    list.sort((a,b){
      if(desktopClassification&&DesktopLibraryClassification.sortKeys.contains(chosenOrder)){
        final one=classification(a),two=classification(b);
        final cmp=chosenOrder=='Highest rating'?two.rating.compareTo(one.rating):one.colourOrder.compareTo(two.colourOrder);
        if(cmp!=0)return cmp;
      }
      if(chosenOrder=='Name')return (a['name'] as String).compareTo(b['name']);
      if(chosenOrder=='Oldest first'){
        final cmp=(a['date'] as num).compareTo(b['date'] as num);
        return cmp!=0?cmp:keyOf(a).compareTo(keyOf(b));
      }
      final cmp=((b[field]??0) as num).compareTo(a[field]??0);
      return cmp!=0?cmp:keyOf(a).compareTo(keyOf(b));
    });
    return grouped(consolidate(list));
  }
  Future<void> loadSummaries()async{
    final raw=await bridge.invokeMethod<String>('librarySummaries');
    final summary=jsonDecode(raw??'{}') as Map;
    for(final row in rows.where((r)=>r['kind']=='project')){
      row['summary']=summary[row['id']]??{};
    }
  }
  Future<void> filter()async{
    if(busy||pinning)return;
    if(activeSmart!=null){await editSmartCollection(activeSmart);return;}
    // Only fetch recipe fields when filtering the project collection.
    if(tab!=2&&rows.any((r)=>belongs(r)&&r['kind']=='project'&&r['summary']==null)){
      setState(()=>busy=true);
      try{
        await loadSummaries();
      }catch(e){if(mounted)notice(context,e);}
      finally{if(mounted)setState(()=>busy=false);}
      if(!mounted)return;
    }
    final options=<String,Set<String>>{
      if(desktopClassification)...{
        'Star rating':DesktopLibraryClassification.ratingNames.toSet(),
        'Colour label':DesktopLibraryClassification.labelNames.values.toSet(),
      },
      'Favourites':{'Favourites'},'Sent':{'Sent','Never sent'},
    };
    for(final row in rows.where(belongs)){
      for(final e in labels(row).entries)(options[e.key]??=<String>{}).add(e.value);
    }
    if(_desktop){
      await _motionActionDialog<void>(context,(ctx)=>StatefulBuilder(builder:(ctx,update){
        final theme=Theme.of(ctx);
        return DesktopFormDialog(title:tr('Sort and filter'),width:580,
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(tr('Sort order'),style:theme.textTheme.titleSmall),
            const SizedBox(height:_WinSpace.related),
            Wrap(spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[
              for(final k in ['Recent','Oldest first','Name','Size',if(tab==0)'Date created','Recently sent','Most sent',if(desktopClassification)...DesktopLibraryClassification.sortKeys])
                ChoiceChip(key:ValueKey('library-order-$k'),label:Text(tr(k)),selected:order==k,
                  onSelected:(_){setState(()=>order=k);update((){});}),
            ]),
            for(final entry in options.entries)...[
              const SizedBox(height:_WinSpace.group),
              Text(tr(entry.key),style:theme.textTheme.titleSmall),
              const SizedBox(height:_WinSpace.related),
              Wrap(spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[
                for(final v in entry.value)FilterChip(key:ValueKey('library-filter-${entry.key}:$v'),
                  label:Text(entry.key=='Album'?v:tr(v)),selected:filters[entry.key]==v,
                  onSelected:(yes){setState((){if(yes){filters[entry.key]=v;}else{filters.remove(entry.key);}});update((){});}),
              ]),
            ],
          ]),
          actions:[
            TextButton(onPressed:(){setState(clear);Navigator.pop(ctx);},child:Text(tr('Clear filters'))),
            FilledButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Done'))),
          ]);
      }),conserveMotion:studio.motionConserve);
    }else await _adaptiveTool<void>(context:context,showDragHandle:true,isScrollControlled:true,
      sheetAnimationStyle:studio.motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
      builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>SafeArea(child:FractionallySizedBox(heightFactor:.72,
        child:ListView(padding:const EdgeInsets.symmetric(horizontal:20),children:[
          // At large text or in a long translation, allow the clear
          // action to take its own line rather than crowding out the title.
          Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,
            spacing:8,runSpacing:4,children:[
              Text(tr('Sort and filter'),style:Theme.of(ctx).textTheme.titleLarge),
              TextButton(onPressed:(){setState(clear);Navigator.pop(ctx);},child:Text(tr('Clear filters')))]),
          Wrap(spacing:6,children:[for(final k in ['Recent','Oldest first','Name','Size',if(tab==0)'Date created','Recently sent','Most sent',if(desktopClassification)...DesktopLibraryClassification.sortKeys])
            ChoiceChip(key:ValueKey('library-order-$k'),label:Text(tr(k)),selected:order==k,onSelected:(_){setState(()=>order=k);update((){});})]),
          for(final entry in options.entries)...[
            const Divider(),Text(tr(entry.key)),
            Wrap(spacing:6,children:[for(final v in entry.value)
              FilterChip(key:ValueKey('library-filter-${entry.key}:$v'),label:Text(entry.key=='Album'?v:tr(v)),selected:filters[entry.key]==v,
                onSelected:(yes){setState((){if(yes){filters[entry.key]=v;}else{filters.remove(entry.key);}});update((){});})])],
          FilledButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Done')))
        ])))));
    if(mounted){rememberBrowse(persist:true);resetGrid();}
  }
  static const _libraryController=LibraryController(bridge);
  int? exportCount;
  int exportTotal=0;
  Future<void> exportLibraryRows(List<_RowData> rows)async{
    exportTotal=rows.length;
    try{
      final cancelled=await _libraryController.export(rows,track:Platform.isAndroid,progress:(count){
        if(mounted&&count!=exportCount)setState(()=>exportCount=count);
      });
      if(mounted&&cancelled)notice(context,tr('Cancelled'));
    }finally{if(mounted&&exportCount!=null)setState(()=>exportCount=null);}
  }
  Future<_RowData> prepare(_RowData r)=>_prepareLibraryRecord(r,studio.defaults,studio.catalog);
  bool get currentLibrary=>mounted&&ModalRoute.isCurrentOf(context)==true;
  Future<void> send(_RowData r,{Future<dynamic>? actionExit})async{
    final bytes=await bridge.invokeMethod<Uint8List>('libraryReview',await prepare(r));
    // Read the approved image while the action sheet closes, but only
    // present it once the previous surface has completely left.
    await actionExit;
    if(currentLibrary&&bytes!=null)await openPage(context,
      Review(bytes,'Saved photo',hardware:studio.hardware,conserveMotion:studio.motionConserve),
      conserveMotion:studio.motionConserve,sideTransition:true,waitForExit:true);
  }
  Future<void> preview(_RowData r,{Future<dynamic>? actionExit})async{
    final bytes=await bridge.invokeMethod<Uint8List>('libraryProof',await prepare(r));
    await actionExit;
    if(!currentLibrary)return;
    if(bytes==null||bytes.isEmpty)throw StateError(tr('Preview unavailable'));
    final choice=await openPage<String>(context,_LibraryPreview(bytes,r['name'],
      editable:r['kind']=='project'||r['linked']==true,details:labels(r).values.join(' · '),
      conserveMotion:studio.motionConserve),
      conserveMotion:studio.motionConserve,sideTransition:true,waitForExit:true);
    if(!currentLibrary)return;
    if(choice=='Edit'){Navigator.pop(context,r['project']);return;}
    if(choice=='Send')await send(r);
  }
  Future<void> desktopSlideshow(List<_RowData> list)async{
    if(!_desktop||openingSlideshow||busy||pinning||selectionMode||selected.isNotEmpty||
        list.isEmpty||tab==3||!currentLibrary)return;
    // Snapshot the currently visible ordering, without mutating records or
    // rendering thumbnails for the rest of the collection ahead of time.
    final records=[for(final r in list)Map<String,dynamic>.of(r)];
    final ids=records.map(keyOf).toList();
    final focused=showingGallery?ids.indexOf(galleryFocusedId??''):
      anchors[tab].visibleIndex(scrolls[tab],ids.length,-1,padding:gridPadding,gap:gridGap)??0;
    var index=focused<0?0:focused;
    setState(()=>openingSlideshow=true);
    // A slideshow can be offered even if the native window mode is
    // unavailable. Only restore a mode we attempted to change.
    final restoreWindow=!studio.desktopFullscreen;
    bool nativeFullscreen=false;
    try{
      if(restoreWindow){
        try{await WindowsWindowMode.setFullscreen(true);nativeFullscreen=true;}
        catch(_){/* Keep the distraction-free in-app fallback. */}
      }
      if(!mounted||!currentLibrary||!studio.foreground)return;
      await openPage<void>(context,_DesktopLibrarySlideshow(
        names:[for(final r in records)r['name'] as String],start:index,
        conserveMotion:studio.motionConserve,
        onIndex:(value)=>index=value,
        loadProof:(value)async=>bridge.invokeMethod<Uint8List>('libraryProof',
          await prepare(Map<String,dynamic>.of(records[value])))),
        conserveMotion:true);
      if(mounted&&showingGallery)setState(()=>galleryFocusedId=ids[index]);
    }finally{
      if(restoreWindow){
        try{await WindowsWindowMode.setFullscreen(false);}
        catch(_){
          if(nativeFullscreen){
            try{await WindowsWindowMode.setFullscreen(false);}
            catch(_){if(mounted)notice(context,tr('Could not restore window mode'));}
          }
        }
      }
      if(mounted)setState(()=>openingSlideshow=false);
    }
  }
  Future<void> museumPreview(_RowData r)async{
    if(openingMuseum||openingActions||busy||pinning||!currentLibrary)return;
    openingMuseum=true;
    Future<_RowData>? pendingRecipe;
    Future<_RowData> prepared(){
      final request=pendingRecipe??=prepare(r);
      // Share a project recipe read between the proof and its options.
      // A failed read remains retryable rather than being cached forever.
      return request.catchError((Object error,StackTrace stack){
        if(identical(pendingRecipe,request))pendingRecipe=null;
        Error.throwWithStackTrace(error,stack);
      });
    }
    try{
      // Open on the already requested thumbnail, not on a blocking full
      // proof. The larger proof is requested only by this focused route.
      final thumbnail=r['kind']=='project'
        ?studio.projectPreviews.browse(r['row'],360,enabled:true)
        :StatefulBuilder(builder:(_,refresh)=>_SavedPhotoPreview(recoverySource:{'name':r['id'],'stars':r['kind']=='favorite'},
          thumbnail:photoThumbnail(r),decodeWidth:360,retryKey:const ValueKey('museum-artwork-thumbnail-retry'),
          retry:()=>refresh(()=>thumbnails.remove(thumbnailKey(r)))));
      final choice=await openPage<String>(context,_LibraryPreview.museum(r['name'],
        thumbnail:thumbnail,loadProof:()async=>bridge.invokeMethod<Uint8List>('libraryProof',await prepared()),
        options:(presenter)async{
          if(r['kind']=='project'&&r['edit']==null){
            try{await prepared();}catch(_){/* keep recovery actions available */}
          }
          if(!presenter.mounted||ModalRoute.isCurrentOf(presenter)!=true)return null;
          final chosen=await _chooseAction(presenter,[r],includePreview:false);
          await chosen.exit;
          return chosen.choice;
        },conserveMotion:studio.motionConserve),
        conserveMotion:studio.motionConserve,sideTransition:true,waitForExit:true);
      if(currentLibrary&&choice!=null)await _applyActionChoice(choice,[r]);
    }catch(e){if(currentLibrary)notice(context,e);}
    finally{openingMuseum=false;}
  }
  Future<void> profile(_RowData r)async{
    await prepare(r);
    final settings=await bridge.invokeMethod<Map>('settings');
    if(mounted&&r['edit']!=null&&await saveLook(context,jsonDecode(settings!['presets']),Map<String,num>.from(r['edit']),title:'Save as Profile')&&mounted)
      notice(context,tr('Profile saved'));
  }
  Future<bool?> _desktopRemovalConfirmation(String title,String body,String action,Key confirmKey,
      {bool permanent=false})=>_motionActionDialog<bool>(context,(ctx){
    final colors=Theme.of(ctx).colorScheme;
    return DesktopFormDialog(key:const ValueKey('windows-library-removal-dialog'),
      title:tr(title),width:420,content:Text(tr(body)),actions:[
        TextButton(key:const ValueKey('windows-library-removal-cancel'),
          autofocus:true,onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
        FilledButton(key:confirmKey,
          style:permanent?FilledButton.styleFrom(backgroundColor:colors.error,
            foregroundColor:colors.onError):null,
          onPressed:()=>Navigator.pop(ctx,true),child:Text(tr(action))),
      ]);
  },conserveMotion:studio.motionConserve);
  Future<bool> confirm(String title,String body,{required bool permanent})async{
    if(_desktop)return await _desktopRemovalConfirmation(title,body,'Delete',
      const ValueKey('windows-library-removal-confirm'),permanent:permanent)==true;
    return await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(tr(title)),content:Text(tr(body)),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Delete')))]))==true;
  }
  Future<void> remove(List<_RowData> list,{bool unpin=false})async{
    final permanent=tab==3;
    if(!permanent&&tab==1)unpin=true;
    final protected=list.any((r)=>r['star']==true&&r['kind']=='project');
    if(!unpin&&!await confirm(permanent?'Delete permanently?':'Move to Recently deleted?',
      permanent?'This cannot be undone.':protected?'This includes favourite projects. Saved images remain available.':
      'You can restore these items for seven days.',permanent:permanent))return;
    if(_desktop&&!currentLibrary)return;
    final tokens=<String>[];
    final targets=<String,_RowData>{};
    for(final r in list){
      if(permanent){await bridge.invokeMethod('libraryPurge',r['token']);continue;}
      if(unpin){
        if(r['kind']=='project'){
          for(final f in rows.where((f)=>f['kind']=='favorite'&&f['project']==r['id']))targets[_identity(f)]=f;
          if(r['pinned']!=true)await _saveProjectField(tags,r['id'],'star',null);
        }else if(r['pin']!=null){
          targets["favorite/${r['pin']}"]={'kind':'favorite','id':r['pin']};
        }else if(r['kind']=='favorite'){targets[_identity(r)]=r;}
      }else{targets[_identity(r)]=r;}
    }
    for(final r in targets.values){
      final token=await bridge.invokeMethod<String>('libraryTrash',{'kind':r['kind'],'id':r['id']});
      if(token!=null)tokens.add(token);
    }
    if(mounted&&tokens.isNotEmpty)ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
      SnackBar(content:Text(tr('Recently deleted')),action:SnackBarAction(label:tr('Undo'),
        onPressed:()=>run(()async{for(final token in tokens)await bridge.invokeMethod('libraryRestore',token); }))));
  }
  Future<void> perform(String action,List<_RowData> list,{Future<dynamic>? actionExit})async{
    final r=list.first;
    switch(action){
      case 'Rate frame result':
        await actionExit;
        if(!currentLibrary||!studio.foreground)return;
        final rating=await _chooseFrameRating(context,conserveMotion:studio.motionConserve);
        if(!mounted||rating==null)return;
        final saved=await bridge.invokeMethod<bool>('frameFeedback',{'name':r['id'],'frame':r['frame'],'rating':rating});
        if(currentLibrary&&studio.foreground)notice(context,tr(saved==true?'Saved':'Could not save preferences'));
        return;
      case 'Rename':await _editProjectMetadata(context,tags,r['project'],'name',
        conserveMotion:_desktop?studio.motionConserve:null);return;
      case 'Send':await send(r,actionExit:actionExit);return;
      case 'Preview':await preview(r,actionExit:actionExit);return;
      case 'Save as Profile':await profile(r);return;
      case 'Duplicate':
        await bridge.invokeMethod('copyProject',{'id':r['project'],'next':DateTime.now().microsecondsSinceEpoch.toString()});return;
      case 'Restore':
        for(final row in list)await bridge.invokeMethod('libraryRestore',row['token']);
        return;
      case 'Delete':await remove(list);return;
      case 'Unfavourite':await remove(list,unpin:true);return;
      case 'Set album':
        final name=await _nameDialog(context,tr('Album name · blank to remove'),initial:r['album']??'',
          desktopLabel:tr('Album'),conserveMotion:_desktop?studio.motionConserve:null);
        if(name==null||(_desktop&&!currentLibrary))return;
        await assignAlbum(list,name);
        return;
      case 'Export PNG':case 'Export ZIP':
        await exportLibraryRows([for(final row in list)await prepare(row)]);return;
      case 'Compare':
        final images=<Uint8List>[];
        for(final row in list){
          images.add((await bridge.invokeMethod<Uint8List>('libraryProof',await prepare(row)))!);
          if(!mounted)return;
        }
        await actionExit;
        if(!currentLibrary)return;
        final choice=await openPage<(int,String)>(context,_CompareSaved(images,list,labels,legacyEconomy:studio.motionConserve),
          conserveMotion:studio.motionConserve,sideTransition:true,waitForExit:true);
        if(choice!=null&&currentLibrary)await perform(choice.$2,[list[choice.$1]]);
        return;
    }
  }
  Future<void> actions(List<_RowData> list)async{
    if(!mounted||busy||pinning||openingActions||list.isEmpty||
        list.any((r)=>confirmedPins.contains(pinKey(r)))||ModalRoute.isCurrentOf(context)!=true)return;
    // A project recipe is loaded lazily. Reserve this action sheet before
    // awaiting native work so rapid taps cannot open two different edits.
    openingActions=true;
    try{
      final family=list.length==1?variations[keyOf(list.first)]:null;
      if(family==null){await _showActions(list);return;}
      final choice=await chooseVariation(family);
      if(choice!=null&&currentLibrary&&rows.contains(choice))await _showActions([choice]);
    }
    finally{openingActions=false;}
  }
  Future<void> _showActions(List<_RowData> list)async{
    final one=list.length==1,r=list.first;
    if(one&&tab!=3&&r['kind']=='project'&&r['edit']==null){
      setState(()=>busy=true);
      try{await prepare(r);}catch(_){/* keep recovery and removal available */}
      finally{if(mounted)setState(()=>busy=false);}
      if(!mounted||ModalRoute.isCurrentOf(context)!=true)return;
    }
    final selected=await _chooseAction(context,list);
    await _applyActionChoice(selected.choice,list,actionExit:selected.exit);
  }
  Future<({String? choice,Future<dynamic>? exit})> _chooseAction(BuildContext presenter,List<_RowData> list,
      {bool includePreview=true})async{
    final one=list.length==1,r=list.first;
    final edit=r['kind']=='project'||r['linked']==true;
    final choices=<String,IconData>{
      if(tab==3)'Restore':Icons.restore
      else ...{
        if(!one&&tab==0)'Prepare favourites':Icons.collections_outlined,
        if(one)'Send':Icons.send_outlined,
        if(one&&_desktop)'Image metadata':Icons.view_column_outlined,
        if(one&&studio.learnAuto&&tab==2&&const ['skipper','ringlet'].contains(r['frame']))
          'Rate frame result':Icons.rate_review_outlined,
        if(one&&edit)'Edit':Icons.edit_outlined,
        if(one&&includePreview)'Preview':Icons.fullscreen,
        if(one&&edit)'Rename':Icons.drive_file_rename_outline,
        if(list.length>=2&&list.length<=4)'Compare':Icons.compare_outlined,
        if(list.any((x)=>x['star']!=true))'Favourite':Icons.favorite_border,
        if(list.any((x)=>x['star']==true))'Unfavourite':Icons.heart_broken_outlined,
        if(one&&r['edit']!=null)'Save as Profile':Icons.bookmark_add_outlined,
        'Set album':Icons.folder_outlined,
        if(stackView&&!one)'Stack images':Icons.layers_outlined,
        if(stackView&&one&&stackFor.containsKey(variationCover[keyOf(r)]??keyOf(r)))...{
          'Remove from stack':Icons.remove_circle_outline,
          'Unstack':Icons.layers_clear_outlined,
        },
        if(desktopClassification&&list.every((row)=>DesktopLibraryClassification.validKey(_identity(row))))...{
          'Star rating':Icons.star_outline,
          'Colour label':Icons.label_outline,
        },
        if(one&&edit)'Duplicate':Icons.copy,
        if(one)'Export PNG':Icons.download_outlined else 'Export ZIP':Icons.archive_outlined,
      },
      if(tab!=1)'Delete':Icons.delete_outline
    };
    ModalRoute<dynamic>? actionRoute;
    final choice=await _adaptiveTool<String>(context:presenter,showDragHandle:true,isScrollControlled:true,
      sheetAnimationStyle:studio.motionConserve?AnimationStyle.noAnimation:_sheetMotion(presenter),
      builder:(ctx){
        actionRoute=ModalRoute.of(ctx);
        return SafeArea(child:ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.78),
        child:ListView(shrinkWrap:true,padding:const EdgeInsets.fromLTRB(14,0,14,12),children:[
          ListTile(title:Text(one?r['name']:trFormat('{count} selected',{'count':list.length})),
            leading:one&&tab!=3?SizedBox(width:48,height:56,child:r['kind']=='project'
              ?studio.projectPreviews.browse(r['row'],140,enabled:true)
              :StatefulBuilder(builder:(_,refresh){
                  final key=thumbnailKey(r);
                  return _SavedPhotoPreview(recoverySource:{'name':r['id'],'stars':r['kind']=='favorite'},thumbnail:photoThumbnail(r),
                    retry:()=>refresh((){thumbnails.remove(key);}),
                    decodeWidth:140,retryKey:const ValueKey('detail-thumb'));
                })):null,
            subtitle:one?Text([_dateLabel(r['date']),...labels(r).values,
              if(r['duration']!=null)'${(r['duration']/1000).toStringAsFixed(1)} s',
              _memoryLabel(r['size']),if(r['linked']==true)tr('Linked project')].join(' · ')):null),
          const Divider(),
          for(final e in choices.entries)rowTile(e.value,e.key,()=>Navigator.pop(ctx,e.key))
        ])));
      });
    return (choice:choice,exit:actionRoute?.completed);
  }
  Future<void> inspectMetadata(_RowData row)async{
    final fields=<String,String>{
      'Name':row['name'],
      'Collection':tr(desktopCollectionLabels[tab]),
      if(row['created'] is int)'Date created':_dateLabel(row['created']),
      if(row['date'] is int)'Date':_dateLabel(row['date']),
      if(row['sent'] is int)'Sent':_dateLabel(row['sent']),
      if(row['size'] is num&&row['size']>0)'Size':_memoryLabel(row['size']),
      ...labels(row),
      if(desktopClassification)...{
        'Star rating':tr(classification(row).ratingName),
        'Colour label':tr(classification(row).labelName),
      },
    };
    await showDialog<void>(context:context,builder:(ctx){
      final theme=Theme.of(ctx),media=MediaQuery.of(ctx);
      final wide=media.size.width>=720&&media.textScaler.scale(16)<=20.8;
      final labelStyle=theme.textTheme.labelMedium?.copyWith(
        color:highContrast?theme.colorScheme.onSurface:theme.colorScheme.onSurfaceVariant);
      Widget entry(MapEntry<String,String> field){
        final label=Text(tr(field.key),style:labelStyle);
        final value=SelectableText(field.value,style:theme.textTheme.bodyMedium);
        return Padding(key:ValueKey('windows-metadata-field-${field.key}'),
          padding:EdgeInsets.symmetric(vertical:wide?6:8),child:wide?
            Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              SizedBox(width:148,child:label),const SizedBox(width:12),Expanded(child:value),
            ]):Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              label,const SizedBox(height:4),value,
            ]));
      }
      return DesktopFormDialog(key:const ValueKey('windows-image-metadata'),
        title:tr('Image metadata'),width:wide?520:420,
        content:Align(alignment:AlignmentDirectional.centerStart,widthFactor:1,
          child:SizedBox(width:wide?520:420,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,
            mainAxisSize:MainAxisSize.min,children:[
              for(final field in fields.entries)entry(field),
            ]))),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close')))]);
    });
  }
  Future<void> _applyActionChoice(String? choice,List<_RowData> list,{Future<dynamic>? actionExit})async{
    final r=list.first;
    if(choice!=null&&mounted){
      if(choice=='Stack images'||choice=='Remove from stack'||choice=='Unstack'){
        await actionExit;
        await changeStack(list,split:choice=='Unstack',removeOne:choice=='Remove from stack');
        return;
      }
      if(choice=='Image metadata'){
        await actionExit;
        if(currentLibrary)await inspectMetadata(r);
        return;
      }
      if(choice=='Edit'){Navigator.pop(context,r['project']);return;}
      if(choice=='Prepare favourites'){await actionExit;if(mounted)await batchProfile(list);return;}
      if(choice=='Favourite'){queueFavorites(list);return;}
      if(choice=='Star rating'||choice=='Colour label'){
        await actionExit;
        if(currentLibrary)await editClassification(list,rating:choice=='Star rating');
        return;
      }
      if(_desktop&&(choice=='Rename'||choice=='Set album')){
        await actionExit;
        if(!currentLibrary||!studio.foreground)return;
      }
      await run(()=>perform(choice,list,actionExit:actionExit));
    }
  }
  Future<void> editClassification(List<_RowData> list,{required bool rating})async{
    if(!desktopClassification||busy||pinning||!currentLibrary)return;
    final ids=list.map(_identity).toSet();
    if(ids.isEmpty||!ids.every(DesktopLibraryClassification.validKey))return;
    final values=list.map(classification).toList();
    final current=rating?values.map((v)=>v.rating).toSet():values.map((v)=>v.label).toSet();
    final choice=await showDialog<Object>(context:context,builder:(ctx){
      final colors=Theme.of(ctx).colorScheme;
      final selectedValue=current.length==1?current.first:null;
      const rowPadding=EdgeInsetsDirectional.fromSTEB(_WinSpace.related,0,_WinSpace.related,0);
      return DesktopFormDialog(
        title:tr(rating?'Star rating':'Colour label'),width:360,
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          if(rating)for(int n=0;n<=5;n++)
            RadioListTile<int>(key:ValueKey('library-rating-$n'),value:n,
              groupValue:selectedValue as int?,selected:selectedValue==n,
              selectedTileColor:colors.secondaryContainer,activeColor:colors.onSecondaryContainer,
              contentPadding:rowPadding,
              title:Text(tr(DesktopLibraryClassification.ratingNames[n])),
              secondary:_StudioIcon(n==0?Icons.star_outline:Icons.star,color:n==0?null:Colors.amber),
              onChanged:(value)=>Navigator.pop(ctx,value))
          else for(final label in DesktopLibraryClassification.labelNames.entries)
            RadioListTile<String>(key:ValueKey('library-colour-${label.key}'),value:label.key,
              groupValue:selectedValue as String?,selected:selectedValue==label.key,
              selectedTileColor:colors.secondaryContainer,activeColor:colors.onSecondaryContainer,
              contentPadding:rowPadding,
              title:Text(tr(label.value)),
              secondary:label.key.isEmpty?const _StudioIcon(Icons.label_off_outlined):
                CircleAvatar(radius:10,backgroundColor:DesktopLibraryClassification.labelColors[label.key]),
              onChanged:(value)=>Navigator.pop(ctx,value)),
        ]),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))],
      );
    });
    if(choice==null||!mounted||!currentLibrary||busy||pinning)return;
    setState(()=>busy=true);
    try{
      final raw=await bridge.invokeMethod<String>('saveDesktopLibraryClassification',
        jsonEncode({'ids':ids.toList(),if(rating)'rating':choice else 'label':choice}));
      final next=DesktopLibraryClassification.decode(raw);
      if(next==null)throw StateError(tr('Could not save ratings or colour labels'));
      if(!mounted)return;
      setState((){
        classifications=next;
        final visibleKeys=visible().map(keyOf).toSet();
        selected.retainAll(visibleKeys);
        if(selected.isEmpty&&selectionMode)endSelection();
      });
    }catch(_){if(mounted)notice(context,tr('Could not save ratings or colour labels'));}
    finally{if(mounted)setState(()=>busy=false);}
  }

  String classificationDescription(_RowData r){
    final value=classification(r);
    return [if(value.rating>0)tr(value.ratingName),if(value.label.isNotEmpty)tr(value.labelName)].join(' · ');
  }
  Widget classificationBadge(_RowData r){
    final value=classification(r),description=classificationDescription(r);
    return Tooltip(message:description,child:Semantics(label:description,excludeSemantics:true,
      child:DecoratedBox(decoration:BoxDecoration(color:Colors.black87,borderRadius:BorderRadius.circular(4)),
        child:Padding(padding:const EdgeInsets.symmetric(horizontal:4,vertical:2),
          child:Row(mainAxisSize:MainAxisSize.min,children:[
            if(value.rating>0)...[
              const _StudioIcon(Icons.star,size:13,color:Colors.amber),
              Text('${value.rating}',style:const TextStyle(fontSize:12,color:Colors.white)),
            ],
            if(value.label.isNotEmpty)...[
              if(value.rating>0)const SizedBox(width:4),
              Container(width:10,height:10,decoration:BoxDecoration(shape:BoxShape.circle,
                color:DesktopLibraryClassification.labelColors[value.label],
                border:Border.all(color:Colors.white70))),
            ],
          ])))));
  }

  Widget galleryFavourite(_RowData r,{bool enabled=true}){
    final pending=pinQueue.containsKey(pinKey(r)),star=isPinned(r);
    return IconButton(
      tooltip:tr(pending?'Saving…':star?'Unfavourite':'Favourite'),
      icon:_LibraryFavouriteMark(pending:pending,starred:star,animate:!studio.motionConserve),
      onPressed:!enabled||pending||confirmedPins.contains(pinKey(r))||pinning&&star?null:
        star?()=>run(()=>perform('Unfavourite',[r])):()=>queueFavorites([r]));
  }
  /// The row body uses the same artwork, actions and record identity as the
  /// grid tile, without loading edits or rendering additional previews.
  Widget desktopRow(_RowData r,Widget artwork,DesktopLibraryView view,bool checked){
    final detailed=view==DesktopLibraryView.details;
    final fields=labels(r);
    final date=_dateLabel(r['date']);
    final size=r['size'];
    final metadata=[
      if(size is num&&size>0)'${tr('Size')}: ${_memoryLabel(size)}',
      for(final entry in fields.entries)'${tr(entry.key)}: ${entry.value}',
      if(r['linked']==true)tr('Linked project'),
    ].join(' · ');
    final theme=Theme.of(context);
    Widget line(String value,TextStyle? style)=>Tooltip(message:value,triggerMode:TooltipTriggerMode.manual,
      child:Text(value,style:style,maxLines:1,overflow:TextOverflow.ellipsis));
    return Semantics(selected:checked,child:ColoredBox(
      color:checked?_accentInk.withOpacity(.13):Colors.transparent,
      child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),
        child:Row(children:[
          SizedBox(width:48,height:64,child:ClipRRect(borderRadius:BorderRadius.circular(5),
            child:Stack(fit:StackFit.expand,children:[
              artwork,
              if(checked)ColoredBox(color:_accentInk.withOpacity(.4),
                child:const Center(child:_StudioIcon(Icons.check_circle,color:Colors.white))),
              if(!checked&&r['kind']=='project'&&(r['count']??0)>0)
                const Positioned(bottom:2,left:2,child:IgnorePointer(
                  child:_StudioIcon(Icons.check_circle,color:Colors.white,size:16))),
            ]))),
          const SizedBox(width:12),
          Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,
            crossAxisAlignment:CrossAxisAlignment.start,children:[
              line(variations.containsKey(keyOf(r))?
                "${variations[keyOf(r)]!.length} ${tr('Variations')} · ${r['name']}":r['name'],theme.textTheme.titleSmall),
              const SizedBox(height:2),
              line([detailed&&r['kind']=='project'?'${tr('Modified')}: $date':date,
                if(desktopClassification&&classification(r).assigned)classificationDescription(r)].join(' · '),theme.textTheme.bodySmall),
              if(detailed&&metadata.isNotEmpty)...[
                const SizedBox(height:2),
                line(metadata,theme.textTheme.bodySmall),
              ],
            ])),
          if(!selectionMode)...[
            const SizedBox(width:8),
            galleryFavourite(r),
            if(direct)IconButton(tooltip:tr('Project options'),icon:_projectActionIcon(Icons.more_horiz),
              onPressed:()=>actions([r])),
          ],
        ]))));
  }
  Widget libraryArtwork(_RowData r,int decodeWidth){
    final id=keyOf(r);
    Widget artwork;
    if(tab==3){
      artwork=_libraryDeletedLabel(r['kind'],r['name']);
    }else if(r['kind']=='project'){
      artwork=studio.projectPreviews.browse(r['row'],decodeWidth,enabled:true);
    }else{
      final hash=thumbnailKey(r);
      artwork=thumbnails.queue.tile(hash,cached:thumbnails.containsKey(hash),read:()=>photoThumbnail(r),
        paint:(request)=>_SavedPhotoPreview(recoverySource:{'name':r['id'],'stars':r['kind']=='favorite'},thumbnail:request,decodeWidth:decodeWidth,retryKey:ValueKey(id),
        initialBytes:thumbnails.readyBytes(hash),warmDecodeWidth:thumbnails.paintedWidth(hash),
        onDecoded:(bytes,width)=>thumbnails.recordPaint(hash,bytes,width),
        retry:()=>setState(()=>thumbnails.remove(hash))));
    }
    return artwork;
  }
  Widget tile(_RowData r,int decodeWidth,{DesktopLibraryView rowView=DesktopLibraryView.grid,
      VoidCallback? focusGallery,bool gallerySide=false,
      PageController? galleryMotion,int? galleryIndex,bool museumFrame=false}){
    final id=keyOf(r),checked=selected.contains(id);
    final artwork=variations.containsKey(id)&&r['kind']=='project'
      ?studio.projectPreviews.browse(r['row'],decodeWidth,original:true,enabled:true)
      :libraryArtwork(r,decodeWidth);
    double galleryDistance()=>galleryMotion!=null&&galleryIndex!=null&&
      galleryMotion.hasClients&&galleryMotion.position.hasContentDimensions?
      ((galleryMotion.page??galleryIndex.toDouble())-galleryIndex).abs():
      gallerySide?1:0;
    bool galleryCentred()=>galleryDistance()<.01&&
      (galleryMotion==null||!galleryMotion.hasClients||!galleryMotion.position.isScrollingNotifier.value);
    Listenable galleryChanges(PageController controller)=>Listenable.merge([
      controller,if(controller.hasClients)controller.position.isScrollingNotifier,
    ]);
    Widget galleryChrome(Widget button){
      if(galleryMotion==null||galleryIndex==null)return button;
      // Keep both action badges with the focused artwork, not the
      // page-change threshold. Neither can be tapped at the handoff.
      return AnimatedBuilder(animation:galleryChanges(galleryMotion),child:button,builder:(_,child){
        final page=galleryMotion.hasClients&&galleryMotion.position.hasContentDimensions?
          galleryMotion.page??galleryIndex.toDouble():galleryIndex.toDouble();
        final visibility=Curves.easeInOut.transform((1-2*(page-galleryIndex).abs()).clamp(0.0,1.0));
        final active=galleryCentred();
        return ExcludeSemantics(excluding:!active,child:IgnorePointer(
          ignoring:!active,child:Opacity(opacity:visibility,child:child)));
      });
    }
    Widget favouriteButton()=>galleryChrome(galleryFavourite(r));
    return _desktopActions(Material(key:ValueKey('record-$id'),color:museumFrame&&!highContrast?const Color(0xfff2ebdd):surface,
      borderRadius:museumFrame?BorderRadius.circular(2):_artworkRadius,
      clipBehavior:Clip.antiAlias,child:InkWell(onLongPress:pinning||(gallerySide&&galleryMotion==null)?null:(){
          if(galleryMotion!=null&&!galleryCentred())return;
          final wasGallery=showingGallery;
          toggle(r);
          if(wasGallery)restoreGalleryGrid();
        },
        onTap:pinning?null:(){
          if(desktopModifierSelection(r))return;
          if(museumFrame){focusGallery?.call();museumPreview(r);return;}
          if(focusGallery!=null&&(galleryMotion==null||!galleryCentred())){
            focusGallery();return;
          }
          if(selectionMode){toggle(r);return;}
          final group=stackFor[id];
          if(stackView&&group!=null&&!expandedStacks.contains(group.first)){
            if(!_desktop){openMobileStack(group);return;}
            setState(()=>expandedStacks.add(group.first));return;
          }
          openArtwork(r);
        },
        child:rowView!=DesktopLibraryView.grid?desktopRow(r,artwork,rowView,checked):Stack(fit:StackFit.expand,children:[
          if(galleryMotion!=null)AnimatedBuilder(animation:galleryChanges(galleryMotion),child:artwork,builder:(_,child)=>
            Semantics(label:r['name'],selected:galleryCentred(),child:child))
          else Semantics(label:r['name'],selected:checked||showingGallery&&!gallerySide,child:artwork),
          if(variations.containsKey(id)&&!checked)
            Align(alignment:Alignment.centerLeft,child:IgnorePointer(child:Tooltip(
              message:tr('Variations'),child:Material(color:Theme.of(context).colorScheme.inverseSurface,
                borderRadius:BorderRadius.circular(8),child:Padding(padding:const EdgeInsets.all(4),
                  child:Row(mainAxisSize:MainAxisSize.min,children:[
                    Icon(Icons.photo_library_outlined,size:18,color:Theme.of(context).colorScheme.onInverseSurface),
                    const SizedBox(width:4),
                    Flexible(child:Text('${variations[id]!.length}',maxLines:1,overflow:TextOverflow.ellipsis,
                      style:TextStyle(color:Theme.of(context).colorScheme.onInverseSurface))),
                  ])))))),
          if(checked)ColoredBox(color:_accentInk.withOpacity(.4),child:const Center(child:_StudioIcon(Icons.check_circle,color:Colors.white))),
          if(desktopClassification&&!museumFrame&&!showingGallery&&classification(r).assigned)
            Positioned(left:4,top:4,child:classificationBadge(r)),
          if(tab!=3&&r['kind']=='project'&&(r['count']??0)>0)
            const Positioned(bottom:5,left:5,child:IgnorePointer(child:_StudioIcon(Icons.check_circle,color:Colors.white,size:18))),
          if(!museumFrame&&tab!=3&&!selectionMode&&(!gallerySide||galleryMotion!=null)&&(direct||full))
            Positioned(right:0,bottom:0,child:galleryChrome(IconButton(tooltip:tr('Project options'),
              icon:_projectActionIcon(Icons.more_horiz),onPressed:()=>actions([r])))),
          if(!museumFrame&&tab!=3&&!selectionMode&&(!gallerySide||galleryMotion!=null))Positioned(right:0,top:0,child:favouriteButton())
        ]))),{
          if(!pinning&&!busy&&!museumFrame)'Project options':()=>actions(desktopTargets(r)),
          if(!pinning&&!busy&&!museumFrame)(checked?'Deselect':'Select'):()=>toggle(r),
        },secondary:()=>actions(desktopTargets(r)));
  }
  @override Widget build(BuildContext context){
    final list=visible(),picks=list.where((r)=>selected.contains(keyOf(r))).toList();
    final picking=selectionMode||picks.isNotEmpty;
    final ids=list.map(keyOf).toList();
    if(visibleIds[tab]!=null)anchors[tab].remap(scrolls[tab],visibleIds[tab]!,ids);
    visibleIds[tab]=ids;
    final page=PopScope(canPop:!full&&!busy&&!pinning&&!picking,onPopInvokedWithResult:(popped,_){
      if(!popped&&!busy&&!pinning){if(full){setState(()=>immersive=false);}else{setState(endSelection);}}
    },child:Scaffold(appBar:full?null:AppBar(
      leading:picking?IconButton(icon:const _StudioIcon(Icons.close),tooltip:tr('Clear selection'),onPressed:()=>setState(endSelection)):null,
      title:Text(picking?trFormat('{count} selected',{'count':picks.length}):
        pinning?'${tr("Library")} · ${tr("Saving…")}':tr(tab==3?'Recently deleted':'Library'),maxLines:1,overflow:TextOverflow.ellipsis),
      actions:[
        if(_desktop&&!picking&&!busy&&!pinning&&MediaQuery.sizeOf(context).width>=800)
          studio.desktopDestinations(false,const [],page:'Library',leave:(id){
            if(!mounted||busy||pinning)return;
            widget.onNavigate(id);
            Navigator.pop(context);
          }),
        if(pinning&&pinQueue.length>1)TextButton(onPressed:()=>setState((){
          final active=pinQueue.keys.first;pinQueue.removeWhere((k,_)=>k!=active);
        }),child:Text('${tr("Cancel")} (${pinQueue.length-1})')),
        if(picking)IconButton(tooltip:tr('Select all'),icon:const _StudioIcon(Icons.select_all),
          onPressed:()=>setState(()=>selected.addAll(list.map(keyOf))))
        else if(tab!=3)...[
          if(_desktop&&MediaQuery.sizeOf(context).width>=720)
            IconButton(key:const ValueKey('windows-library-slideshow'),tooltip:tr('Slideshow'),
              icon:const _StudioIcon(Icons.slideshow_outlined),
              onPressed:busy||pinning||openingSlideshow||list.isEmpty?null:()=>desktopSlideshow(list)),
          if(showingGallery)IconButton(tooltip:tr('Full screen'),icon:const _StudioIcon(Icons.fullscreen),onPressed:list.isEmpty?null:(){FocusManager.instance.primaryFocus?.unfocus();setState(()=>immersive=true);}),
          if(!showingGallery)_LibraryBackToTop(scroll:scrolls[tab],enabled:!busy&&!pinning),
          IconButton(tooltip:tr('Select projects'),icon:const _StudioIcon(Icons.checklist),
            onPressed:busy||pinning||list.isEmpty?null:(){
              final wasGallery=showingGallery;
              setState((){FocusManager.instance.primaryFocus?.unfocus();selectionMode=true;});
              if(wasGallery)restoreGalleryGrid();
            }),
          _PhotoActionMenu(tooltip:tr('Project options'),enabled:!busy&&!pinning,
            conserveMotion:studio.motionConserve,checked:{'direct':direct},
            onSelected:(value,exit)async{
              if(value=='collages'){
                await exit;
                if(!currentLibrary)return;
                final key=await showSavedCollages(context,conserveMotion:studio.motionConserve);
                if(key!=null&&currentLibrary)Navigator.pop(context,'collage:$key');
                return;
              }
              if(value=='direct'){setState(()=>direct=!direct);rememberBrowse(persist:true);return;}
              if(value=='trash'){switchTab(3);return;}
              if(value=='sync'){
                await exit;
                if(!currentLibrary||!studio.foreground)return;
                final target=await showLibrarySync(context,conserveMotion:studio.motionConserve);
                if(!mounted||!currentLibrary)return;
                await reload();
                if(target!=null&&mounted){
                  final matches=rows.where((row)=>_identity(row)==target);
                  if(matches.isNotEmpty){
                    final row=matches.first;
                    switchTab(row['kind']=='project'?0:row['kind']=='favorite'?1:2);
                    setState((){selected.add(target);selectionMode=true;temporarySelectionScope=true;});
                  }
                }
                return;
              }
              await run(()async{
                // Read storage while the menu leaves, but show only after
                // the actual route is gone and the Library is still active.
                final sizes=await bridge.invokeMethod<Map>('libraryStorage');
                await exit;
                if(!currentLibrary||!studio.foreground)return;
                final settings=await _showLibraryStorage(context,sizes??{},showSettings:true,
                  conserveMotion:studio.motionConserve);
                if(settings==true&&currentLibrary&&studio.foreground)await openPage(context,Workspace(null,null,
                  catalog:studio.catalog,initialCategory:'library',storageOnly:true),
                  conserveMotion:studio.motionConserve,sideTransition:true,waitForExit:true);
              });
            },
            items:[
              ('direct','Open on tap'),
              ('collages','Saved collages'),
              ('sync','Library sync'),
              ('storage','Storage'),
              ('trash','Recently deleted'),
            ]),
        ]
        else if(list.isNotEmpty)TextButton(onPressed:busy?null:()=>run(()=>remove(list)),child:Text(tr('Empty trash')))
      ]),
      bottomNavigationBar:picking?_librarySelectionDock(
        duration:studio.motionConserve?Duration.zero:_motion(context,_Motion.fast),
        showFavourite:tab!=3,showDelete:tab!=1,trash:tab==3,
        favourite:busy||picks.isEmpty||picks.every(isPinned)?null:()=>queueFavorites(picks),
        delete:busy||picks.isEmpty?null:()=>run(()=>perform(tab==3?'Restore':'Delete',picks)),
        actions:busy||picks.isEmpty?null:()=>actions(picks)):null,
      body:SafeArea(child:AbsorbPointer(absorbing:busy,child:LayoutBuilder(builder:(ctx,box){
        // Let the artwork occupy the full height on short wide displays.
        // Keep the same Gallery element and controller while the browse
        // controls move, so the focused photo remains in place.
        // Explorer navigation is a desktop-wide presentation only. The
        // gallery and mobile retain their existing narrow/short layouts.
        final desktopGridSized=_desktop&&box.maxWidth>=720;
        final desktopRail=desktopGridSized&&!full;
        final wide=showingGallery&&!desktopRail&&box.maxWidth>=560&&box.maxWidth>box.maxHeight*1.4;
        final view=desktopGridSized&&tab!=3?desktopView:DesktopLibraryView.grid;
        final searchField=TextField(controller:search,focusNode:_desktop?librarySearch:null,enabled:!picking,
              decoration:InputDecoration(prefixIcon:const _StudioIcon(Icons.search),hintText:tr('Search photos and albums'),
                suffixIcon:(activeSmartId!=null||temporarySelectionScope||filters.isEmpty)&&search.text.isEmpty?null:IconButton(tooltip:tr(activeSmartId!=null?'Clear search':'Clear filters'),icon:const _StudioIcon(Icons.clear),onPressed:picking?null:()=>setState(clear))),
              onChanged:(_)=>setState(resetGrid));
        final searchActions=<Widget>[
            if(!_desktop)SizedBox(width:48,child:showingGallery||tab==3?null:desktopThumbnailSizeMenu()),
            if(desktopGridSized&&!showingGallery)...[
              if(!picking&&box.maxWidth>=1050)IconButton(
                tooltip:'${tr("Select all")} (Ctrl+A)',icon:const _StudioIcon(Icons.select_all),
                onPressed:busy||pinning||ids.isEmpty?null:()=>selectVisible(ids)),
              desktopViewMenu(),
              if(view==DesktopLibraryView.grid)desktopThumbnailSizeMenu(),
            ],
            if(_desktop&&desktopRail&&smartCollectionsAvailable)smartCollectionMenu(),
            IconButton(icon:const _StudioIcon(Icons.tune),tooltip:tr('Sort and filter'),onPressed:picking||pinning?null:filter),
            if(tab==1&&!picking&&activeSmartId==null)IconButton(
              key:const ValueKey('library-favourites-gallery-toggle'),
              tooltip:tr(favouriteGallery?'Grid view':'Gallery view'),
              icon:_StudioIcon(favouriteGallery?Icons.grid_view_outlined:Icons.view_carousel_outlined),
              onPressed:pinning?null:toggleGallery)
        ];
        final combinedHeader=desktopRail&&box.maxWidth>=1050&&!showingGallery;
        final summary=Padding(padding:const EdgeInsets.symmetric(horizontal:16),
            child:SizedBox(width:double.infinity,child:_libraryBrowseSummary(context,
              tab==0?_projectCount(list.length):'${list.length} ${tr(list.length==1?'photo':'photos')}',
              browseOrder,showSort:tab!=3)));
        final header=Column(mainAxisSize:MainAxisSize.min,children:[
          // A permanent progress gutter cannot shift the first row of
          // artwork when metadata or a native action is requested.
          SizedBox(height:4,child:busy&&(ModalRoute.isCurrentOf(context)??true)?
            LinearProgressIndicator(value:exportCount!=null&&exportCount!>=0&&exportTotal>0?
                (exportCount!/exportTotal).clamp(0.0,1.0):null):null),
          if(exportCount!=null&&exportCount!>=0)Wrap(crossAxisAlignment:WrapCrossAlignment.center,children:[
            Semantics(liveRegion:true,child:Text('${exportCount!} / $exportTotal')),
            TextButton(onPressed:()async{
              try{await _libraryController.cancelExport();}
              catch(e){if(mounted)notice(context,e);}
            },child:Text(tr('Cancel'))),
          ]),
          if(combinedHeader)Row(children:[
            Expanded(child:desktopBreadcrumb()),
            if(loaded||!busy)Expanded(child:summary),
          ])else if(desktopRail)desktopBreadcrumb(),
          if(_desktop&&!desktopRail&&smartCollectionsAvailable)Align(alignment:AlignmentDirectional.centerEnd,child:smartCollectionMenu()),
          if(activeSmart!=null)smartCollectionBar(activeSmart!),
          if(tab!=3)...[
            if(!desktopRail)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:_HomeLibraryTabs(
              selected:tab,enabled:!picking,animate:!studio.motionConserve,onSelected:switchTab,allProjects:true)),
            Padding(padding:EdgeInsets.symmetric(horizontal:12,vertical:combinedHeader?6:desktopRail?8:12),child:wide?
              Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                searchField,Row(mainAxisAlignment:MainAxisAlignment.end,children:searchActions),
              ]):Row(children:[Expanded(child:combinedHeader?IndexedStack(
                index:picking?1:0,alignment:AlignmentDirectional.centerStart,children:[
                  // Reserve the larger of the two header controls so selecting
                  // a photo never moves the artwork beneath the pointer.
                  ExcludeFocus(excluding:picking,child:searchField),
                  ExcludeFocus(excluding:!picking||!currentLibrary,child:SizedBox(height:56,
                    child:Offstage(offstage:!currentLibrary,child:bulkTools(picks,ids)))),
                ]):searchField),...searchActions]))
          ]else ListTile(title:Text(tr('You can restore these items for seven days.')),
            leading:desktopRail?null:IconButton(icon:const _StudioIcon(Icons.photo_library_outlined),onPressed:()=>switchTab(previousTab))),
          if(tab==2&&studio.hardware=='other'&&!_desktop)Text(tr(_otherSentOnly),key:const ValueKey('library-direct-sent-only')),
          // The collection count and sort remain useful context while
          // the app bar identifies the selection. Retain their footprint
          // through any refresh of an already loaded collection.
          if(!combinedHeader&&(loaded||!busy))summary,
          if(_desktop&&tab!=3&&classificationFailed)
            TextButton(onPressed:busy?null:()=>run(()async{}),child:Text(tr('Ratings and colour labels unavailable')+' · '+tr('Retry'))),
          if(_desktop&&smartCollectionsFailed)TextButton(onPressed:busy?null:()=>run(()async{}),child:Text(tr('Smart collections unavailable')+' · '+tr('Retry'))),
          if(failure!=null)Semantics(liveRegion:!_desktop,child:TextButton(
            onPressed:busy?null:()=>run(()async{}),child:Text(tr('Could not load photos')+' · '+tr('Retry')))),
        ]);
        // Keep the filter and collection controls reachable in short
        // windows without letting the header consume the entire photo grid.
        // Normal-height headers retain their natural height and do not scroll.
        final scaledExtra=math.max(0.0,MediaQuery.textScalerOf(ctx).scale(24)-24);
        final compactHeader=!wide&&box.maxHeight<(_desktop?420+scaledExtra*3:360+scaledExtra*5);
        final boundedHeader=compactHeader?ConstrainedBox(
          constraints:BoxConstraints(maxHeight:box.maxHeight*.65),
          child:SingleChildScrollView(primary:false,child:header)):header;
        final filtered=search.text.isNotEmpty||filters.isNotEmpty;
        final emptyLabel=tr(filtered?'No matching projects':
          tab==0?'No recent projects':tab==1?'No favourites yet':tab==2?'No sent photos yet':'Recently deleted');
        final content=list.isEmpty?(_desktop&&!busy&&!full?desktopEmptyCollection(emptyLabel,filtered):
          _desktop?Center(child:Text(busy?'':emptyLabel)):
          failure!=null&&!busy?const SizedBox.shrink():
          AndroidLibraryStatus(busy:busy,label:emptyLabel,clear:!filtered||tab==3?null:()=>setState((){
            search.clear();endSelection();filters.clear();rememberBrowse(persist:true);resetGrid();
          }))):
          showingGallery?(galleryRoom?_MuseumGallery(
            ids:ids,focusedId:galleryFocusedId,animate:_animationPolicy.mode!=null||!studio.economy,
            onFocus:(id)=>galleryFocusedId=id,onCoverFlow:()=>switchGalleryRoom(false),
            actions:(i,enabled)=>[
              galleryFavourite(list[i],enabled:enabled),
              if(direct||full)IconButton(tooltip:tr('Project options'),icon:const _StudioIcon(Icons.more_horiz),
                onPressed:enabled?()=>actions([list[i]]):null),
            ],
            artwork:(i,decodeWidth,active,focus)=>tile(list[i],decodeWidth,
              gallerySide:!active,focusGallery:focus,museumFrame:true)):
          _FavouriteGallery(
            // Sliding between photos is navigation, not a decorative
            // effect. Adaptive/Minimal retain it; older bridges still
            // honour their historical Power saving behaviour.
            ids:ids,focusedId:galleryFocusedId,animate:_animationPolicy.mode!=null||!studio.economy,
            onFocus:(id)=>galleryFocusedId=id,onRoom:()=>switchGalleryRoom(true),
            artwork:(i,decodeWidth,active,focus,motion)=>tile(list[i],decodeWidth,
              gallerySide:!active,focusGallery:active&&motion==null?null:focus,galleryMotion:motion,galleryIndex:i))):
          LayoutBuilder(builder:(ctx,box){
            const gap=gridGap;
            final width=math.max(1.0,box.maxWidth-gridPadding*2);
            final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
            final rowsView=view!=DesktopLibraryView.grid;
            final columns=rowsView?1:!_desktop&&tab!=3?androidLibraryColumns(width,scale,gap,desktopThumbnailSize):desktopGridSized&&tab!=3?desktopThumbnailSize.columns(width,scale,gap:gap):
               math.max(1,math.min(4,((width+gap)/(math.max(64.0,64*scale)+gap)).floor()));
            final tileWidth=(width-gap*(columns-1))/columns;
            final decodeWidth=((rowsView?48.0:tileWidth)*MediaQuery.devicePixelRatioOf(ctx)).ceil().clamp(1,360).toInt();
            final height=rowsView?view.rowHeight(scale):math.max(100.0,tileWidth*4/3);
            gridColumns=columns;gridStride=height+gap;
            anchors[tab].layout(scrolls[tab],columns,height+gap);
            Widget grid(Widget Function(int,Widget) wrap,bool moving){
              final body=GridView.builder(key:ValueKey(tab),controller:scrolls[tab],
                physics:_desktop?const _ArtworkGridPhysics():null,padding:const EdgeInsets.all(gridPadding),
                gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:columns,
                  crossAxisSpacing:gap,mainAxisSpacing:gap,mainAxisExtent:height),
                itemCount:list.length,itemBuilder:(_,i){
                  final child=tile(list[i],decodeWidth,rowView:view);
                  // Keep card elements mounted through reflow and selection changes.
                  final card=_desktop?DecoratedBox(position:DecorationPosition.foreground,
                    decoration:BoxDecoration(borderRadius:_desktop?_desktopPanelRadius:BorderRadius.circular(12),
                      border:cursor==ids[i]&&libraryKeys.hasPrimaryFocus?Border.all(color:_accentInk,width:2):null),
                    child:child):child;
                  if(tab==3)return wrap(i,card);
                  final draggable=albumDrag(list[i],stackTarget(list[i],card),(stackView||desktopRail)&&!moving&&!busy&&!pinning&&
                    (desktopCanNavigate||selected.contains(ids[i])));
                  return wrap(i,draggable);
                });
              if(!_desktop)return Scrollbar(controller:scrolls[tab],child:body);
              return _DesktopLibraryMarquee(key:ValueKey('marquee-$tab'),child:body,ids:ids,scroll:scrolls[tab],
                viewport:Size(box.maxWidth,box.maxHeight),padding:gridPadding,gap:gap,columns:columns,
                tileWidth:tileWidth,tileHeight:height,rtl:Directionality.of(ctx)==TextDirection.rtl,
                enabled:!moving&&desktopGridSized&&!busy&&!pinning&&!openingActions&&!openingMuseum&&!openingSlideshow&&studio.foreground&&currentLibrary,
                onSelection:desktopMarqueeSelection);
            }
            if(!_desktop)return grid((_,child)=>child,false);
            return _DesktopLibraryThumbnailReflow(key:desktopThumbnailReflowKey,revision:desktopThumbnailRevision,
              viewport:Size(box.maxWidth,box.maxHeight),columns:columns,ids:ids,padding:gridPadding,gap:gap,
              tileWidth:tileWidth,tileHeight:height,rtl:Directionality.of(ctx)==TextDirection.rtl,scroll:scrolls[tab],
              allowMotion:desktopGridSized&&!rowsView&&tab!=3&&!studio.motionConserve&&!busy&&!pinning&&studio.foreground,builder:grid);
          });
        final presentation=_LibraryCollectionEntrance(
          key:_desktop?desktopPresentationKey:null,revision:collectionRevision,direction:collectionDirection,
          legacyEconomy:studio.economy,child:content);
        if(full){
          return Column(children:[
            Row(children:[
              IconButton(tooltip:tr('Close'),icon:const _StudioIcon(Icons.fullscreen_exit),onPressed:()=>setState(()=>immersive=false)),
              const Spacer(),
              TextButton.icon(icon:const _StudioIcon(Icons.send_outlined),label:Text(tr('Send')),
                onPressed:list.isEmpty||pinning?null:(){
                  final target=ids.indexOf(galleryFocusedId??'');
                  if(target>=0)run(()=>send(list[target]));
                }),
            ]),
            Expanded(child:presentation),
          ]);
        }
        if(desktopRail)return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          SizedBox(width:math.min(216.0,box.maxWidth*.29),child:desktopNavigation()),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            boundedHeader,Expanded(child:presentation),
          ])),
        ]);
        return Flex(direction:wide?Axis.horizontal:Axis.vertical,
          crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          if(wide)SizedBox(width:math.min(260.0,box.maxWidth*.4),
            child:DecoratedBox(decoration:BoxDecoration(
              border:BorderDirectional(end:BorderSide(color:_hairline))),
              child:SingleChildScrollView(child:header)))
          else boundedHeader,
          Expanded(child:presentation),
        ]);
      })))));
    if(!_desktop)return page;
    return Focus(focusNode:libraryKeys,autofocus:true,skipTraversal:true,
      onKeyEvent:(_,event)=>libraryKey(event,list,ids),child:page);
  }
}

/// A single visible proof at a time, independent of the Library browsing
/// widgets and the global decoded-image cache. The native worker is serial:
/// during fast navigation skip intermediate requests and paint only the
/// latest requested record; start a dwell interval after its full decode.
class _DesktopLibrarySlideshow extends StatefulWidget{
  final List<String> names;
  final int start;
  final bool conserveMotion;
  final ValueChanged<int> onIndex;
  final Future<Uint8List?> Function(int) loadProof;
  const _DesktopLibrarySlideshow({required this.names,required this.start,
    required this.conserveMotion,required this.onIndex,required this.loadProof});
  @override State<_DesktopLibrarySlideshow> createState()=>_DesktopLibrarySlideshowState();
}
class _DesktopLibrarySlideshowState extends State<_DesktopLibrarySlideshow> with WidgetsBindingObserver{
  late int index=widget.start;
  int revision=0,seconds=5;
  bool loading=true,failed=false,playing=false,draining=false,closing=false,foreground=true;
  bool? conserve;
  Timer? advanceTimer;
  ui.Image? image;
  bool get many=>widget.names.length>1;
  @override void initState(){
    super.initState();WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&!closing)unawaited(drain());});
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    final reduced=MediaQuery.disableAnimationsOf(context)||MediaQuery.accessibleNavigationOf(context)||
      _visualMotionConserve(context,widget.conserveMotion);
    if(conserve==null)playing=many&&!reduced;
    else if(reduced&&conserve!=true){playing=false;advanceTimer?.cancel();}
    conserve=reduced;
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    foreground=state==AppLifecycleState.resumed;
    if(foreground)schedule();else advanceTimer?.cancel();
  }
  void schedule(){
    advanceTimer?.cancel();
    if(!mounted||closing||!playing||!many||loading||failed||image==null||!foreground||
        ModalRoute.isCurrentOf(context)!=true)return;
    advanceTimer=Timer(Duration(seconds:seconds),()=>go((index+1)%widget.names.length));
  }
  void releaseImage(){
    final old=image;image=null;
    // Let the previous RawImage leave the render tree before disposing it.
    if(old!=null)WidgetsBinding.instance.addPostFrameCallback((_)=>old.dispose());
  }
  void request(){
    advanceTimer?.cancel();
    setState((){revision++;loading=true;failed=false;releaseImage();});
    unawaited(drain());
  }
  void go(int target){
    if(closing||target==index||target<0||target>=widget.names.length)return;
    index=target;widget.onIndex(index);request();
  }
  void step(int delta)=>go((index+delta+widget.names.length)%widget.names.length);
  void togglePlaying(){
    if(!many||failed||closing)return;
    setState(()=>playing=!playing);schedule();
  }
  Future<void> drain()async{
    if(draining||closing)return;
    draining=true;
    try{
      while(mounted&&!closing){
        final ticket=revision,target=index;
        ui.Image? decoded;
        try{
          final bytes=await widget.loadProof(target);
          if(!mounted||closing)return;
          if(ticket!=revision)continue;
          if(bytes==null||bytes.isEmpty)throw StateError('Empty proof');
          final codec=await ui.instantiateImageCodec(bytes);
          try{
            if(!mounted||closing)return;
            if(ticket!=revision)continue;
            final frame=await codec.getNextFrame();decoded=frame.image;
          }finally{codec.dispose();}
          if(!mounted||closing||ticket!=revision){decoded?.dispose();if(!mounted||closing)return;continue;}
          setState((){image=decoded;loading=false;failed=false;});
          schedule();return;
        }catch(_){
          decoded?.dispose();
          if(!mounted||closing)return;
          if(ticket!=revision)continue;
          setState((){loading=false;failed=true;playing=false;});
          advanceTimer?.cancel();return;
        }
      }
    }finally{draining=false;}
  }
  void close(){
    if(closing||!mounted)return;
    closing=true;advanceTimer?.cancel();Navigator.pop(context);
  }
  KeyEventResult keyEvent(FocusNode node,KeyEvent event){
    if(event is! KeyDownEvent&&event is! KeyRepeatEvent)return KeyEventResult.ignored;
    final key=event.logicalKey;
    if(key==LogicalKeyboardKey.escape){
      if(event is KeyDownEvent)close();return KeyEventResult.handled;
    }
    if(key==LogicalKeyboardKey.space){
      if(event is KeyDownEvent)togglePlaying();return KeyEventResult.handled;
    }
    final rtl=Directionality.of(context)==TextDirection.rtl;
    if(key==LogicalKeyboardKey.arrowLeft||key==LogicalKeyboardKey.arrowRight){
      step((key==LogicalKeyboardKey.arrowRight)!=rtl?1:-1);return KeyEventResult.handled;
    }
    if(key==LogicalKeyboardKey.home){go(0);return KeyEventResult.handled;}
    if(key==LogicalKeyboardKey.end){go(widget.names.length-1);return KeyEventResult.handled;}
    return KeyEventResult.ignored;
  }
  @override void dispose(){
    closing=true;revision++;advanceTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);image?.dispose();super.dispose();
  }
  @override Widget build(BuildContext context){
    const white=Colors.white,muted=Colors.white70;
    final name=widget.names[index];
    Widget button(String label,IconData icon,VoidCallback? action,{Key? key})=>IconButton(
      key:key,tooltip:tr(label),color:white,disabledColor:Colors.white38,
      onPressed:action,icon:_StudioIcon(icon));
    final artwork=image==null
      ?Center(child:failed?Column(mainAxisSize:MainAxisSize.min,children:[
        Text(tr('Preview unavailable'),style:const TextStyle(color:white)),
        TextButton.icon(key:const ValueKey('windows-slideshow-retry'),onPressed:request,
          style:TextButton.styleFrom(foregroundColor:white),
          icon:const _StudioIcon(Icons.refresh),label:Text(tr('Retry preview'))),
      ]):Semantics(label:tr('Preparing…'),
        child:const CircularProgressIndicator(color:muted)))
      :Semantics(image:true,label:name,child:SizedBox.expand(child:RawImage(
        key:const ValueKey('windows-slideshow-image'),image:image,
        fit:BoxFit.contain,filterQuality:FilterQuality.medium)));
    return Scaffold(key:const ValueKey('windows-slideshow'),backgroundColor:Colors.black,
      body:SafeArea(child:Focus(autofocus:true,onKeyEvent:keyEvent,child:Column(children:[
        Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Row(children:[
          Expanded(child:Text(name,key:const ValueKey('windows-slideshow-title'),
            maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:white))),
          button('Close',Icons.fullscreen_exit,close,key:const ValueKey('windows-slideshow-close')),
        ])),
        Expanded(child:artwork),
        Padding(padding:const EdgeInsets.all(8),child:Wrap(
          alignment:WrapAlignment.center,crossAxisAlignment:WrapCrossAlignment.center,children:[
            button('Previous photo',Icons.chevron_left,many?()=>step(-1):null,
              key:const ValueKey('windows-slideshow-previous')),
            button(playing?'Pause slideshow':'Play slideshow',
              playing?Icons.pause:Icons.play_arrow,many&&!failed?togglePlaying:null,
              key:const ValueKey('windows-slideshow-play')),
            button('Next photo',Icons.chevron_right,many?()=>step(1):null,
              key:const ValueKey('windows-slideshow-next')),
            Semantics(liveRegion:true,child:Text(trFormat('{current} of {total}',
              {'current':index+1,'total':widget.names.length}),
              key:const ValueKey('windows-slideshow-position'),style:const TextStyle(color:white))),
            PopupMenuButton<int>(key:const ValueKey('windows-slideshow-duration'),
              tooltip:tr('Slide duration'),enabled:many,initialValue:seconds,
              onOpened:()=>advanceTimer?.cancel(),onCanceled:schedule,
              onSelected:(value){setState(()=>seconds=value);schedule();},
              itemBuilder:(_)=>[for(final value in [3,5,10])
                CheckedPopupMenuItem<int>(value:value,checked:seconds==value,child:Text('$value s'))],
              child:Padding(padding:const EdgeInsets.all(12),child:Text('$seconds s',style:const TextStyle(color:white)))),
          ])),
      ]))));
  }
}

// Move just the newly selected collection or explicit gallery presentation,
// never a duplicate of the old grid or room. Keep the persistent header,
// scroll position, focused identity and image cache. Selection, filters,
// refresh, fullscreen and navigation within a gallery never replay this.
class _LibraryCollectionEntrance extends StatefulWidget{
  final int revision,direction;
  final bool legacyEconomy;
  final Widget child;
  const _LibraryCollectionEntrance({super.key,required this.revision,required this.direction,
    required this.legacyEconomy,required this.child});
  @override State<_LibraryCollectionEntrance> createState()=>_LibraryCollectionEntranceState();
}
class _LibraryCollectionEntranceState extends State<_LibraryCollectionEntrance> with SingleTickerProviderStateMixin{
  late final AnimationController movement=AnimationController(vsync:this,
    duration:const Duration(milliseconds:_Motion.normal),value:1);
  bool get animate=>_motionEnabled(context)&&(_animationPolicy.mode!=null||!widget.legacyEconomy);
  void finish(){if(movement.value!=1){movement.stop();movement.value=1;}}
  @override void didChangeDependencies(){super.didChangeDependencies();if(!animate)finish();}
  @override void didUpdateWidget(covariant _LibraryCollectionEntrance old){
    super.didUpdateWidget(old);
    if(!animate){finish();return;}
    if(old.revision!=widget.revision){
      if(widget.direction==0)finish();else movement.forward(from:0);
    }
  }
  @override void dispose(){movement.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final rtl=Directionality.of(context)==TextDirection.rtl;
    final sign=widget.direction*(rtl?-1:1);
    return ClipRect(child:Listener(
      // A touch or scroll takes ownership immediately; never keep moving
      // a grid underneath a user's finger or delay the next photo action.
      onPointerDown:(_)=>finish(),onPointerSignal:(_)=>finish(),
      child:AnimatedBuilder(animation:movement,child:widget.child,builder:(_,child)=>
        Transform.translate(key:const ValueKey('library-collection-entrance'),
          offset:Offset(sign*12*(1-_Motion.settle.transform(movement.value)),0),child:child))));
  }
}

// A critically damped spring settles finger-driven pages without a bounce.
// The arrow curve samples the same zero-velocity spring over a bounded time,
// so a button press has the same unhurried arrival as a released swipe.
class _CoverFlowPhysics extends ScrollPhysics {
  const _CoverFlowPhysics({super.parent});
  @override _CoverFlowPhysics applyTo(ScrollPhysics? ancestor)=>
    _CoverFlowPhysics(parent:buildParent(ancestor));
  @override SpringDescription get spring=>
    const SpringDescription(mass:1,stiffness:400,damping:40);
}
class _CoverFlowArrival extends Curve {
  const _CoverFlowArrival();
  static double response(double t)=>1-(1+t)*math.exp(-t);
  @override double transformInternal(double t)=>response(t*7.2)/response(7.2);
}

/// A lazy Focus Carousel over the same stable record IDs as the grid.
/// The single scroll position drives every card, without a perspective
/// transform or a change of artwork at the nearest-page threshold.
class _FavouriteGallery extends StatefulWidget{
  final List<String> ids;
  final String? focusedId;
  final bool animate;
  final ValueChanged<String> onFocus;
  final VoidCallback? onRoom;
  final Widget Function(int index,int decodeWidth,bool active,VoidCallback focus,PageController? motion) artwork;
  const _FavouriteGallery({required this.ids,required this.focusedId,required this.animate,
    required this.onFocus,required this.artwork,this.onRoom});
  @override State<_FavouriteGallery> createState()=>_FavouriteGalleryState();
}

class _FavouriteGalleryState extends State<_FavouriteGallery>{
  static const fraction=.78;
  late int index,nearest;
  late final PageController pages;
  int revision=0,navigationTicket=0;
  int? destination;
  bool remapping=false;
  @override void initState(){
    super.initState();
    index=nearest=math.max(0,widget.ids.indexOf(widget.focusedId??''));
    pages=PageController(initialPage:index,viewportFraction:fraction,keepPage:false);
    widget.onFocus(widget.ids[index]);
  }
  @override void didUpdateWidget(covariant _FavouriteGallery oldWidget){
    super.didUpdateWidget(oldWidget);
    if(listEquals(oldWidget.ids,widget.ids)){
      if(oldWidget.animate&&!widget.animate)settleWithoutMotion();
      return;
    }
    destination=null;navigationTicket++;
    final id=oldWidget.ids[nearest.clamp(0,oldWidget.ids.length-1).toInt()];
    final found=widget.ids.indexOf(id);
    index=nearest=found>=0?found:nearest.clamp(0,widget.ids.length-1).toInt();
    widget.onFocus(widget.ids[index]);
    remapping=true;
    final target=index,token=++revision;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||token!=revision)return;
      if(pages.hasClients)pages.jumpToPage(target);
      remapping=false;
    });
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(!motion)settleWithoutMotion();
  }
  @override void dispose(){navigationTicket++;pages.dispose();super.dispose();}
  bool get motion=>widget.animate&&_motionEnabled(context);
  void settleWithoutMotion(){
    final target=destination??nearest,ticket=navigationTicket;
    if(destination==null&&index==nearest&&(!pages.hasClients||
      !pages.position.hasContentDimensions||((pages.page??nearest.toDouble())-nearest).abs()<.001))return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted&&!motion&&ticket==navigationTicket)focus(target);
    });
  }
  void releaseArrowIntent(){
    if(destination==null)return;
    navigationTicket++;
    setState(()=>destination=null);
  }
  void step(int delta)=>focus((destination??nearest)+delta);
  void commitFocus(){
    if(!mounted||remapping||!pages.hasClients||!pages.position.hasContentDimensions)return;
    final page=pages.page;
    if(page==null||(page-page.round()).abs()>.01)return;
    final next=page.round().clamp(0,widget.ids.length-1).toInt();
    if(index!=next){
      setState(()=>index=nearest=next);
      widget.onFocus(widget.ids[next]);
    }
  }
  void focus(int target){
    if(remapping||!pages.hasClients||target<0||target>=widget.ids.length)return;
    final ticket=++navigationTicket;
    if(!motion){
      if(destination!=null)setState(()=>destination=null);
      pages.jumpToPage(target);
      if(index!=target){setState(()=>index=nearest=target);widget.onFocus(widget.ids[target]);}
      return;
    }
    setState(()=>destination=target);
    // Retarget from the live scroll offset rather than the last completed
    // page. Rapid taps accumulate and a new touch immediately owns the page.
    final distance=(target-(pages.page??index.toDouble())).abs();
    final duration=Duration(milliseconds:(360+math.max(0,distance-1)*60).round().clamp(360,440).toInt());
    unawaited(pages.animateToPage(target,duration:duration,curve:const _CoverFlowArrival()).whenComplete((){
      if(mounted&&ticket==navigationTicket){
        commitFocus();
        setState(()=>destination=null);
      }
    }));
  }
  @override Widget build(BuildContext context){
    final animate=motion,rtl=Directionality.of(context)==TextDirection.rtl;
    return LayoutBuilder(builder:(ctx,box){
      // Keep the artwork large, with just a small preview of either
      // neighbour, even when portrait artwork is height-limited in a
      // wide window. The toolbar keeps its existing full width.
      final availableHeight=box.maxHeight-(box.maxHeight>=48?48:0);
      final stageWidth=math.min(box.maxWidth,math.max(1.0,((availableHeight-12)*.75+8)/fraction));
      return Column(key:const ValueKey('library-favourites-gallery'),children:[
        Expanded(child:Center(child:SizedBox(width:stageWidth,child:Listener(onPointerDown:(_)=>releaseArrowIntent(),child:NotificationListener<ScrollEndNotification>(onNotification:(notification){
          if(notification.depth==0)commitFocus();
          return false;
        },child:PageView.builder(
          key:const ValueKey('favourites-gallery-pages'),controller:pages,itemCount:widget.ids.length,
          // Windows mouse drags should follow the same live photo motion
          // as touch. Keep this opt-in on the artwork carousel only, so
          // text selection and other desktop scrollables are unaffected.
          scrollBehavior:_desktop?ScrollConfiguration.of(ctx).copyWith(
            dragDevices:{...ScrollConfiguration.of(ctx).dragDevices,ui.PointerDeviceKind.mouse}):null,
          physics:animate?const _CoverFlowPhysics():null,
          onPageChanged:(next){
            if(remapping||next<0||next>=widget.ids.length)return;
            nearest=next;
            // Update the private navigation target, not the active record,
            // count or sliver. Selection is committed only at rest, even
            // when reduced motion skips an arrow animation.
          },
          findChildIndexCallback:(key){
            if(key is! ValueKey<String>)return null;
            final i=widget.ids.indexOf(key.value);
            return i<0?null:i;
          },
          itemBuilder:(_,i)=>LayoutBuilder(key:ValueKey(widget.ids[i]),builder:(ctx,card){
            final width=math.max(1.0,math.min(card.maxWidth-8,(card.maxHeight-12)*.75));
            final height=width*4/3;
            final decodeWidth=(width*MediaQuery.devicePixelRatioOf(ctx)).ceil().clamp(1,360).toInt();
            return Center(child:AnimatedBuilder(animation:pages,
              child:SizedBox(width:width,height:height,child:RepaintBoundary(
                child:DecoratedBox(decoration:BoxDecoration(borderRadius:_desktop?_desktopPanelRadius:BorderRadius.circular(12),
                  boxShadow:highContrast?null:const [BoxShadow(
                    color:Color(0x24000000),blurRadius:8,offset:Offset(0,3))]),
                  child:widget.artwork(i,decodeWidth,i==index,()=>focus(i),animate?pages:null)))),
              builder:(_,child){
                // The page itself slides with the finger (or arrow).
                // A small, continuous 2D scale is the only focus effect.
                // It neither rotates, covers nor darkens the image.
                final page=animate&&pages.hasClients&&pages.position.hasContentDimensions?
                  pages.page??index.toDouble():index.toDouble();
                final distance=(i-page).abs().clamp(0.0,1.0).toDouble();
                final depth=distance*distance*(3-2*distance);
                final scale=animate?1-.08*depth:1.0;
                return Transform(key:ValueKey('favourites-gallery-transform-${widget.ids[i]}'),
                  alignment:Alignment.center,transform:Matrix4.diagonal3Values(scale,scale,1),
                  child:child);
              }));
          }))))))),

        if(box.maxHeight>=48)SizedBox(height:48,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton(tooltip:tr('Gallery room'),onPressed:widget.onRoom??(){},
            icon:const _StudioIcon(Icons.museum_outlined)),
          IconButton(tooltip:tr('Previous photo'),onPressed:(destination??index)==0?null:()=>step(-1),
            icon:_StudioIcon(rtl?Icons.chevron_right:Icons.chevron_left)),
          Flexible(child:Semantics(liveRegion:true,child:Text(trFormat('{current} of {total}',{'current':index+1,'total':widget.ids.length}),
            key:const ValueKey('favourites-gallery-position'),textAlign:TextAlign.center,
            style:Theme.of(context).textTheme.labelLarge))),
          IconButton(tooltip:tr('Next photo'),onPressed:(destination??index)==widget.ids.length-1?null:()=>step(1),
            icon:_StudioIcon(rtl?Icons.chevron_left:Icons.chevron_right))
        ]))
      ]);
    });
  }
}


/// A watch-inspired staggered lattice of framed prints. The selected
/// artwork begins at the centre of the cluster, with subsequent records
/// arranged in hexagonal rings. World coordinates survive viewport changes.
class _MuseumLattice{
  static const rowPitch=1.18;
  final centres=<Offset>[];
  final cells=<(int,int),int>{};
  late final Rect bounds;
  int radius=0;
  _MuseumLattice(int count){
    void add(int q,int r){
      cells[(q,r)]=centres.length;
      centres.add(Offset(q+r*.5,r*rowPitch));
    }
    add(0,0);
    const directions=[(-1,1),(-1,0),(0,-1),(1,-1),(1,0),(0,1)];
    for(int ring=1;centres.length<count;ring++){
      radius=ring;
      int q=ring,r=0;
      for(final (dq,dr) in directions){
        for(int step=0;step<ring&&centres.length<count;step++){
          add(q,r);q+=dq;r+=dr;
        }
      }
    }
    double left=0,right=0,top=0,bottom=0;
    for(final c in centres){
      left=math.min(left,c.dx);right=math.max(right,c.dx);
      top=math.min(top,c.dy);bottom=math.max(bottom,c.dy);
    }
    bounds=Rect.fromLTRB(left,top,right,bottom);
  }
  Offset clamp(Offset point){
    final x=point.dx.clamp(bounds.left,bounds.right).toDouble();
    final y=point.dy.clamp(bounds.top,bounds.bottom).toDouble();
    final r=y/rowPitch,q=x-r*.5;
    final distance=math.max(q.abs(),math.max(r.abs(),(q+r).abs()));
    // Do not let a diagonal drag wander into a blank corner beyond
    // the hexagonal cluster. A partial outer ring still has neighbours.
    final factor=distance>radius&&distance>0?radius/distance:1.0;
    return Offset(x*factor,y*factor);
  }
  int nearest(Offset point){
    final row=(point.dy/rowPitch).round();
    final column=(point.dx-row*.5).round();
    int? best;double distance=double.infinity;
    void consider(int i){
      final d=(centres[i]-point).distanceSquared;
      if(d<distance){distance=d;best=i;}
    }
    for(int r=row-2;r<=row+2;r++)for(int q=column-3;q<=column+3;q++){
      final i=cells[(q,r)];if(i!=null)consider(i);
    }
    if(best==null)for(int i=0;i<centres.length;i++)consider(i);
    return best!;
  }
  List<int> visible(Offset anchor,Size viewport,double pitch){
    // Half-cell window anchors differ from the live camera by at most
    // a quarter cell. Include the maximum framed print radius plus that
    // offset, not an entire extra row of offscreen thumbnails.
    final halfWidth=viewport.width/(2*pitch)+.85;
    final halfHeight=viewport.height/(2*pitch)+.95;
    final result=<int>[];
    for(int r=((anchor.dy-halfHeight)/rowPitch).ceil();
        r<=((anchor.dy+halfHeight)/rowPitch).floor();r++){
      for(int q=(anchor.dx-halfWidth-r*.5).ceil();
          q<=(anchor.dx+halfWidth-r*.5).floor();q++){
        final i=cells[(q,r)];if(i!=null)result.add(i);
      }
    }
    return result..sort();
  }
}

/// Move and magnify the existing artwork layers during paint. No layout,
/// new thumbnail request, or child tree rebuild is needed per frame.
class _MuseumLens extends FlowDelegate{
  final ValueNotifier<Offset> camera;
  final _MuseumLattice lattice;
  final List<int> visible;
  final Size frame;
  final double pitch;
  final bool animate;
  const _MuseumLens({required this.camera,required this.lattice,required this.visible,
    required this.frame,required this.pitch,required this.animate}):super(repaint:camera);
  @override BoxConstraints getConstraintsForChild(int i,BoxConstraints constraints)=>BoxConstraints.tight(frame);
  @override void paintChildren(FlowPaintingContext context){
    final origin=context.size.center(Offset.zero),centre=camera.value;
    // Paint distant prints first; the focal artwork never disappears
    // behind another print during the same continuous camera glide.
    final order=List<int>.generate(visible.length,(i)=>i);
    order.sort((a,b)=>(lattice.centres[visible[b]]-centre).distanceSquared
      .compareTo((lattice.centres[visible[a]]-centre).distanceSquared));
    for(final child in order){
      final delta=lattice.centres[visible[child]]-centre;
      final scale=animate ? .74+.52*math.exp(-.72*delta.distanceSquared) : 1.0;
      final at=origin+delta*pitch;
      context.paintChild(child,transform:Matrix4.identity()
        ..translate(at.dx-frame.width*scale/2,at.dy-frame.height*scale/2)
        ..scale(scale,scale,1.0));
    }
  }
  @override bool shouldRelayout(covariant _MuseumLens old)=>frame!=old.frame;
  @override bool shouldRepaint(covariant _MuseumLens old)=>camera!=old.camera||lattice!=old.lattice||
    !listEquals(visible,old.visible)||frame!=old.frame||pitch!=old.pitch||animate!=old.animate;
}

class _MuseumGallery extends StatefulWidget{
  final List<String> ids;
  final String? focusedId;
  final bool animate;
  final ValueChanged<String> onFocus;
  final VoidCallback onCoverFlow;
  final List<Widget> Function(int index,bool enabled)? actions;
  final Widget Function(int index,int decodeWidth,bool active,VoidCallback focus) artwork;
  const _MuseumGallery({required this.ids,required this.focusedId,required this.animate,
    required this.onFocus,required this.onCoverFlow,required this.artwork,this.actions});
  @override State<_MuseumGallery> createState()=>_MuseumGalleryState();
}
class _MuseumGalleryState extends State<_MuseumGallery> with SingleTickerProviderStateMixin{
  late int index;
  late _MuseumLattice lattice;
  late final ValueNotifier<Offset> camera,window;
  late final AnimationController travel;
  Offset from=Offset.zero,to=Offset.zero;
  int? destination;
  bool dragging=false;
  double pitch=1;
  bool get motion=>widget.animate&&_motionEnabled(context);
  bool get moving=>dragging||destination!=null;
  Offset windowFor(Offset c)=>Offset((c.dx*2).round()/2,(c.dy*2).round()/2);
  void move(Offset point){
    final c=lattice.clamp(point);
    camera.value=c;
    // Rebuild only when a half-cell camera boundary changes. Existing
    // visible Flow children keep their stable artwork element keys.
    window.value=windowFor(c);
  }
  @override void initState(){
    super.initState();
    lattice=_MuseumLattice(widget.ids.length);
    index=math.max(0,widget.ids.indexOf(widget.focusedId??''));
    camera=ValueNotifier(lattice.centres[index]);window=ValueNotifier(windowFor(camera.value));
    travel=AnimationController(vsync:this)..addListener((){
      move(Offset.lerp(from,to,const _CoverFlowArrival().transform(travel.value))!);
    })..addStatusListener((status){
      if(status==AnimationStatus.completed&&destination!=null)finish(destination!);
    });
    widget.onFocus(widget.ids[index]);
  }
  @override void didUpdateWidget(covariant _MuseumGallery oldWidget){
    super.didUpdateWidget(oldWidget);
    if(listEquals(oldWidget.ids,widget.ids))return;
    travel.stop();destination=null;dragging=false;
    final id=oldWidget.ids[index.clamp(0,oldWidget.ids.length-1).toInt()];
    final found=widget.ids.indexOf(id);
    index=found>=0?found:index.clamp(0,widget.ids.length-1).toInt();
    lattice=_MuseumLattice(widget.ids.length);
    move(lattice.centres[index]);widget.onFocus(widget.ids[index]);
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(!motion&&travel.isAnimating&&destination!=null){
      final target=destination!;
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(mounted&&!motion&&destination==target)finish(target);
      });
    }
  }
  @override void dispose(){travel.dispose();camera.dispose();window.dispose();super.dispose();}
  void finish(int target){
    if(!mounted||target<0||target>=widget.ids.length)return;
    travel.stop();move(lattice.centres[target]);
    setState((){index=target;destination=null;dragging=false;});
    widget.onFocus(widget.ids[index]);
  }
  void select(int target){
    if(target<0||target>=widget.ids.length)return;
    travel.stop();from=camera.value;to=lattice.centres[target];
    if(!motion||(to-from).distance<.001){finish(target);return;}
    setState((){destination=target;dragging=false;});
    travel.duration=Duration(milliseconds:(320+math.min(140,(to-from).distance*35)).round());
    travel.forward(from:0);
  }
  void beginPan(DragStartDetails _){
    travel.stop();setState((){destination=null;dragging=true;});
  }
  void pan(DragUpdateDetails details)=>move(camera.value-details.delta/pitch);
  void endPan(DragEndDetails details){
    // A brief release projection gives a purposeful flick without an
    // unbounded fling across the collection. Touch always owns the view.
    final velocity=details.velocity.pixelsPerSecond;
    var projection=-velocity*.10/pitch;
    if(projection.distance>1.8)projection=projection/projection.distance*1.8;
    select(lattice.nearest(lattice.clamp(camera.value+projection)));
  }
  void step(int delta)=>select((destination??(dragging?lattice.nearest(camera.value):index))+delta);
  void freezeForDetail(){
    if(!moving)return;
    travel.stop();
    // Keep the exact on-screen camera, even when an artwork is tapped
    // during a glide. Returning from its detail must not teleport the room.
    setState((){destination=null;dragging=false;index=lattice.nearest(camera.value);});
    widget.onFocus(widget.ids[index]);
  }
  @override Widget build(BuildContext context){
    final animate=motion,rtl=Directionality.of(context)==TextDirection.rtl;
    final theme=Theme.of(context).colorScheme;
    final current=destination??index;
    return LayoutBuilder(builder:(ctx,box){
      return Column(key:const ValueKey('library-favourites-gallery'),children:[
        Expanded(child:LayoutBuilder(builder:(ctx,stage){
          // Roughly three columns by several rows on a phone, with
          // further framed art around the edges of the focus cluster.
          final viewport=stage.biggest;
          // Avoid an unbounded number of tiny tiles on a very wide or
          // tall window; the active thumbnail cache has a fixed limit.
          pitch=math.max(1.0,math.max(math.min(viewport.width/3.0,viewport.height/3.3),
            math.max(viewport.width/6.0,viewport.height/7.0)));
          final mat=(pitch*.043).clamp(2.0,7.0);
          final border=(pitch*.018).clamp(1.0,3.0);
          final width=math.max(1.0,pitch*.78-2*(mat+border));
          final frame=Size(width+2*(mat+border),width*4/3+2*(mat+border));
          final wallColors=highContrast?[theme.surface,theme.surface,theme.surface]:
            _light?const [Color(0xfff7f2e9),Color(0xffded8ce),Color(0xffcbbdae)]:
              const [Color(0xff49433d),Color(0xff28252a),Color(0xff171518)];
          return ClipRect(child:DecoratedBox(
            key:const ValueKey('museum-gallery-wall'),
            decoration:BoxDecoration(gradient:RadialGradient(radius:.9,colors:wallColors,
              stops:const [0,.50,1])),
            child:GestureDetector(behavior:HitTestBehavior.opaque,
              onPanStart:beginPan,onPanUpdate:pan,onPanEnd:endPan,
              onPanCancel:()=>select(lattice.nearest(camera.value)),
              child:AnimatedBuilder(animation:window,builder:(_,__){
                final visible=lattice.visible(window.value,viewport,pitch);
                return Flow(key:const ValueKey('museum-gallery-prints'),
                  delegate:_MuseumLens(camera:camera,lattice:lattice,visible:visible,
                    frame:frame,pitch:pitch,animate:animate),
                  children:[
                    for(final i in visible)_museumPrint(i,width,mat,border,theme,animate),
                  ]);
              }))));
        })),
        if(box.maxHeight>=48)_museumControls(ctx,box,current,rtl),
      ]);
    });
  }
  Widget _museumControls(BuildContext context,BoxConstraints box,int current,bool rtl){
    final actions=widget.actions?.call(index,!moving)??const <Widget>[];
    // Keep the prints themselves unobstructed. On narrow screens and
    // enlarged text, place the count above the touch-sized controls.
    final separateCount=actions.isNotEmpty&&box.maxHeight>=150&&box.maxWidth<400&&
      MediaQuery.textScalerOf(context).scale(16)>21;
    Widget count()=>Semantics(liveRegion:true,child:Text(
      trFormat('{current} of {total}',{'current':index+1,'total':widget.ids.length}),
      key:const ValueKey('favourites-gallery-position'),textAlign:TextAlign.center,
      maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.labelLarge));
    return Column(mainAxisSize:MainAxisSize.min,children:[
      if(separateCount)Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:count()),
      SizedBox(height:48,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
        IconButton(tooltip:tr('Focus Carousel'),isSelected:true,onPressed:widget.onCoverFlow,
          icon:const _StudioIcon(Icons.view_carousel_outlined)),
        IconButton(tooltip:tr('Previous photo'),onPressed:current==0?null:()=>step(-1),
          icon:_StudioIcon(rtl?Icons.chevron_right:Icons.chevron_left)),
        if(!separateCount)Flexible(child:count()),
        IconButton(tooltip:tr('Next photo'),onPressed:current==widget.ids.length-1?null:()=>step(1),
          icon:_StudioIcon(rtl?Icons.chevron_left:Icons.chevron_right)),
        ...actions,
      ])),
    ]);
  }
  Widget _museumPrint(int i,double width,double mat,double border,ColorScheme theme,bool animate){
    final active=i==index&&!moving;
    final frame=highContrast?theme.outline:const Color(0xff302a26);
    return RepaintBoundary(key:ValueKey('museum-print-${widget.ids[i]}'),
      child:DecoratedBox(
        decoration:BoxDecoration(
          color:highContrast?theme.surface:const Color(0xfff2ebdd),
          borderRadius:BorderRadius.circular(4),
          border:Border.all(width:border,color:active?theme.primary:frame),
          boxShadow:highContrast?null:const [BoxShadow(color:Color(0x55000000),blurRadius:7,offset:Offset(2,4))]),
        child:Padding(padding:EdgeInsets.all(mat+border),
          child:widget.artwork(i,(width*(animate?1.26:1)*MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1,360).toInt(),
            active,freezeForDetail))));
  }
}

/// A proof is read on demand, not during thumbnail browsing. Keep editing
/// and transfer as explicit actions so opening a proof cannot send a photo.
Widget _libraryProofReset(VoidCallback reset)=>IconButton(
  tooltip:tr('Reset zoom'),onPressed:reset,icon:const _StudioIcon(Icons.fit_screen_outlined));

Widget _libraryProofActions({required bool editable,required VoidCallback edit,required VoidCallback send})=>
  Padding(padding:const EdgeInsets.all(12),child:Wrap(alignment:WrapAlignment.center,spacing:12,runSpacing:8,children:[
    if(editable)OutlinedButton.icon(onPressed:edit,icon:const _StudioIcon(Icons.edit_outlined),label:Text(tr('Edit'))),
    FilledButton.icon(onPressed:send,icon:const _StudioIcon(Icons.send_outlined),label:Text(tr('Send'))),
  ]));

class _LibraryPreview extends StatefulWidget{
  final Uint8List? bytes;
  final String name,details;
  final bool editable,conserveMotion;
  final Widget? thumbnail;
  final Future<Uint8List?> Function()? loadProof;
  final Future<String?> Function(BuildContext)? options;
  const _LibraryPreview(this.bytes,this.name,{required this.editable,required this.details,this.conserveMotion=false}):
    thumbnail=null,loadProof=null,options=null;
  const _LibraryPreview.museum(this.name,{required this.thumbnail,required this.loadProof,
    required this.options,this.conserveMotion=false}):bytes=null,editable=false,details='';
  bool get museum=>thumbnail!=null;
  @override State<_LibraryPreview> createState()=>_LibraryPreviewState();
}

class _LibraryPreviewState extends State<_LibraryPreview> with SingleTickerProviderStateMixin{
  var transform=TransformationController();
  final detailsScroll=ScrollController();
  final imageKey=GlobalKey();
  Uint8List? museumProof;
  int proofTicket=0;
  bool loadingProof=false,failedProof=false,choosingOptions=false;
  @override void initState(){
    super.initState();
    if(widget.loadProof!=null)requestProof();
  }
  void requestProof(){
    if(loadingProof)return;
    final token=++proofTicket;
    setState((){loadingProof=true;failedProof=false;museumProof=null;});
    unawaited(()async{
      try{
        final bytes=await widget.loadProof!();
        if(!mounted||token!=proofTicket)return;
        if(bytes==null||bytes.isEmpty){setState((){loadingProof=false;failedProof=true;});return;}
        // Keep the thumbnail visible until the full proof actually
        // paints its first frame, not merely until its bytes arrive.
        setState(()=>museumProof=bytes);
      }catch(_){
        if(mounted&&token==proofTicket)setState((){loadingProof=false;failedProof=true;});
      }
    }());
  }
  void proofDecoded(int token,bool success){
    if(!loadingProof)return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted&&token==proofTicket&&loadingProof)setState((){loadingProof=false;failedProof=!success;});
    });
  }
  Future<void> openOptions()async{
    if(choosingOptions)return;
    choosingOptions=true;
    try{
      final choice=await widget.options!(context);
      if(mounted&&choice!=null&&ModalRoute.isCurrentOf(context)==true)Navigator.pop(context,choice);
    }finally{choosingOptions=false;}
  }
  Widget previewArtwork(){
    if(!widget.museum)return Image.memory(widget.bytes!,key:imageKey,
      fit:BoxFit.contain,filterQuality:FilterQuality.low);
    final proof=museumProof,token=proofTicket;
    return SizedBox.expand(key:imageKey,child:Stack(fit:StackFit.expand,children:[
      widget.thumbnail!,
      if(proof!=null)Image.memory(proof,key:ValueKey('museum-proof-$token'),fit:BoxFit.contain,
        filterQuality:FilterQuality.low,
        frameBuilder:(_,child,frame,synchronous){
          if(frame==null&&!synchronous)return const SizedBox.shrink();
          proofDecoded(token,true);
          return ColoredBox(color:_canvas,child:child);
        },errorBuilder:(_,__,___){
          proofDecoded(token,false);return const SizedBox.shrink();
        }),
    ]));
  }
  int resetTicket=0;
  Matrix4Tween? resetTween;
  late final AnimationController resetMotion=AnimationController(vsync:this)..addListener((){
    final value=resetMotion.value;
    transform.value=value>=1?Matrix4.identity():resetTween!.transform(_Motion.settle.transform(value));
  });
  void stopReset(){
    resetTicket++;
    if(resetMotion.isAnimating)resetMotion.stop();
  }
  bool get animate=>!_visualMotionConserve(context,widget.conserveMotion)&&_decorativeMotionEnabled(context);
  void resetZoom(){
    stopReset();
    final start=Matrix4.copy(transform.value),ticket=resetTicket;
    final duration=animate?const Duration(milliseconds:_Motion.normal):Duration.zero;
    // Recreate the gesture surface to stop old pan inertia, but retain
    // the image state and pixels throughout the return to fit.
    final previous=transform;
    setState(()=>transform=TransformationController(
      duration==Duration.zero?Matrix4.identity():start));
    WidgetsBinding.instance.addPostFrameCallback((_)=>previous.dispose());
    if(duration==Duration.zero||start.isIdentity())return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||ticket!=resetTicket)return;
      if(!animate){transform.value=Matrix4.identity();return;}
      resetTween=Matrix4Tween(begin:start,end:Matrix4.identity());
      resetMotion.duration=duration;
      resetMotion.forward(from:0);
    });
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(resetMotion.isAnimating&&!animate){stopReset();transform.value=Matrix4.identity();}
  }
  @override void dispose(){proofTicket++;resetMotion.dispose();transform.dispose();detailsScroll.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(
    key:widget.museum?const ValueKey('museum-artwork-detail'):null,
    appBar:AppBar(title:Text(widget.name,maxLines:1,overflow:TextOverflow.ellipsis),actions:[
      _libraryProofReset(resetZoom),
      if(widget.museum)IconButton(key:const ValueKey('museum-artwork-options'),
        tooltip:tr('Project options'),icon:const _StudioIcon(Icons.more_horiz),onPressed:openOptions),
    ]),
    body:SafeArea(child:LayoutBuilder(builder:(ctx,space){
      final wide=space.maxWidth>=520&&space.maxWidth>space.maxHeight*1.5;
      final details=Scrollbar(controller:detailsScroll,thumbVisibility:true,
        child:SingleChildScrollView(key:const ValueKey('library-preview-details'),controller:detailsScroll,
          primary:false,padding:const EdgeInsets.all(12),
          child:Text(widget.details,textAlign:TextAlign.center)));
      final actions=_libraryProofActions(editable:widget.editable,edit:()=>Navigator.pop(context,'Edit'),
        send:()=>Navigator.pop(context,'Send'));
      final viewer=GestureDetector(onDoubleTap:(){
        stopReset();
        if(!transform.value.isIdentity()){resetZoom();return;}
        final size=imageKey.currentContext?.size;
        if(size!=null)transform.value=Matrix4.identity()..translate(-size.width,-size.height)..scale(3.0);
      },child:Listener(onPointerDown:(_)=>stopReset(),child:InteractiveViewer(
        key:ObjectKey(transform),transformationController:transform,
        maxScale:10,child:Center(child:previewArtwork()))));
      if(widget.museum)return Stack(fit:StackFit.expand,children:[
        viewer,
        if(loadingProof||failedProof)Positioned(bottom:12,left:12,right:12,child:Center(
          child:Material(color:surface,borderRadius:_panelRadius,child:failedProof
            ?TextButton.icon(onPressed:requestProof,icon:const _StudioIcon(Icons.refresh),label:Text(tr('Retry preview')))
            :Padding(padding:const EdgeInsets.all(10),child:Semantics(label:tr('Preparing…'),
              child:const SizedBox.square(dimension:20,child:CircularProgressIndicator(strokeWidth:2))))))),
      ]);
      // Keep artwork and transfer actions visible, even when the complete
      // saved recipe or album wraps across many lines at enlarged text.
      return Flex(direction:wide?Axis.horizontal:Axis.vertical,children:[
        Expanded(child:viewer),
        if(wide)...[
          VerticalDivider(width:1,color:_hairline),
          SizedBox(width:math.min(340.0,space.maxWidth*.48),child:Column(children:[
            Expanded(child:widget.details.isEmpty?const SizedBox.shrink():Center(child:details)),
            actions,
          ])),
        ]else...[
          if(widget.details.isNotEmpty)ConstrainedBox(
            constraints:BoxConstraints(maxHeight:math.min(160.0,space.maxHeight*.26)),
            child:details),
          actions,
        ]
      ]);
    })));
}

/// A confirmed pin changes the glyph immediately, then gives just the small
/// artwork badge a soft acknowledgement. Pending and failed saves never
/// display a filled heart, and the surrounding touch target does not move.
class _LibraryFavouriteMark extends StatefulWidget{
  final bool pending,starred,animate;
  const _LibraryFavouriteMark({required this.pending,required this.starred,this.animate=true});
  @override State<_LibraryFavouriteMark> createState()=>_LibraryFavouriteMarkState();
}
class _LibraryFavouriteMarkState extends State<_LibraryFavouriteMark> with SingleTickerProviderStateMixin{
  late final AnimationController pulse=AnimationController(vsync:this,value:1,
    duration:const Duration(milliseconds:_Motion.normal));
  static final motion=TweenSequence<double>([
    TweenSequenceItem(tween:Tween(begin:.94,end:1.12).chain(CurveTween(curve:Curves.easeOutCubic)),weight:40),
    TweenSequenceItem(tween:Tween(begin:1.12,end:1.0).chain(CurveTween(curve:_Motion.settle)),weight:60),
  ]);
  bool get enabled=>widget.animate&&_decorativeMotionEnabled(context);
  void settle(){pulse.stop();pulse.value=1;}
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(!enabled)settle();
  }
  @override void didUpdateWidget(covariant _LibraryFavouriteMark old){
    super.didUpdateWidget(old);
    if(!enabled||widget.pending||!widget.starred)settle();
    else if(old.pending&&!widget.pending&&widget.starred)pulse.forward(from:0);
  }
  @override void dispose(){pulse.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:pulse,
    child:_projectActionIcon(widget.pending?Icons.hourglass_top:widget.starred?Icons.favorite:Icons.favorite_border,
      foreground:!widget.pending&&widget.starred&&!highContrast?accent:Colors.white),
    builder:(_,child)=>Transform.scale(key:const ValueKey('library-favourite-motion'),
      scale:motion.evaluate(pulse),child:child));
}

// Keep each value attached to its artwork identity, rather than asking the
// reader to untangle one long line when translations or text size wrap it.
class _LibraryDifferenceRow extends StatelessWidget{
  final String field;
  final List<String> values;
  final int selected;
  final bool animate;
  const _LibraryDifferenceRow(this.field,this.values,this.selected,{super.key,this.animate=false});
  @override Widget build(BuildContext context){
    final label=tr(field),style=Theme.of(context).textTheme;
    return Padding(padding:EdgeInsets.only(bottom:_desktop?_WinSpace.panel:10),child:Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Padding(padding:EdgeInsets.only(bottom:_desktop?_WinSpace.related:6),child:Text(label,style:style.titleSmall)),
        LayoutBuilder(builder:(ctx,box){
          // Wide normal text can show all four cells; at larger text or narrow
          // side panels preserve room for each complete value and its letter.
          final space=_desktop?_WinSpace.related:6.0;
          final letterWidth=_editorOneLineWidth(ctx,const ['A','B','C','D'],style.labelLarge!);
          // Measure and paint compact comparison data using the same scale.
          final dataStyle=_desktop?style.bodyMedium!:style.bodyMedium!.copyWith(fontSize:15);
          final wordWidth=_editorOneLineWidth(ctx,values.expand((v)=>v.split(RegExp(r'\s+'))),dataStyle);
          final minimum=math.max(math.max(84.0,MediaQuery.textScalerOf(ctx).scale(15)*3.6),
            letterWidth+wordWidth+(_desktop?3*space:19));
          // Prefer complete columns in pairs. Long album/profile names get
          // wider cells rather than being broken into a letter per line.
          final columns=[values.length,if(values.length>2)2,1].firstWhere(
            (n)=>(box.maxWidth-space*(n-1))/n>=minimum,orElse:()=>1);
          final width=(box.maxWidth-space*(columns-1))/columns;
          Widget cell(int i){
            final active=selected==i;
            final target=active?1.0:0.0;
            final contents=Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(String.fromCharCode(65+i),style:style.labelLarge?.copyWith(
                color:active?_accentInk:_secondaryText)),
              SizedBox(width:_desktop?_WinSpace.related:5),
              Expanded(child:Text(values[i],style:dataStyle.copyWith(color:_primaryText))),
            ]);
            Widget paint(double value,Widget? child)=>Container(
              padding:EdgeInsets.symmetric(horizontal:_desktop?_WinSpace.related:6,vertical:_desktop?_WinSpace.related:6),
              decoration:BoxDecoration(color:Color.lerp(surface,_lilacWash,value),
                borderRadius:_desktop?_desktopControlRadius:BorderRadius.circular(10),
                border:Border.all(color:Color.lerp(_hairline,_accentInk,value)!)),
              child:child);
            // Only the selection paint moves. The values, proof, chosen
            // action and semantics update immediately, with no second card.
            // Re-target the existing colour while a rapid choice is in flight.
            return Semantics(key:ValueKey('library-difference-$field-$i'),
              label:'$label, ${String.fromCharCode(65+i)}, ${values[i]}',
              selected:active,excludeSemantics:true,
              child:SizedBox(width:width,child:animate?
                TweenAnimationBuilder<double>(tween:Tween(begin:target,end:target),
                  duration:const Duration(milliseconds:_Motion.fast),curve:_Motion.settle,
                  child:contents,builder:(_,value,child)=>paint(value,child)):
                paint(target,contents)));
          }
          return Wrap(spacing:space,runSpacing:space,children:[
            for(int i=0;i<values.length;i++)cell(i),
          ]);
        }),
      ]));
  }
}

ChoiceChip _libraryComparisonChoice(int i,{required bool selected,required bool compact,required ValueChanged<bool> onSelected})=>
  ChoiceChip(label:Text(String.fromCharCode(65+i)),selected:selected,showCheckmark:!compact,
    side:compact?BorderSide(color:selected?_accentInk:_hairline,width:selected?2:1):null,
    onSelected:onSelected);

// Also used by the desktop tool dock when choosing its untouched initial
// width; an explicitly dragged dock keeps the requested width.
double _libraryComparisonReportWidth(BuildContext context){
  final scale=MediaQuery.textScalerOf(context).scale(16)/16;
  return 300.0+180.0*(scale-1).clamp(0.0,1.0);
}

class _CompareSaved extends StatefulWidget{
  final List<Uint8List> photos;
  final List<_RowData> rows;
  final Map<String,String> Function(Map) labels;
  final bool legacyEconomy;
  const _CompareSaved(this.photos,this.rows,this.labels,{required this.legacyEconomy});
  @override State<_CompareSaved> createState()=>_CompareSavedState();
}

class _CompareSavedState extends State<_CompareSaved>{
  final transform=TransformationController();
  int current=0;
  bool slider=false;
  double split=.5;
  @override void dispose(){transform.dispose();super.dispose();}
  Widget photo(int i)=>InteractiveViewer(transformationController:transform,maxScale:10,
    child:Image.memory(widget.photos[i],fit:BoxFit.contain,gaplessPlayback:true,filterQuality:FilterQuality.low));
  @override Widget build(BuildContext context){
    final n=widget.photos.length;
    final recipes=[for(final row in widget.rows)<String,dynamic>{
      ...?row['edit'] as Map?,...widget.labels(row)}];
    final keys=recipes.expand((r)=>r.keys).toSet().where((key)=>
      !key.startsWith('@')&&recipes.map((r)=>r[key]).toSet().length>1).toList();
    void choose(String action)=>Navigator.pop(context,(current,action));
    final artwork=slider?LayoutBuilder(builder:(_,box)=>Stack(fit:StackFit.expand,children:[
        photo(0),ClipRect(clipper:_SplitClip(split),child:photo(1)),
        Positioned(left:box.maxWidth*split,top:0,bottom:0,child:const VerticalDivider(width:1,color:Colors.white))
      ])):Padding(padding:const EdgeInsets.symmetric(horizontal:8),
        child:LayoutBuilder(builder:(_,box){
          final gap=_desktop?_WinSpace.gutter:6.0;
          final rows=(n+1)~/2;
          // Fit every selected photo at once rather than scrolling through
          // cropped tiles. Keep the natural portrait ratio when it fits.
          final height=math.max(0.0,math.min((box.maxWidth-gap)/2/.75,
            (box.maxHeight-gap*(rows-1))/rows));
          final labelWidth=math.max(48.0,MediaQuery.textScalerOf(context).scale(14)+32);
          final compact=(height<180||MediaQuery.textScalerOf(context).scale(14)>20)&&
            (box.maxWidth-gap)/2>=labelWidth+40;
          return Center(child:SizedBox(height:height*rows+gap*(rows-1),
            child:GridView.builder(primary:false,padding:EdgeInsets.zero,
              physics:const NeverScrollableScrollPhysics(),itemCount:n,
              gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,
                crossAxisSpacing:gap,mainAxisSpacing:gap,mainAxisExtent:height),
              itemBuilder:(_,i){
                final selected=i==current;
                final label=_libraryComparisonChoice(i,selected:selected,compact:compact,
                  onSelected:(_)=>setState(()=>current=i));
                // Compact labels sit beside rather than over the image,
                // preserving the complete proof at accessible text sizes.
                if(compact)return Row(children:[
                  SizedBox(width:labelWidth,child:Center(child:label)),Expanded(child:photo(i))
                ]);
                return Stack(fit:StackFit.expand,children:[
                  photo(i),PositionedDirectional(start:4,top:4,child:label)
                ]);
              })));
        }));
    Widget splitChoice(int i){
      final selected=current==i;
      final button=TextButton(onPressed:()=>setState(()=>current=i),
        style:_desktop?null:TextButton.styleFrom(
          side:BorderSide(color:selected?_accentInk:Colors.transparent,width:2),
          backgroundColor:selected?_lilacWash:null),
        child:Text(String.fromCharCode(65+i)));
      // Match the grid choices' selected state without resizing either
      // letter target or the split slider when the send destination changes.
      return _desktop?button:MergeSemantics(key:ValueKey('android-library-split-choice-$i'),
        child:Semantics(selected:selected,child:button));
    }
    final splitSlider=Slider(value:split,onChanged:(v)=>setState(()=>split=v));
    final sliderControls=Row(children:[
      splitChoice(0),
      Expanded(child:_desktop?splitSlider:MergeSemantics(key:const ValueKey('android-library-split-divider'),
        child:Semantics(label:tr('Split comparison'),child:splitSlider))),
      splitChoice(1)]);
    final animateDifferences=!_visualMotionConserve(context,widget.legacyEconomy)&&_decorativeMotionEnabled(context);
    final differences=ListView(key:_desktop?const ValueKey('windows-library-comparison-differences'):null,
      primary:_desktop?false:null,
      padding:_desktop?_WinSpace.panelInsets:const EdgeInsets.symmetric(horizontal:16),children:[
      for(final key in keys)_LibraryDifferenceRow(key,
        [for(int i=0;i<n;i++)'${recipes[i][key]??"—"}'],current,
        key:ValueKey('library-difference-$key'),
        animate:animateDifferences),
      if(keys.isEmpty)Text(tr('No recorded differences'))
    ]);
    final actions=Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:_desktop?_WinSpace.related:4,children:[
      if(widget.rows[current]['edit']!=null)TextButton(onPressed:()=>choose('Save as Profile'),child:Text(tr('Save as Profile'))),
      FilledButton(onPressed:()=>choose('Send'),child:Text('${tr("Send")} ${String.fromCharCode(65+current)}'))]);
    final dock=_desktop?Padding(padding:const EdgeInsets.symmetric(horizontal:_WinSpace.panel,
      vertical:_WinSpace.related),child:actions):actions;
    return _toolKeys(Scaffold(appBar:AppBar(title:Text(tr('Compare')),
      toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,centerTitle:_desktop?false:null,actions:[
      if(n==2)IconButton(icon:_StudioIcon(slider?Icons.grid_view:Icons.compare),
        tooltip:tr(_desktop?'Compare':slider?'Side by side':'Split comparison'),
        onPressed:()=>setState((){slider=!slider;transform.value=Matrix4.identity();})),
      IconButton(icon:const _StudioIcon(Icons.zoom_out_map),tooltip:tr('Reset zoom'),
        onPressed:()=>transform.value=Matrix4.identity())
    ]),body:SafeArea(child:LayoutBuilder(builder:(_,space){
      // Windows reserves a real proof workspace independently of the
      // window's aspect ratio. Grow the report rail for accessible text,
      // using the vertical layout instead of squeezing either surface.
      final rail=_libraryComparisonReportWidth(context);
      final wide=_desktop?space.maxWidth>=640+rail+1:
        space.maxWidth>=520&&space.maxWidth>space.maxHeight*1.5;
      if(wide)return Row(children:[
        Expanded(child:Column(children:[Expanded(child:artwork),if(slider)sliderControls])),
        VerticalDivider(width:1,color:_hairline),
        SizedBox(key:_desktop?const ValueKey('windows-library-comparison-rail'):null,
          width:_desktop?rail:math.min(340.0,space.maxWidth*.42),child:Column(children:[
          Expanded(child:differences),dock,
        ]))
      ]);
      return Column(children:[
        Expanded(flex:3,child:artwork),
        if(slider)sliderControls,
        Expanded(child:differences),
        dock,
      ]);
    }))),{
      const SingleActivator(LogicalKeyboardKey.digit0,control:true):()=>transform.value=Matrix4.identity(),
      if(n==2)const SingleActivator(LogicalKeyboardKey.keyS):()=>setState((){
        slider=!slider;transform.value=Matrix4.identity();
      }),
    });
  }
}
class _SplitClip extends CustomClipper<Rect>{
  final double split;
  const _SplitClip(this.split);
  @override Rect getClip(Size size)=>Rect.fromLTWH(0,0,size.width*split,size.height);
  @override bool shouldReclip(_SplitClip oldClipper)=>oldClipper.split!=split;
}

Future<_RowData> _prepareLibraryRecord(_RowData r,Map<String,num> defaults,Map catalog)async{
    if(r['kind']=='project'&&r['edit']==null){
      final raw=await bridge.invokeMethod<String>('libraryEdit',r['id']);
      r['edit']=restoreEdit(jsonDecode(raw!) as Map,defaults,catalog);
    }
    return {'id':r['id'],'kind':r['kind'],'edit':r['edit'],
      'details':jsonEncode({for(final k in ['project','edit','album'])if(r[k]!=null)k:r[k]})};
  }
