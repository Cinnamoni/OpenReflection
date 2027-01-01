part of 'main.dart';

String _projectTitle(List row,Map tags)=>tags[row[0]]?['name']??
  '${tr('Photo')} ${DateTime.fromMillisecondsSinceEpoch(row[1]).toString().substring(0,16)}';

String _projectCount(int count)=>'$count ${tr(count==1?'project':'projects')}';

/// Search local titles/albums with the keyboard the user has available.
/// These are search aliases only: never change stored display names or
/// album membership. Preserve non-Latin letters and meaningful vowel signs.
const _projectAccentGroups=<String,String>{
  'a':'àáâãäåāăąǎǟǡǻȁȃȧạảấầẩẫậắằẳẵặ',
  'ae':'æǣǽ',
  'c':'çćĉċč',
  'd':'ďđð',
  'e':'èéêëēĕėęěȅȇẹẻẽếềểễệ',
  'g':'ĝğġģ',
  'h':'ĥħ',
  'i':'ìíîïĩīĭįıǐȉȋịỉ',
  'j':'ĵ',
  'k':'ķ',
  'l':'ĺļľł',
  'n':'ñńņň',
  'o':'òóôõöøōŏőǒǫǭǿȍȏȫȭȯȱọỏốồổỗộơớờởỡợ',
  'oe':'œ',
  'r':'ŕŗř',
  's':'śŝşšș',
  'ss':'ß',
  't':'ţťțŧ',
  'u':'ùúûüũūŭůűųǔǖǘǚǜȕȗụủưứừửữự',
  'w':'ŵẁẃẅ',
  'y':'ýÿŷỳỵỷỹ',
  'z':'źżž',
};
final _projectSearchAliases=<int,String>{
  for(final group in _projectAccentGroups.entries)
    for(final rune in group.value.runes)rune:group.key,
};
final _projectLatinCombining=RegExp(r'([a-z])[\u0300-\u036f]+');
final _projectArabicVowels=RegExp(r'[\u064b-\u0652\u0670]');
final _projectSearchSeparator=RegExp(r'[^\p{L}\p{M}\p{N}\p{S}]+',unicode:true);

String _projectSearchKey(String text){
  final folded=StringBuffer();
  for(final rune in text.toLowerCase().runes){
    final alias=_projectSearchAliases[rune];
    if(alias!=null){folded.write(alias);}else{folded.writeCharCode(rune);}
  }
  // Strip decomposed Latin accents and optional Arabic vocalization only.
  // Hindi matras, Japanese dakuten and other meaningful marks stay intact.
  return folded.toString()
    .replaceAllMapped(_projectLatinCombining,(m)=>m[1]!)
    .replaceAll(_projectArabicVowels,'')
    .replaceAll(_projectSearchSeparator,' ').trim();
}

class _ProjectSearchQuery {
  final String raw;
  final List<String> terms;
  _ProjectSearchQuery(this.raw):terms=_projectSearchKey(raw).split(' ')
    .where((s)=>s.isNotEmpty).toList(growable:false);
  bool matches(String label){
    if(raw.isEmpty)return true;
    // Punctuation-only input remains a literal search instead of matching
    // every row. Symbols such as emoji are retained in the normal key.
    if(terms.isEmpty)return label.toLowerCase().contains(raw);
    final key=_projectSearchKey(label);
    return terms.every(key.contains);
  }
}

/// The caller serialises changes while the platform writes the full tag map.
Future<void> _saveProjectField(Map tags,String id,String field,Object? value)async{
  final fields=Map.of(tags[id] as Map? ?? {});
  if(value==null||value==''){fields.remove(field);}else{fields[field]=value;}
  final updated=Map.of(tags);
  if(fields.isEmpty){updated.remove(id);}else{updated[id]=fields;}
  if(await bridge.invokeMethod<bool>('projectTags',jsonEncode(updated))!=true)
    throw StateError('Project metadata not saved');
  if(fields.isEmpty){tags.remove(id);}else{tags[id]=fields;}
}

