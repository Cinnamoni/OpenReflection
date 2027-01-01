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
      if(old.tab!=tab)expandedStacks.clear();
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
    if(tab==0)return studio.projectPreviews.image(row['row'],decodeWidth,enabled:true);
    final cache=studio.homeSavedCaches[tab-1];
    final name=row['id'] as String;
    return _SavedPhotoPreview(thumbnail:cache.thumbnail(name),decodeWidth:decodeWidth,
      initialBytes:cache.previews.readyBytes(name),retryKey:ValueKey('variation-retry-$name'),
      retry:(){cache.forgetThumbnail(name);setState((){});});
  }

  Future<void> change(List<_RowData> items,{bool split=false,bool removeOne=false})async{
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
    final expanded=group!=null&&expandedStacks.contains(group.first);
    void toggle()=>setState((){
      if(expanded)expandedStacks.remove(group.first);else expandedStacks.add(group!.first);
    });
    Future<void> open()async{
      if(!active)return;
      if(group!=null&&!expanded){toggle();return;}
      final choice=family==null?row:await chooseVariation(family);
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
          if(target!=null)await change([target,row]);
        }):
      PopupMenuButton<String>(enabled:widget.enabled&&!saving,tooltip:tr(expanded?'Collapse stack':'Expand stack'),
        padding:EdgeInsets.zero,icon:badge(expanded?Icons.expand_less:Icons.layers_outlined,'${group.length}'),
        onSelected:(value){
          if(!active)return;
          if(value=='toggle'){toggle();return;}
          change([row],split:value=='split',removeOne:value=='remove');
        },itemBuilder:(_)=>[
          PopupMenuItem(value:'toggle',child:Text(tr(expanded?'Collapse stack':'Expand stack'))),
          PopupMenuItem(value:'remove',child:Text(tr('Remove from stack'))),
          PopupMenuItem(value:'split',child:Text(tr('Unstack'))),
        ]));
    return DragTarget<_RowData>(onWillAcceptWithDetails:(d)=>accepts(d.data),
      onAcceptWithDetails:(d){if(accepts(d.data))change([row,d.data]);},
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
