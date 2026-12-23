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

/// One album picker for Home, individual Manage items and bulk selection.
Future<String?> _albumDialog(BuildContext context,Map tags,String title,{
  required String initial,required bool canRemove,
}) {
  final names=<String>{};
  for(final value in tags.values){
    final name=value is Map?value['album']:null;
    if(name is String&&name.trim().isNotEmpty)names.add(name);
  }
  final albums=names.toList()..sort((a,b)=>_projectSearchKey(a).compareTo(_projectSearchKey(b)));
  return showDialog<String>(context:context,builder:(_)=>_AlbumPicker(
    title:title,initial:initial,canRemove:canRemove,albums:albums));
}

class _AlbumPicker extends StatefulWidget{
  final String title,initial;
  final bool canRemove;
  final List<String> albums;
  const _AlbumPicker({required this.title,required this.initial,required this.canRemove,required this.albums});
  @override State<_AlbumPicker> createState()=>_AlbumPickerState();
}
class _AlbumPickerState extends State<_AlbumPicker>{
  late final controller=TextEditingController(text:widget.initial);
  bool typing=false;
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final name=controller.text.trim();
    final query=_ProjectSearchQuery(typing?name:'');
    final matches=widget.albums.where(query.matches).toList(growable:false);
    void choose(String album){
      FocusManager.instance.primaryFocus?.unfocus();
      setState((){controller.text=album;controller.selection=TextSelection.collapsed(offset:album.length);typing=false;});
    }
    return AlertDialog(scrollable:true,title:Text(widget.title),
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        TextFormField(controller:controller,autofocus:widget.albums.isEmpty,maxLength:48,
          decoration:InputDecoration(hintText:tr('Album name')),
          onChanged:(_)=>setState(()=>typing=true),
          onFieldSubmitted:(v){if(v.trim().isNotEmpty)Navigator.pop(context,v.trim());}),
        if(matches.isNotEmpty)...[
          const SizedBox(height:6),
          Text(tr('Existing albums'),style:Theme.of(context).textTheme.labelMedium),
          const SizedBox(height:4),
          // Bound the list instead of pushing the confirmation below the
          // screen. It scrolls independently when the library is large.
          SizedBox(height:math.min(144.0,matches.length*48.0),width:double.maxFinite,
            child:ListView.builder(key:const ValueKey('album-suggestions'),primary:false,
              padding:EdgeInsets.zero,itemCount:matches.length,itemBuilder:(_,i){
                final album=matches[i],selected=album==name;
                return SizedBox(height:48,child:Semantics(button:true,selected:selected,
                  label:album,onTap:()=>choose(album),child:Tooltip(message:album,excludeFromSemantics:true,
                    child:InkWell(key:ValueKey('album-choice-$album'),
                      excludeFromSemantics:true,onTap:()=>choose(album),child:ExcludeSemantics(child:Row(children:[
                        Icon(selected?Icons.check_circle_outline:Icons.folder_outlined,size:20),
                        const SizedBox(width:8),
                        Expanded(child:Text(album,maxLines:1,overflow:TextOverflow.ellipsis)),
                      ]))))));
              })),
        ],
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr('Cancel'))),
        if(widget.canRemove)TextButton(onPressed:()=>Navigator.pop(context,''),child:Text(tr('Remove from albums'))),
        FilledButton(onPressed:name.isEmpty?null:(){final value=controller.text.trim();if(value.isNotEmpty)Navigator.pop(context,value);},child:Text(tr('Save')))]);
  }
}

/// Home and Manage use the same metadata dialog and persistence path.
Future<bool> _editProjectMetadata(BuildContext context,Map tags,String id,String field)async{
  final initial=tags[id]?[field] as String? ?? '';
  final text=field=='album'?await _albumDialog(context,tags,tr('Set album'),
    initial:initial,canRemove:initial.isNotEmpty):await _nameDialog(context,tr('Rename project'),initial:initial);
  if(text==null||text==initial||!context.mounted)return false;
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
      child:const Padding(padding:EdgeInsets.all(5),child:Icon(Icons.favorite,color:Colors.white,size:14)))))),
]);

