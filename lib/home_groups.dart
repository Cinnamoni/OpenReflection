// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

// Keep the shelf's scrolling, preview cache and per-photo commands. Only
// project the visible IDs and route Open through the shared family picker.
class _GroupedShelf extends StatefulWidget {
  final _StudioState studio;
  final int tab,revision;
  final List<String> ids;
  final ValueChanged<String> open;
  final bool enabled;
  final Widget Function(BuildContext,int,VoidCallback) tile;
  final Widget Function(List<String>,IndexedWidgetBuilder) shelf;
  const _GroupedShelf({required this.studio,required this.tab,required this.ids,
    required this.revision,required this.enabled,required this.open,required this.tile,required this.shelf});
  @override State<_GroupedShelf> createState()=>_GroupedShelfState();
}

class _GroupedShelfState extends State<_GroupedShelf> with _ArtworkGroups<_GroupedShelf>{
  @override _StudioState get studio=>widget.studio;
  @override int get tab=>widget.tab;
  @override bool get stackView=>true;
  @override bool get variationView=>true;
  @override String keyOf(Map row)=>_identity(row);
  Map<String,_RowData>? records;
  int generation=0;
  bool saving=false;
  bool get active=>mounted&&widget.enabled&&!saving&&studio.foreground&&ModalRoute.isCurrentOf(context)==true;

  @override void initState(){super.initState();loadGroups();}
  @override void didUpdateWidget(_GroupedShelf old){
    super.didUpdateWidget(old);
    if(old.tab!=tab||old.revision!=widget.revision||!listEquals(old.ids,widget.ids)){
      records=null;
      loadGroups();
    }
  }
  Future<void> loadGroups()async{
    final request=++generation;
    try{
      final raw=await bridge.invokeMethod<String>('homeGroups',tab);
      if(!mounted||request!=generation||raw==null)return;
      final index=jsonDecode(raw) as Map;
      final rows=libraryRecords(studio.projects,{...index,'tags':studio.tags});
      final kind=const ['project','favorite','sent'][tab];
      final byId=<String,_RowData>{for(final row in rows)if(row['kind']==kind)row['id'] as String:row};
      // A concurrent removal must not hide an item from the original list
      // or allow a partial projection to overwrite the stored stack.
      if(!widget.ids.every(byId.containsKey))return;
      setState((){
        readStacks(index['stacks']);
        records=byId;
      });
    }catch(_){
      // Older hosts and unreadable metadata retain the flat, usable shelf.
    }
  }

  @override Widget libraryArtwork(_RowData row,int decodeWidth){
    if(tab==0)return studio.projectPreviews.browse(row['row'],decodeWidth,enabled:true);
    final cache=studio.homeSavedCaches[tab-1];
    final name=row['id'] as String;
    return _SavedPhotoPreview(thumbnail:cache.thumbnail(name),decodeWidth:decodeWidth,
      initialBytes:cache.previews.readyBytes(name),retryKey:ValueKey('variation-retry-$name'),
      retry:(){cache.forgetThumbnail(name);setState((){});});
  }

  Future<void> changeStack(List<_RowData> items,{bool split=false,bool removeOne=false})async{
    if(!active||items.any((row)=>records?[row['id']]!=row))return;
    final next=updatedStacks(items,split:split,removeOne:removeOne);
    if(next==null)return;
    setState(()=>saving=true);
    try{
      if(!await saveStacks(next))throw StateError('libraryStacks');
    }catch(_){
      if(mounted)notice(context,tr('Could not save stacks'));
    }finally{
      if(mounted)setState(()=>saving=false);
    }
  }