/// Home and Manage use the same metadata dialog and persistence path.
Future<bool> _editProjectMetadata(BuildContext context,Map tags,String id,String field,{bool? conserveMotion})async{
  final text=await _nameDialog(context,tr(field=='name'?'Rename project':'Album name · blank to remove'),
    initial:tags[id]?[field] as String? ?? '',conserveMotion:conserveMotion,
    desktopLabel:tr(field=='name'?'Name':'Album'));
  if(text==null||!context.mounted)return false;
  await _saveProjectField(tags,id,field,text);
  return true;
}

String _projectArtworkLabel(String title,bool starred)=>
  starred?'$title, ${tr('Favourite project')}':title;

/// Keep favourite status legible without cropping the artwork or adding a
/// second touch target. The surrounding image button provides the label.
Widget _projectArtwork(Widget image,bool starred)=>Stack(fit:StackFit.expand,children:[
  image,
  if(starred)Positioned(top:6,right:6,child:ExcludeSemantics(child:IgnorePointer(
    child:DecoratedBox(decoration:BoxDecoration(color:Colors.black87,borderRadius:BorderRadius.circular(20)),
      child:const Padding(padding:EdgeInsets.all(5),child:_StudioIcon(Icons.favorite,color:Colors.white,size:14)))))),
]);

/// Compact, high-contrast control on artwork, with a separate 48dp touch target.
Widget _projectActionIcon(IconData icon,{Color foreground=Colors.white})=>DecoratedBox(
  decoration:const BoxDecoration(color:Colors.black87,shape:BoxShape.circle),
  child:Padding(padding:const EdgeInsets.all(5),child:_StudioIcon(icon,size:18,color:foreground)));

/// Captions stay off the artwork. Instead show the name and filing status
/// when the user opens the action menu for a particular working copy.
PopupMenuEntry<String> _projectMenuHeading(BuildContext context,String title,Map fields){
  final theme=Theme.of(context);
  final details=[
    if(fields['album'] is String&&(fields['album'] as String).isNotEmpty)
      '${tr('Album')}: ${fields['album']}',
    if(fields['star']==true)tr('Favourite project'),
  ];
  return PopupMenuItem<String>(enabled:false,
    child:Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Semantics(header:true,
      child:Column(key:const ValueKey('project-menu-heading'),
        crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          Text(title,maxLines:2,overflow:TextOverflow.ellipsis,style:theme.textTheme.titleSmall),
          if(details.isNotEmpty)...[
            const SizedBox(height:3),
            Text(details.join(' · '),maxLines:2,overflow:TextOverflow.ellipsis,
              style:theme.textTheme.bodySmall),
          ],
      ]))));
}