/// Compact, high-contrast control on artwork, with a separate 48dp touch target.
Widget _projectActionIcon(IconData icon)=>DecoratedBox(
  decoration:const BoxDecoration(color:Colors.black87,shape:BoxShape.circle),
  child:Padding(padding:const EdgeInsets.all(5),child:Icon(icon,size:18,color:Colors.white)));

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
class _ProjectPreviews{
  final cache=<String,Future<Uint8List?>>{};
  String keyFor(List row)=>'${row[0]}/${row[1]}/${row[4]}';
  Future<Uint8List?> load(List row){
    final key=keyFor(row);
    final cached=cache.remove(key);
    final result=cached??bridge.invokeMethod<Uint8List>('projectThumb',row[0]);
    cache[key]=result;
    while(cache.length>40){cache.remove(cache.keys.first);}
    return result;
  }
  Widget image(List row,int width,{required bool enabled}){
    Widget preview(Uint8List bytes)=>Image.memory(bytes,fit:BoxFit.contain,cacheWidth:width,
      excludeFromSemantics:true,errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.broken_image_outlined)));
    if(row.length>2&&row[2] is Uint8List)return preview(row[2]);
    if(row.length<5||row[4]==0)return const Center(child:Icon(Icons.photo_outlined));
    final key=keyFor(row);
    return StatefulBuilder(key:ValueKey(key),builder:(_,refresh)=>_SavedPhotoPreview(
      thumbnail:load(row),decodeWidth:width,retryKey:ValueKey('retry-project-thumbnail-${row[0]}'),
      retryAlignment:Alignment.topLeft,
      retry:enabled?()=>refresh((){cache.remove(key);}):null));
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
  /// Move the exact current selection in one metadata transaction.
  /// Nothing changes locally until the platform confirms the full map.
  Future<void> setSelectedAlbum()async{
    if(locked||marked.isEmpty)return;
    final selected=marked.toList(growable:false);
    setState(()=>savingMetadata=true);
    try{
      final albums=selected.map((id)=>info(id)['album'] as String? ?? '').toSet();
      final value=await _albumDialog(context,widget.tags,trFormat('Set album for selection ({count})',{'count':selected.length}),
        initial:albums.length==1?albums.single:'',canRemove:albums.any((a)=>a.isNotEmpty));
      if(value==null||!mounted)return;
      if(selected.every((id)=>(info(id)['album']??'')==value)){marked.clear();return;}
      final updated=Map.of(widget.tags);
      for(final id in selected){
        final fields=Map.of(info(id));
        if(value.isEmpty){fields.remove('album');}else{fields['album']=value;}
        if(fields.isEmpty){updated.remove(id);}else{updated[id]=fields;}
      }
      if(await bridge.invokeMethod<bool>('projectTags',jsonEncode(updated))!=true)
        throw StateError('Project metadata not saved');
      for(final id in selected){
        if(updated.containsKey(id)){widget.tags[id]=updated[id];}
        else{widget.tags.remove(id);}
      }
      marked.clear();
      if(mounted)clearMissingAlbum();
    }catch(_){if(mounted)notice(context,tr('Could not save project. Please try again.'));}
    finally{if(mounted)setState(()=>savingMetadata=false);}
  }
  // A mixed selection is add-only; the remove action appears only when
  // every selected project is already a favourite. Persist the complete
  // selection once without touching albums, titles or unselected projects.
  bool get allSelectedFavourites=>marked.isNotEmpty&&marked.every((id)=>info(id)['star']==true);
  Future<void> setSelectedFavourites()async{
    if(locked||marked.isEmpty)return;
    final selected=marked.toList(growable:false);
    final add=!allSelectedFavourites;
    setState(()=>savingMetadata=true);
    try{
      final updated=Map.of(widget.tags);
      for(final id in selected){
        final fields=Map.of(info(id));
        if(add){fields['star']=true;}else{fields.remove('star');}
        if(fields.isEmpty){updated.remove(id);}else{updated[id]=fields;}
      }
      if(await bridge.invokeMethod<bool>('projectTags',jsonEncode(updated))!=true)
        throw StateError('Project metadata not saved');
      for(final id in selected){
        if(updated.containsKey(id)){widget.tags[id]=updated[id];}
        else{widget.tags.remove(id);}
      }
      marked.clear();
    }catch(_){if(mounted)notice(context,tr('Could not save project. Please try again.'));}
    finally{if(mounted)setState(()=>savingMetadata=false);}
  }
  Future<void> remove()async{
    if(locked||marked.isEmpty)return;
    setState(()=>removing=true);
    try{
      final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:Text(trFormat('Delete {count} projects?',{'count':marked.length})),content:Text(tr('This removes saved edits and working copies. Gallery photos stay unchanged.')),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Delete')))]));
      if(yes!=true||!mounted)return;
      var deleted=false;
      for(final id in marked.toList()){
        try{
          if(await bridge.invokeMethod<bool>('removeProject',id)!=true)continue;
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
        tooltip:tr('Clear selection'),onPressed:locked?null:clearSelection,icon:const Icon(Icons.close_rounded)):null,
      title:selecting?Text(trFormat('{count} selected',{'count':marked.length}),
        key:const ValueKey('manage-selected-count'),maxLines:1,overflow:TextOverflow.ellipsis):
        Text('${tr('Projects')} · ${(total/1048576).toStringAsFixed(1)} MB'),
      actions:[if(selecting)...[
        // Filters are locked in selection mode, so this adds exactly the
        // currently listed scope (Recent, All, or the filtered results).
        // The separate Delete action still asks for the exact count.
        IconButton(key:const ValueKey('manage-select-listed'),
          tooltip:tr('Select all listed projects'),
          onPressed:locked||rows.every((row)=>marked.contains(row[0]))?null:
            ()=>setState(()=>marked.addAll(rows.map((row)=>row[0] as String))),
          icon:const Icon(Icons.select_all_rounded)),
        IconButton(tooltip:tr('Delete selected'),onPressed:locked?null:remove,icon:const Icon(Icons.delete_outline)),
        ]else if(rows.isNotEmpty)_LibraryBackToTop(key:const ValueKey('manage-back-to-top'),scroll:gridScroll,enabled:!locked)]),
      body:SafeArea(child:Column(children:[
        if(locked&&(ModalRoute.isCurrentOf(context)??true))const LinearProgressIndicator(minHeight:2),
        Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(
          controller:search,enabled:canFilter,
          decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr('Search photos and albums'),
            suffixIcon:search.text.isEmpty?null:IconButton(tooltip:tr('Clear search'),
              onPressed:canFilter?()=>changeFilter((){search.clear();query='';}):null,icon:const Icon(Icons.close))),
          onChanged:(s)=>changeFilter(()=>query=s.toLowerCase().trim()))),
        SizedBox(height:56,child:LayoutBuilder(builder:(ctx,box){
          final controls=<Widget>[
            Semantics(selected:favourites,child:IconButton(tooltip:tr('Favourites'),
              onPressed:canFilter?()=>changeFilter(()=>favourites=!favourites):null,
              icon:Icon(favourites?Icons.favorite:Icons.favorite_border,color:favourites?_accentInk:null))),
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
              if(selecting)...[
                TextButton.icon(key:const ValueKey('manage-set-selected-album'),
                  onPressed:locked?null:setSelectedAlbum,icon:const Icon(Icons.drive_file_move_outlined),
                  label:Text(tr('Set album'))),
                TextButton.icon(key:const ValueKey('manage-set-selected-favourites'),
                  onPressed:locked?null:setSelectedFavourites,
                  icon:Icon(allSelectedFavourites?Icons.favorite_border:Icons.favorite),
                  label:Text(tr(allSelectedFavourites?'Unfavourite':'Favourite'))),
              ],
              if(filtering)...[
                Text(tr('All projects'),key:const ValueKey('manage-filter-scope'),
                  style:Theme.of(context).textTheme.bodySmall),
                if(rows.isNotEmpty)
                  if(MediaQuery.sizeOf(context).width<340||MediaQuery.textScalerOf(context).scale(16)>20.8)
                    IconButton(key:const ValueKey('manage-clear-filters'),tooltip:tr('Clear filters'),
                      onPressed:canFilter?clearFilters:null,icon:const Icon(Icons.filter_alt_off_outlined))
                  else TextButton.icon(key:const ValueKey('manage-clear-filters'),
                    onPressed:canFilter?clearFilters:null,icon:const Icon(Icons.filter_alt_off_outlined,size:20),
                    label:Text(tr('Clear filters'))),
              ]else if(widget.rows.length>recentLimit)TextButton(
                key:const ValueKey('manage-projects-scope'),
                onPressed:canFilter?()=>changeFilter(()=>showAll=!showAll):null,
                child:Text(tr(showAll?'Recent projects':'View all'))),
            ]))),
        Expanded(child:rows.isEmpty?Center(child:SingleChildScrollView(
          padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[
            Icon(widget.rows.isEmpty?Icons.history_outlined:Icons.search_off_rounded,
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
              onPressed:canFilter?clearFilters:null,icon:const Icon(Icons.filter_alt_off_outlined),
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
                        child:ColoredBox(color:_interactive,child:_projectArtwork(widget.previews.image(row,decodeWidth,enabled:!locked),fields['star']==true)))),
                    Positioned(right:0,bottom:0,child:SizedBox.square(dimension:48,
                      child:selecting?IconButton(tooltip:tr(selected?'Deselect':'Select project'),onPressed:locked?null:select,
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
                            PopupMenuItem(value:'select',child:Text(tr('Select project'))),
                          ]))),
                  ]));
              });
          })),

      ]))));
  }
}