  Widget groupedTile(BuildContext ctx,_RowData row,int index,List<_RowData> covers){
    final id=keyOf(row),group=stackFor[id],family=variations[id];
    Future<void> open()async{
      if(!active)return;
      var selected=row;
      if(group!=null){
        final member=await chooseStackMember(group,covers);
        if(member==null||!active||records?[member['id']]!=member)return;
        selected=member;
      }
      final versions=variations[keyOf(selected)];
      final choice=versions==null?selected:await chooseVariation(versions);
      if(active&&choice!=null&&records?[choice['id']]==choice)widget.open(choice['id']);
    }
    bool accepts(_RowData other)=>active&&records?[other['id']]==other&&
      other!=row&&!(group?.contains(keyOf(other))??false);
    final tile=widget.tile(ctx,index,open);
    if(covers.length==1&&family==null)return tile;
    final colours=Theme.of(ctx).colorScheme;
    Widget badge(IconData icon,String count)=>Material(color:colours.inverseSurface,
      borderRadius:BorderRadius.circular(8),child:Padding(padding:const EdgeInsets.all(4),
        child:Row(mainAxisSize:MainAxisSize.min,children:[
          _StudioIcon(icon,size:18,color:colours.onInverseSurface),
          if(count.isNotEmpty)Flexible(child:Text(' $count',maxLines:1,overflow:TextOverflow.ellipsis,
            style:TextStyle(color:colours.onInverseSurface))),
        ])));
    final feedback=Material(color:Colors.transparent,child:badge(Icons.layers_outlined,''));
    // Mobile drags start on the stack control so a swipe anywhere else
    // still pages the shelf and a long press still selects the artwork.
    Widget drag(Widget child)=>Draggable<_RowData>(data:row,feedback:feedback,
      maxSimultaneousDrags:widget.enabled&&!saving?1:0,child:child);
    final control=SizedBox.square(dimension:48,child:group==null?
      IconButton(tooltip:tr('Stack images'),padding:EdgeInsets.zero,
        icon:badge(Icons.layers_outlined,''),onPressed:!widget.enabled||saving?null:()async{
          final target=await chooseVariation([
            for(final other in covers)
              if(other!=row&&(stackFor[keyOf(other)]?.first??keyOf(other))==keyOf(other))other,
          ],title:'Stack images');
          if(target!=null)await changeStack([target,row]);
        }):
      IconButton(tooltip:tr('Expand stack'),padding:EdgeInsets.zero,
        icon:badge(Icons.layers_outlined,'${group.length}'),onPressed:widget.enabled&&!saving?open:null));
    return DragTarget<_RowData>(onWillAcceptWithDetails:(d)=>accepts(d.data),
      onAcceptWithDetails:(d){if(accepts(d.data))changeStack([row,d.data]);},
      builder:(_,hover,__)=>Stack(fit:StackFit.expand,children:[
        _desktop?drag(tile):tile,
        if(family!=null)Align(alignment:AlignmentDirectional.centerStart,child:IgnorePointer(
          child:Semantics(label:'${family.length} ${tr("Variations")}',child:ExcludeSemantics(
            child:badge(Icons.photo_library_outlined,'${family.length}'))))),
        if(covers.length>1)Align(alignment:AlignmentDirectional.bottomStart,
          child:KeyedSubtree(key:ValueKey('home-stack-$id'),child:_desktop?control:drag(control))),
        if(hover.isNotEmpty)IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(
          border:Border.all(color:_accentInk,width:3),borderRadius:_artworkRadius),
          child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Chip(label:Text(tr('Stack images'))))))),
      ]));
  }

  @override Widget build(BuildContext context){
    final data=records;
    if(data==null)return widget.shelf(widget.ids,(ctx,i)=>widget.tile(ctx,i,()=>widget.open(widget.ids[i])));
    final indices={for(int i=0;i<widget.ids.length;i++)widget.ids[i]:i};
    final covers=consolidate([for(final id in widget.ids)data[id]!]);
    final visible=grouped(covers);
    return widget.shelf([for(final row in visible)row['id'] as String],
      (ctx,i)=>groupedTile(ctx,visible[i],indices[visible[i]['id']]!,covers));
  }
}