/// One lazy, bounded thumbnail cache shared by the Home and Manage views.
/// The index revision prevents old artwork surviving a saved project edit.
class _ProjectPreviewEntry{
  final Future<Uint8List?> future;
  Uint8List? ready;
  int? paintedWidth;
  bool settled=false;
  _ProjectPreviewEntry(this.future){
    // Keep the exact bytes already held by this bounded future. Rebuilding a
    // photo tile need not display a waiting frame for an already read proof.
    unawaited(future.then<void>((bytes){
      if(bytes!=null&&bytes.isNotEmpty)ready=bytes;
      settled=true;
    },onError:(Object _,StackTrace __){settled=true;}));
  }
}
class _ProjectPreviews{
  final queue=_ThumbnailQueue();
  final cache=<String,_ProjectPreviewEntry>{};
  _ProjectPreviewEntry _get(String key,String method,String id){
    final warm=queue.warm.remove(key)?.target;
    final entry=cache.remove(key)??(warm==null
      ? _ProjectPreviewEntry(bridge.invokeMethod<Uint8List>(method,id))
      : (_ProjectPreviewEntry(Future.value(warm))..ready=warm..settled=true));
    cache[key]=entry;
    while(cache.length>40){
      final oldest=cache.keys.first;
      queue.evicted(oldest,cache.remove(oldest)?.ready);
    }
    return entry;
  }
  void clear(){cache.clear();queue.warm.clear();}
  String keyFor(List row)=>'${row[0]}/${row[1]}/${row[4]}';
  // Older hosts have no switch and retain their original per-view defaults.
  bool? inkPreview;
  Widget browse(List row,int width,{required bool enabled,bool original=false}){
    final hasProof=(row.length>2&&row[2] is Uint8List)||(row.length>=5&&row[4]!=0);
    if((inkPreview??!original)&&hasProof)return image(row,width,enabled:enabled);
    return homeImage(row,width,enabled:enabled);
  }
  Widget homeImage(List row,int width,{required bool enabled}){
    final key='original/${row[0]}/${row[1]}';
    Future<Uint8List?> read()=>_get(key,'homeOriginal',row[0]).future;
    Widget fallback()=>image(row,width,enabled:enabled);
    // Only use a preview already available for this project. Starting a
    // second native request per tile would compete with original reads.
    Widget pending(){
      if(row.length>2&&row[2] is Uint8List)return fallback();
      if(row.length>=5&&cache[keyFor(row)]?.ready!=null)return fallback();
      return const Center(child:_StudioIcon(Icons.photo_outlined));
    }
    // FutureBuilder starts in waiting even for a completed future. Reuse
    // the warm fallback immediately when returning from the editor.
    return queue.tile(key,cached:cache.containsKey(key),read:read,paint:(request){
      final entry=cache[key];
      if(entry!=null&&entry.settled&&entry.ready==null)return fallback();
      // Native workers already bound the longest edge. A width-only decode
      // would enlarge tall originals and discard detail on wide displays.
      return FutureBuilder<Uint8List?>(key:ValueKey(key),future:request,
        initialData:entry?.ready,builder:(_,snapshot){
          final bytes=snapshot.data;
          if(bytes!=null&&bytes.isNotEmpty){
            return Image.memory(bytes,fit:BoxFit.contain,filterQuality:FilterQuality.medium,
              frameBuilder:_desktop?(_,child,frame,__)=>frame==null?pending():child:null,
              excludeFromSemantics:true,errorBuilder:(_,__,___)=>fallback());
          }
          if(snapshot.connectionState==ConnectionState.done)return fallback();
          return _desktop?pending():const SizedBox.expand();
        });
    });
  }
  Widget image(List row,int width,{required bool enabled}){
    Widget recover(Widget failure)=>_desktop?_DesktopThumbnailSource(row[0],width,failure,revision:row,
      key:ValueKey('source/${row[0]}/${row[1]}')):failure;
    Widget preview(Uint8List bytes)=>Image.memory(bytes,fit:BoxFit.contain,cacheWidth:width,
      excludeFromSemantics:true,errorBuilder:(_,__,___)=>recover(const Center(child:_StudioIcon(Icons.broken_image_outlined))));
    if(row.length>2&&row[2] is Uint8List)return preview(row[2]);
    if(row.length<5||row[4]==0)return recover(const Center(child:_StudioIcon(Icons.photo_outlined)));
    final key=keyFor(row);
    return StatefulBuilder(key:ValueKey(key),builder:(_,refresh){
      return queue.tile(key,cached:cache.containsKey(key),read:()=>_get(key,'projectThumb',row[0]).future,paint:(request){
        final entry=cache[key];
        return _SavedPhotoPreview(recoverySource:row[0],thumbnail:request,initialBytes:entry?.ready,decodeWidth:width,
          warmDecodeWidth:entry?.paintedWidth,onDecoded:(bytes,painted){
            final current=cache[key];
            if(current!=null&&identical(current.ready,bytes))current.paintedWidth=painted;
          },
          retryKey:ValueKey('retry-project-thumbnail-${row[0]}'),retryAlignment:Alignment.topLeft,
          retry:enabled?()=>refresh((){queue.warm.remove(key);cache.remove(key);}):null);
      });
    });
  }
}

class _ProjectsPage extends StatefulWidget{
  final List rows;
  final Map tags;
  final _ProjectPreviews previews;
  const _ProjectsPage(this.rows,this.tags,this.previews);
  @override State<_ProjectsPage> createState()=>_ProjectsPageState();
}
class _ProjectsPageState extends State<_ProjectsPage>{
  String query='',order='Recent';
  String? album;
  static const recentLimit=24;
  bool favourites=false,showAll=false,removing=false,savingMetadata=false;
  bool get locked=>removing||savingMetadata;
  final marked=<String>{};
  bool get selecting=>marked.isNotEmpty;
  bool get canFilter=>!locked&&!selecting;
  final search=TextEditingController();
  final filterScroll=ScrollController();
  final gridScroll=ScrollController(keepScrollOffset:false);
  final gridAnchor=_LibraryGridAnchor();
  List<String>? _visibleIds;
  void resetGrid(){
    gridAnchor.cancel();_visibleIds=null;
    if(gridScroll.hasClients)gridScroll.jumpTo(0);
  }
  // Metadata changes should not discard the album scope when other
  // projects still belong to it. If its last project leaves, reset.
  void clearMissingAlbum(){
    if(album!=null&&!widget.rows.any((row)=>info(row[0])['album']==album)){
      album=null;
      resetGrid();
    }
  }
  bool get filtering=>query.isNotEmpty||favourites||album!=null||order!='Recent';
  void changeFilter(VoidCallback update){
    if(!canFilter)return;
    final before=(query,order,album,favourites,showAll);
    setState(update);
    // A different query, order or scope is a new result set. Do not
    // keep the old deep scroll offset and hide the first relevant result.
    if(before!=(query,order,album,favourites,showAll))resetGrid();
  }
  void clearSelection(){if(!locked&&selecting)setState(marked.clear);}
  void toggleSelection(String id){
    if(locked)return;
    if(!selecting)FocusManager.instance.primaryFocus?.unfocus();
    setState((){if(!marked.remove(id))marked.add(id);});
  }
  void clearFilters(){
    if(!canFilter)return;
    FocusManager.instance.primaryFocus?.unfocus();
    changeFilter((){search.clear();query='';order='Recent';album=null;favourites=false;});
    // Restore the previously chosen Recent/All scope, not just the query.
    if(filterScroll.hasClients)filterScroll.jumpTo(0);
  }
  @override void dispose(){search.dispose();filterScroll.dispose();gridScroll.dispose();super.dispose();}
  Map info(String id)=>widget.tags[id] as Map? ?? const {};
  int bytes(List row)=>row.length>3?row[3] as int:0;
  Future<void> edit(String id,String key)async{
    if(locked||selecting)return;
    setState(()=>savingMetadata=true);
    try{
      if(key=='star'){
        await _saveProjectField(widget.tags,id,'star',info(id)['star']==true?null:true);
      }else if(await _editProjectMetadata(context,widget.tags,id,key)&&key=='album'){
        clearMissingAlbum();
      }
    }catch(_){if(mounted)notice(context,tr('Could not save project. Please try again.'));}
    finally{if(mounted)setState(()=>savingMetadata=false);}
  }
  Future<void> remove()async{
    if(locked||marked.isEmpty)return;
    setState(()=>removing=true);
    try{
      final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:Text(trFormat('Delete {count} projects?',{'count':marked.length})),content:Text(tr(marked.any((id)=>info(id)['star']==true)?
          'This includes favourite projects. Saved images remain available.':'This removes saved edits and working copies. Gallery photos stay unchanged.')),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Delete')))]));
      if(yes!=true||!mounted)return;
      var deleted=false;
      final tokens=<String>[];
      for(final id in marked.toList()){
        try{
          final removed=await bridge.invokeMethod<Object>('removeProject',id);
          if(removed!=true&&removed is! String)continue;
          if(removed is String)tokens.add(removed);
          widget.rows.removeWhere((row)=>row[0]==id);widget.tags.remove(id);marked.remove(id);
          deleted=true;
        }catch(_){/* Keep unsuccessful removals selected so they can be retried. */}
      }
      if(deleted){
        clearMissingAlbum();
        try{
          if(await bridge.invokeMethod('projectTags',jsonEncode(widget.tags))==false)
            throw StateError('Could not update project labels');
        }catch(_){if(mounted)notice(context,tr('Projects removed, but their labels could not be updated.'));}
      }
      if(mounted&&tokens.isNotEmpty)_undoLibraryRemoval(context,tokens,()async{
        final projects=await bridge.invokeMethod<List>('projects',true);
        final catalog=await bridge.invokeMethod<Map>('catalog');
        if(!mounted||projects==null||catalog==null)return;
        setState((){
          widget.rows..clear()..addAll(projects);
          widget.tags..clear()..addAll(jsonDecode(catalog['projectTags']));
        });
      });
      if(marked.isNotEmpty&&mounted)notice(context,tr('Could not delete some projects. Please try again.'));
    }finally{if(mounted)setState(()=>removing=false);}
  }
  @override Widget build(BuildContext context){
    final albums=<String>{};
    int total=0;
    final rows=<List>[];
    for(final row in widget.rows){
      total+=bytes(row);
    }
    final recent=List<List>.from(widget.rows)..sort((a,b)=>(b[1] as int).compareTo(a[1] as int));
    // Discover albums across the entire library. Search and filters must
    // never hide older projects merely because they are outside Recent.
    for(final row in recent){
      final fields=info(row[0]);
      if(fields['album'] is String)albums.add(fields['album'] as String);
    }
    final searchQuery=_ProjectSearchQuery(query);
    for(final row in showAll||filtering?recent:recent.take(recentLimit)){
      final fields=info(row[0]);
      if(favourites&&fields['star']!=true||album!=null&&fields['album']!=album)continue;
      if(!searchQuery.matches('${_projectTitle(row,widget.tags)} ${fields["album"]??""}'))continue;
      rows.add(row);
    }
    if(order=='Name')rows.sort((a,b)=>_projectTitle(a,widget.tags).compareTo(_projectTitle(b,widget.tags)));
    if(order=='Size')rows.sort((a,b)=>bytes(b).compareTo(bytes(a)));
    // Metadata saves, favourite toggles and deletion can reorder the
    // filtered grid. Retain the first visible identity, not its old index.
    final visibleIds=rows.map((row)=>row[0] as String).toList(growable:false);
    if(_visibleIds!=null)gridAnchor.remap(gridScroll,_visibleIds!,visibleIds);
    _visibleIds=visibleIds;
    return PopScope(canPop:!locked&&!selecting,onPopInvokedWithResult:(didPop,_){
      if(!didPop)clearSelection();
    },child:Scaffold(appBar:AppBar(
      leading:selecting?IconButton(key:const ValueKey('manage-clear-selection'),
        tooltip:tr('Clear selection'),onPressed:locked?null:clearSelection,icon:const _StudioIcon(Icons.close_rounded)):null,
      title:selecting?Text(trFormat('{count} selected',{'count':marked.length}),
        key:const ValueKey('manage-selected-count')):
        Text('${tr('Projects')} · ${(total/1048576).toStringAsFixed(1)} MB'),
      actions:[if(selecting)IconButton(tooltip:tr('Delete selected'),onPressed:locked?null:remove,icon:const _StudioIcon(Icons.delete_outline))
        else IconButton(tooltip:tr('Manage library'),icon:const _StudioIcon(Icons.dashboard_customize_outlined),
          onPressed:locked?null:()=>Navigator.pop(context,'library')),
        if(!selecting&&rows.isNotEmpty)_LibraryBackToTop(key:const ValueKey('manage-back-to-top'),scroll:gridScroll,enabled:!locked)]),
      body:SafeArea(child:Column(children:[
        if(locked&&(ModalRoute.isCurrentOf(context)??true))const LinearProgressIndicator(minHeight:2),
        Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(
          controller:search,enabled:canFilter,
          decoration:InputDecoration(prefixIcon:const _StudioIcon(Icons.search),hintText:tr('Search photos and albums'),
            suffixIcon:search.text.isEmpty?null:IconButton(tooltip:tr('Clear search'),
              onPressed:canFilter?()=>changeFilter((){search.clear();query='';}):null,icon:const _StudioIcon(Icons.close))),
          onChanged:(s)=>changeFilter(()=>query=s.toLowerCase().trim()))),
        SizedBox(height:56,child:LayoutBuilder(builder:(ctx,box){
          final controls=<Widget>[
            Semantics(selected:favourites,child:IconButton(tooltip:tr('Favourites'),
              onPressed:canFilter?()=>changeFilter(()=>favourites=!favourites):null,
              icon:_StudioIcon(favourites?Icons.favorite:Icons.favorite_border,color:favourites?_accentInk:null))),
            DropdownButton<String>(value:order,items:[for(final k in ['Recent','Name','Size'])DropdownMenuItem(value:k,child:Text(tr(k)))],
              onChanged:canFilter?(s)=>changeFilter(()=>order=s??'Recent'):null),
            const SizedBox(width:12),
          ];
          // User-named albums may be much wider than the viewport.
          // Keep the entire chip tappable, preserving the full name in
          // semantics and on long press rather than hiding adjacent filters.
          final chipWidth=math.min(230.0,box.maxWidth*.60);
          final chips=<Widget>[for(final a in albums)Padding(padding:const EdgeInsetsDirectional.only(end:6),
            child:ConstrainedBox(constraints:BoxConstraints(maxWidth:chipWidth),
              child:Tooltip(message:a,excludeFromSemantics:true,
                child:FilterChip(selected:a==album,
                  label:Text(a,maxLines:1,overflow:TextOverflow.ellipsis),
                  onSelected:canFilter?(v)=>changeFilter(()=>album=v?a:null):null))))];
          // On typical phone sizes keep the two core controls in view while
          // albums scroll. At larger text sizes allow all controls to scroll.
          final scrollAll=box.maxWidth<340||MediaQuery.textScalerOf(ctx).scale(16)>20.8;
          if(scrollAll)return ListView(controller:filterScroll,scrollDirection:Axis.horizontal,
            children:[...controls,...chips]);
          return Row(children:[...controls,
            Expanded(child:ListView(controller:filterScroll,scrollDirection:Axis.horizontal,children:chips))]);
        })),
        Padding(padding:const EdgeInsets.fromLTRB(16,3,16,10),
          child:Align(alignment:Alignment.centerLeft,child:Wrap(
            spacing:8,crossAxisAlignment:WrapCrossAlignment.center,children:[
              Text(rows.length==widget.rows.length?_projectCount(rows.length):
                '${rows.length} / ${_projectCount(widget.rows.length)}',
                style:Theme.of(context).textTheme.bodySmall),
              if(filtering)...[
                Text(tr('All projects'),key:const ValueKey('manage-filter-scope'),
                  style:Theme.of(context).textTheme.bodySmall),
                if(rows.isNotEmpty)
                  if(MediaQuery.sizeOf(context).width<340||MediaQuery.textScalerOf(context).scale(16)>20.8)
                    IconButton(key:const ValueKey('manage-clear-filters'),tooltip:tr('Clear filters'),
                      onPressed:canFilter?clearFilters:null,icon:const _StudioIcon(Icons.filter_alt_off_outlined))
                  else TextButton.icon(key:const ValueKey('manage-clear-filters'),
                    onPressed:canFilter?clearFilters:null,icon:const _StudioIcon(Icons.filter_alt_off_outlined,size:20),
                    label:Text(tr('Clear filters'))),
              ]else if(widget.rows.length>recentLimit)TextButton(
                key:const ValueKey('manage-projects-scope'),
                onPressed:canFilter?()=>changeFilter(()=>showAll=!showAll):null,
                child:Text(tr(showAll?'Recent projects':'View all'))),
            ]))),
        Expanded(child:rows.isEmpty?Center(child:SingleChildScrollView(
          padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[
            _StudioIcon(widget.rows.isEmpty?Icons.history_outlined:Icons.search_off_rounded,
              size:34,color:Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height:12),
            Text(tr(widget.rows.isEmpty?'No recent projects':'No matching projects'),
              style:Theme.of(context).textTheme.titleMedium,textAlign:TextAlign.center),
            const SizedBox(height:6),
            Text(tr(widget.rows.isEmpty?'New projects appear here after editing.':'Try another search or clear filters.'),
              style:Theme.of(context).textTheme.bodySmall,textAlign:TextAlign.center),
            const SizedBox(height:12),
            if(widget.rows.isEmpty)TextButton(onPressed:locked?null:()=>Navigator.pop(context),
              child:Text(tr('Back to Home')))
            else FilledButton.icon(key:const ValueKey('manage-clear-filters'),
              onPressed:canFilter?clearFilters:null,icon:const _StudioIcon(Icons.filter_alt_off_outlined),
              label:Text(tr('Clear filters'))),
          ]))):
          LayoutBuilder(builder:(ctx,box){
            final scale=MediaQuery.textScalerOf(context).scale(16)/16;
            final width=math.max(1.0,box.maxWidth-32);
            const gap=8.0;
            // Preserve the requested four columns in normal phone layouts;
            // give touch targets extra room at large text sizes.
            final minimum=math.max(64.0,64*scale);
            final columns=math.max(1,math.min(4,((width+gap)/(minimum+gap)).floor()));
            final tileWidth=(width-gap*(columns-1))/columns;
            final decodeWidth=(tileWidth*MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1,360).toInt();
            final rowHeight=math.max(100.0,tileWidth*4/3);
            gridAnchor.layout(gridScroll,columns,rowHeight+gap);
            return GridView.builder(key:const ValueKey('manage-project-grid'),controller:gridScroll,
              padding:const EdgeInsets.fromLTRB(16,0,16,16),
              gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:columns,
                crossAxisSpacing:gap,mainAxisSpacing:gap,mainAxisExtent:rowHeight),
              itemCount:rows.length,itemBuilder:(_,i){
                final row=rows[i];final String id=row[0];final fields=info(id);
                final selected=marked.contains(id);
                void select()=>toggleSelection(id);
                void open(){if(locked)return;if(marked.isNotEmpty){select();}else{Navigator.pop(context,id);}}
                return Material(key:ValueKey('manage-project-$id'),color:surface,
                  shape:RoundedRectangleBorder(borderRadius:_panelRadius,
                    side:BorderSide(color:selected?_accentInk:_hairline,width:selected?2:1)),
                  clipBehavior:Clip.antiAlias,
                  child:Stack(fit:StackFit.expand,children:[
                    Semantics(selected:selected,button:true,enabled:!locked,explicitChildNodes:true,
                      label:_projectArtworkLabel(_projectTitle(row,widget.tags),fields['star']==true),
                      onTap:locked?null:open,onLongPress:locked?null:select,
                      child:InkWell(excludeFromSemantics:true,onTap:locked?null:open,onLongPress:locked?null:select,
                        child:ColoredBox(color:_interactive,child:_projectArtwork(widget.previews.browse(row,decodeWidth,enabled:!locked),fields['star']==true)))),
                    Positioned(right:0,bottom:0,child:SizedBox.square(dimension:48,
                      child:selecting?IconButton(tooltip:tr(selected?'Deselect':'Select for deletion'),onPressed:locked?null:select,
                        icon:_projectActionIcon(selected?Icons.check_circle:Icons.radio_button_unchecked)):
                        PopupMenuButton<String>(tooltip:tr('Project options'),enabled:!locked,
                          icon:_projectActionIcon(Icons.more_vert),
                          onSelected:(s)async{
                            if(s=='select'){select();return;}
                            await edit(id,s);
                          },itemBuilder:(ctx)=>[
                            _projectMenuHeading(ctx,_projectTitle(row,widget.tags),fields),
                            const PopupMenuDivider(),
                            PopupMenuItem(value:'name',child:Text(tr('Rename'))),
                            PopupMenuItem(value:'album',child:Text(tr('Set album'))),
                            PopupMenuItem(value:'star',child:Text(tr(fields['star']==true?'Unfavourite':'Favourite'))),
                            PopupMenuItem(value:'select',child:Text(tr('Select for deletion'))),
                          ]))),
                  ]));
              });
          })),

      ]))));
  }
}