// The folder is its own route. Browsing a large stack never changes the
// underlying grid's scroll offset or selection.
class _StackFolder extends StatefulWidget{
  final List<_RowData> members;
  final Map<_RowData,int> counts;
  final Widget Function(_RowData,int) artwork;
  final bool conserveMotion;
  const _StackFolder({required this.members,required this.counts,required this.artwork,required this.conserveMotion});

  @override State<_StackFolder> createState()=>_StackFolderState();
}

class _StackFolderState extends State<_StackFolder>{
  final scroll=ScrollController();
  final nodes=<int,FocusNode>{};
  FocusNode node(int i)=>nodes.putIfAbsent(i,()=>FocusNode(debugLabel:'Stack artwork $i'));
  @override void dispose(){
    for(final focus in nodes.values)focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  KeyEventResult navigate(KeyEvent event,int columns,double height){
    if(event is KeyUpEvent||ModalRoute.isCurrentOf(context)!=true)return KeyEventResult.ignored;
    final current=nodes.entries.where((e)=>e.value.hasPrimaryFocus).firstOrNull?.key;
    if(current==null)return KeyEventResult.ignored;
    final forward=Directionality.of(context)==TextDirection.rtl?-1:1;
    final last=widget.members.length-1;
    final target=switch(event.logicalKey){
      LogicalKeyboardKey.arrowLeft=>current-forward,
      LogicalKeyboardKey.arrowRight=>current+forward,
      LogicalKeyboardKey.arrowUp=>current-columns,
      LogicalKeyboardKey.arrowDown=>current+columns,
      LogicalKeyboardKey.home=>0,
      LogicalKeyboardKey.end=>last,
      _=>null,
    };
    if(target==null)return KeyEventResult.ignored;
    final next=target.clamp(0,last).toInt();
    final top=(next~/columns)*(height+8);
    final bottom=top+height-scroll.position.viewportDimension;
    final offset=math.min(top,math.max(scroll.offset,bottom));
    if(offset!=scroll.offset)scroll.jumpTo(offset.clamp(0.0,scroll.position.maxScrollExtent).toDouble());
    // A lazily built row receives the pending request when it attaches.
    node(next).requestFocus();
    return KeyEventResult.handled;
  }

  @override Widget build(BuildContext context){
    final members=widget.members;
    final theme=Theme.of(context),scheme=theme.colorScheme;
    final title='${tr(members.first["kind"]=="project"?"Projects":"Photos")} · ${members.length}';
    final opaque=highContrast||scheme.surface==Colors.black;
    final radius=_desktop?_desktopPanelRadius:BorderRadius.circular(28);
    final maxWidth=_desktop?math.min(924.0,24+members.length*180.0):460.0;
    return SafeArea(child:Padding(padding:const EdgeInsets.all(16),child:Center(
      child:ConstrainedBox(constraints:BoxConstraints(maxWidth:maxWidth,maxHeight:_desktop?720:580),
        child:ClipRRect(borderRadius:radius,child:BackdropFilter(
          filter:ui.ImageFilter.blur(sigmaX:opaque?0:16,sigmaY:opaque?0:16),
          child:Material(key:const ValueKey('stack-folder'),color:scheme.surface.withOpacity(opaque?1:.92),
            shape:RoundedRectangleBorder(borderRadius:radius,
              side:BorderSide(color:highContrast?scheme.onSurface:scheme.outlineVariant)),
            child:Padding(padding:const EdgeInsets.fromLTRB(12,8,12,12),child:Column(
              mainAxisSize:MainAxisSize.min,children:[
                Row(children:[
                  const SizedBox(width:4),const _StudioIcon(Icons.layers_outlined),const SizedBox(width:8),
                  Expanded(child:Semantics(header:true,namesRoute:true,child:Text(title,
                    maxLines:1,overflow:TextOverflow.ellipsis,style:_desktop?theme.textTheme.titleLarge:theme.textTheme.titleMedium))),
                  IconButton(tooltip:tr('Close'),onPressed:()=>Navigator.pop(context),
                    icon:const _StudioIcon(Icons.close)),
                ]),
                const SizedBox(height:8),
                Flexible(child:LayoutBuilder(builder:(ctx,box){
                  final large=MediaQuery.textScalerOf(ctx).scale(16)>22;
                  final capacity=_desktop?((box.maxWidth+8)/(large?180:148)).floor().clamp(1,5).toInt():
                    (box.maxWidth<300||large?2:3);
                  final columns=math.min(members.length,capacity);
                  // Keep Windows' draggable scrollbar clear of the artwork menus.
                  final lane=_desktop?_WinSpace.panel:0.0;
                  final width=(box.maxWidth-lane-8*(columns-1))/columns;
                  final height=math.min(width*1.25,math.max(100.0,box.maxHeight));
                  final rows=(members.length/columns).ceil();
                  final pixels=(width*MediaQuery.devicePixelRatioOf(ctx)).ceil().clamp(1,480).toInt();
                  final grid=GridView.builder(
                    controller:_desktop?scroll:null,
                    key:const ValueKey('stack-folder-grid'),padding:EdgeInsetsDirectional.only(end:lane),
                    gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:columns,
                      mainAxisExtent:height,mainAxisSpacing:8,crossAxisSpacing:8),
                    itemCount:members.length,itemBuilder:(_,i)=>cell(ctx,members[i],pixels,i));
                  return SizedBox(height:math.min(box.maxHeight,rows*(height+8)-8),
                    child:_desktop?Focus(canRequestFocus:false,onKeyEvent:(_,event)=>navigate(event,columns,height),
                      child:grid):Scrollbar(child:grid));
                })),
              ])))))))));
  }

  Widget cell(BuildContext context,_RowData row,int pixels,int index){
    final id=_identity(row),count=widget.counts[row]!,name=row['name'] as String;
    final label=count>1?'$name · $count ${tr("Variations")}':name;
    void finish(String action){
      if(context.mounted&&ModalRoute.isCurrentOf(context)==true)Navigator.pop(context,(row,action));
    }
    final focus=_desktop?node(index):null;
    final tile=Material(color:Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius:_artworkRadius,clipBehavior:Clip.antiAlias,child:Stack(fit:StackFit.expand,children:[
        Semantics(button:true,label:label,child:InkWell(key:ValueKey('stack-item-$id'),
          focusNode:focus,autofocus:_desktop&&index==0,
          onTap:()=>finish('open'),child:ExcludeSemantics(child:widget.artwork(row,pixels)))),
        if(focus!=null)ListenableBuilder(listenable:focus,builder:(_,__)=>IgnorePointer(
          child:DecoratedBox(decoration:BoxDecoration(borderRadius:_artworkRadius,
            border:focus.hasFocus?Border.all(color:_accentInk,width:2):null)))),
        if(count>1)PositionedDirectional(start:6,top:6,child:IgnorePointer(child:ExcludeSemantics(
          child:Material(color:Colors.black87,borderRadius:BorderRadius.circular(8),
            child:Padding(padding:const EdgeInsets.all(4),child:Row(mainAxisSize:MainAxisSize.min,children:[
              const _StudioIcon(Icons.photo_library_outlined,color:Colors.white,size:16),
              Text(' $count',style:const TextStyle(color:Colors.white)),
            ])))))),
        PositionedDirectional(end:0,bottom:0,child:SizedBox.square(dimension:48,
          child:_PhotoActionMenu(key:ValueKey('stack-options-$id'),tooltip:'${tr("Actions")}: $name',
            enabled:true,conserveMotion:widget.conserveMotion,icon:_projectActionIcon(Icons.more_vert),
            items:const [('remove','Remove from stack'),('split','Unstack')],
            onSelected:(action,exit)async{
              await exit;
              finish(action);
            }))),
      ]));
    return _desktopActions(tile,{
      'Open':()=>finish('open'),
      'Remove from stack':()=>finish('remove'),
      'Unstack':()=>finish('split'),
    });
  }
}
