// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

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
        if(showFavourite)IconButton(tooltip:tr('Favourite'),icon:const Icon(Icons.favorite_border),onPressed:favourite),
        if(showDelete)IconButton(tooltip:tr(trash?'Restore':'Delete selected'),
          icon:Icon(trash?Icons.restore:Icons.delete_outline),onPressed:delete),
        Expanded(child:FilledButton(onPressed:actions,child:Text(tr('Actions')))),
      ])))));

// Deleted records deliberately show a collection and title, not artwork.
// The Help illustration uses the same label as the real recovery grid.
Widget _libraryDeletedLabel(Object? kind,Object? name)=>Center(child:Padding(padding:const EdgeInsets.all(6),
  child:Text('${tr(switch(kind){"project"=>"Projects","sent"=>"Sent",_=>"Favourites"})}\n$name',
    textAlign:TextAlign.center,maxLines:4,overflow:TextOverflow.ellipsis)));


List<Map<String,dynamic>> libraryRecords(List projects,Map index){
  final tags=index['tags'] as Map;
  final rows=<_RowData>[],byId=<String,_RowData>{};
  for(final p in projects){
    final id=p[0] as String;
    final row=<String,dynamic>{...?tags[id] as Map?,'id':id,'project':id,'date':p[1],
      'name':_projectTitle(p,tags),'kind':'project','size':p.length>3?p[3]:0,'row':p,'count':0};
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
  Future<bool> libraryManager({String? select,bool legacyFallback=false})async{
    if(picking||busy||catalog.isEmpty||openingLibrary)return true;
    openingLibrary=true;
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
      final id=await openPage<String>(context,_LibraryManager(this,homeShelf,select,initialIndex:initialIndex),conserveMotion:motionConserve);
      if(!mounted)return true;
      setState(()=>savedShelfVersion++);
      if(id!=null){
        await resumeProject(id);
        if(!mounted||editing)return true;
      }
      await load();
      if(mounted)await refreshProjects();
      return true;
    }finally{openingLibrary=false;}
  }
}

class _LibraryManager extends StatefulWidget{
  final _StudioState studio;
  final int start;
  final String? select;
  final String? initialIndex;
  const _LibraryManager(this.studio,this.start,this.select,{this.initialIndex});
  @override State<_LibraryManager> createState()=>_LibraryManagerState();
}

class _LibraryManagerState extends State<_LibraryManager>{
  late int tab=widget.start;
  final selected=<String>{};
  final search=TextEditingController();
  _SavedThumbnailCache get thumbnails=>studio.libraryPhotoPreviews;
  bool selectionMode=false;
  bool favouriteGallery=false,direct=false,immersive=false,galleryRoom=false;
  bool get full=>immersive&&showingGallery;
  String? galleryFocusedId;
  static const gridPadding=12.0,gridGap=8.0;
  bool get showingGallery=>tab==1&&favouriteGallery&&!selectionMode&&selected.isEmpty;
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
    setState(()=>favouriteGallery=!favouriteGallery);
    rememberBrowse(persist:true);
    if(!favouriteGallery)restoreGalleryGrid();
  }
  // Home may preselect an artwork outside the saved collection filter.
  // Reveal the collection for that selection only; never edit its browse
  // preferences just to make the requested artwork actionable.
  bool temporarySelectionScope=false;
  void endSelection(){selected.clear();selectionMode=false;temporarySelectionScope=false;}
  final anchors=List.generate(4,(_)=>_LibraryGridAnchor());
  final visibleIds=<int,List<String>>{};
  String thumbnailKey(Map r)=>r['hash'] is String?"raster/${r['hash']}":_identity(r);
  Future<Uint8List?> photoThumbnail(Map r)=>thumbnails.load(r['id'],r['kind']=='favorite',identity:thumbnailKey(r));
  final scrolls=List.generate(4,(_)=>ScrollController(keepScrollOffset:false));
  final filters=<String,String>{};
  String order='Recent';
  List<_RowData> rows=[],trash=[];
  final offsets=<int,double>{};
  late int previousTab=widget.start;
  void switchTab(int next){
    if(next==tab)return;
    if(next==3)previousTab=tab;
    if(scrolls[tab].hasClients)offsets[tab]=scrolls[tab].offset;
    setState((){
      rememberBrowse();endSelection();search.clear();
      tab=next;restoreBrowse();
    });
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||next!=tab||!scrolls[next].hasClients)return;
      final c=scrolls[next];
      c.jumpTo((offsets[next]??0.0).clamp(0.0,c.position.maxScrollExtent).toDouble());
    });
  }
  Map tags={};
  bool busy=true,openingActions=false,pinning=false,loaded=false;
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
  @override void initState(){super.initState();restoreBrowse();reload(first:true);}
  void rememberBrowse({bool persist=false}){
    if(tab==3)return;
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
      if(sort is String&&orders.contains(sort))studio.libraryOrders[i]=sort;
      final saved=value['filters'];
      if(saved is Map)studio.libraryFilters[i]={
        for(final e in saved.entries)
          if(e.key is String&&e.value is String&&const ['Favourites','Sent','Profile','Color','Dither','Frame','Album'].contains(e.key))
            e.key as String:e.value as String
      };
    }
    restoreBrowse();
  }
  void restoreBrowse(){
    order=studio.libraryOrders[tab]??'Recent';
    filters..clear()..addAll(studio.libraryFilters[tab]??const {});
  }
  void resetGrid(){
    anchors[tab].cancel();visibleIds.remove(tab);offsets[tab]=0;
    if(scrolls[tab].hasClients)scrolls[tab].jumpTo(0);
  }
  @override void dispose(){
    rememberBrowse(persist:loaded&&favouriteGallery);search.dispose();
    for(final c in scrolls)c.dispose();
    super.dispose();
  }
  Future<void> reload({bool first=false})async{
    try{
      final data=jsonDecode((first?widget.initialIndex:null)??(await bridge.invokeMethod<String>('libraryIndex'))!) as Map;
      final projects=(await bridge.invokeMethod<List>('projects',true))!;
      if(!mounted)return;
      if(first)readBrowse(data);
      rows=libraryRecords(projects,data);
      tags=data['tags'];
      // Persisted recipe filters must not produce false empty results.
      if(studio.libraryFilters.values.any((f)=>f.keys.any((k)=>const ['Profile','Color','Dither'].contains(k)))){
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
    final id=await showModalBottomSheet<int>(context:context,showDragHandle:true,
      builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,children:[
        ListTile(title:Text(tr('Prepare favourites')),subtitle:Text(tr('Keep each project’s framing and save new images to Favourites.'))),
        for(int i=1;i<profiles.length;i++)if(profiles[i]!='')ListTile(title:Text(optionName('Profile',profiles[i],studio.proEdit)),
          onTap:()=>Navigator.pop(ctx,i))
      ])));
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
  void clear(){search.clear();filters.clear();endSelection();order='Recent';rememberBrowse(persist:true);resetGrid();}
  String keyOf(Map r)=>tab==3?r['token']:_identity(r);
  void toggle(Map r)=>setState((){
    selectionMode=true;FocusManager.instance.primaryFocus?.unfocus();
    if(!selected.remove(keyOf(r)))selected.add(keyOf(r));
    if(selected.isEmpty)endSelection();
  });
  bool belongs(Map r)=>switch(tab){
    0=>r['kind']=='project',
    1=>r['kind']=='favorite'||r['kind']=='project'&&r['star']==true&&r['pinned']!=true,
    2=>r['kind']=='sent',
    _=>true
  };
  Map<String,String> labels(Map r){
    final edit=r['edit']??r['summary'];
    final values=<String,String>{};
    if(edit is Map){
      for(final k in ['Profile','Color','Dither']){
        final key=k=='Dither'&&values['Profile']=='Manga'?'Mono':k;
        final names=studio.catalog[key],i=edit[k];
        if(names is List&&i is int&&i>=0&&i<names.length)values[k]=optionName(k,names[i],true);
      }
    }
    if(r['frame']!=null)values['Frame']=r['frame'];
    if(r['album']!=null&&r['album']!='')values['Album']=r['album'];
    return values;
  }
  List<_RowData> visible(){
    final query=_ProjectSearchQuery(search.text.toLowerCase().trim());
    final list=(tab==3?trash:rows).where((r){
      if(!belongs(r))return false;
      final fields=labels(r);
      if(!query.matches([r['name'],...fields.values,_dateLabel(r['date'])].join(' ')))return false;
      return temporarySelectionScope||filters.entries.every((e)=>switch(e.key){
        'Favourites'=>r['star']==true,
        'Sent'=>((r['count']??0)>0)==(e.value=='Sent'),
        _=>fields[e.key]==e.value
      });
    }).toList();
    final field=switch(order){'Size'=>'size','Most sent'=>'count','Recently sent'=>'sent','Date created'=>'created',_=>'date'};
    list.sort((a,b){
      if(order=='Name')return (a['name'] as String).compareTo(b['name']);
      if(order=='Oldest first'){
        final cmp=(a['date'] as num).compareTo(b['date'] as num);
        return cmp!=0?cmp:keyOf(a).compareTo(keyOf(b));
      }
      final cmp=((b[field]??0) as num).compareTo(a[field]??0);
      return cmp!=0?cmp:keyOf(a).compareTo(keyOf(b));
    });
    return list;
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
    // Only fetch recipe fields when filtering the project collection.
    if(tab!=2&&rows.any((r)=>belongs(r)&&r['kind']=='project'&&r['summary']==null)){
      setState(()=>busy=true);
      try{
        await loadSummaries();
      }catch(e){if(mounted)notice(context,e);}
      finally{if(mounted)setState(()=>busy=false);}
      if(!mounted)return;
    }
    final options=<String,Set<String>>{'Favourites':{'Favourites'},'Sent':{'Sent','Never sent'}};
    for(final row in rows.where(belongs)){
      for(final e in labels(row).entries)(options[e.key]??=<String>{}).add(e.value);
    }
    await showModalBottomSheet<void>(context:context,showDragHandle:true,isScrollControlled:true,
      builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>SafeArea(child:FractionallySizedBox(heightFactor:.72,
        child:ListView(padding:const EdgeInsets.symmetric(horizontal:20),children:[
          // At large text or in a long translation, allow the clear
          // action to take its own line rather than crowding out the title.
          Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,
            spacing:8,runSpacing:4,children:[
              Text(tr('Sort and filter'),style:Theme.of(ctx).textTheme.titleLarge),
              TextButton(onPressed:(){setState(clear);Navigator.pop(ctx);},child:Text(tr('Clear filters')))]),
          Wrap(spacing:6,children:[for(final k in ['Recent','Oldest first','Name','Size',if(tab==0)'Date created','Recently sent','Most sent'])
            ChoiceChip(label:Text(tr(k)),selected:order==k,onSelected:(_){setState(()=>order=k);update((){});})]),
          for(final entry in options.entries)...[
            const Divider(),Text(tr(entry.key)),
            Wrap(spacing:6,children:[for(final v in entry.value)
              FilterChip(label:Text(entry.key=='Album'?v:tr(v)),selected:filters[entry.key]==v,
                onSelected:(yes){setState((){if(yes){filters[entry.key]=v;}else{filters.remove(entry.key);}});update((){});})])],
          FilledButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Done')))
        ])))));
    if(mounted){rememberBrowse(persist:true);resetGrid();}
  }
  Future<_RowData> prepare(_RowData r)async{
    if(r['kind']=='project'&&r['edit']==null){
      final raw=await bridge.invokeMethod<String>('libraryEdit',r['id']);
      r['edit']=restoreEdit(jsonDecode(raw!) as Map,studio.defaults,studio.catalog);
    }
    return {'id':r['id'],'kind':r['kind'],'edit':r['edit'],
      'details':jsonEncode({for(final k in ['project','edit','album'])if(r[k]!=null)k:r[k]})};
  }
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
  Future<void> profile(_RowData r)async{
    await prepare(r);
    final settings=await bridge.invokeMethod<Map>('settings');
    if(mounted&&r['edit']!=null&&await saveLook(context,jsonDecode(settings!['presets']),Map<String,num>.from(r['edit']),title:'Save as Profile')&&mounted)
      notice(context,tr('Profile saved'));
  }
  Future<bool> confirm(String title,String body)async=>await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
    title:Text(tr(title)),content:Text(tr(body)),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
      FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Delete')))]))==true;
  Future<void> remove(List<_RowData> list,{bool unpin=false})async{
    final permanent=tab==3;
    if(!permanent&&tab==1)unpin=true;
    final protected=list.any((r)=>r['star']==true&&r['kind']=='project');
    if(!unpin&&!await confirm(permanent?'Delete permanently?':'Move to Recently deleted?',
      permanent?'This cannot be undone.':protected?'This includes favourite projects. Saved images remain available.':
      'You can restore these items for seven days.'))return;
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
        final rating=await showModalBottomSheet<String>(context:context,showDragHandle:true,
          builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,children:[
            for(final label in frameRatings)ListTile(title:Text(tr(label)),onTap:()=>Navigator.pop(ctx,label))
          ])));
        if(!mounted||rating==null)return;
        final saved=await bridge.invokeMethod<bool>('frameFeedback',{'name':r['id'],'frame':r['frame'],'rating':rating});
        if(mounted)notice(context,tr(saved==true?'Saved':'Could not save preferences'));
        return;
      case 'Rename':await _editProjectMetadata(context,tags,r['project'],'name');return;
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
        final name=await _nameDialog(context,tr('Album name · blank to remove'),initial:r['album']??'');
        if(name==null)return;
        for(final row in list){
          if(row['kind']=='project'){await _saveProjectField(tags,row['id'],'album',name);}
          else{await bridge.invokeMethod('libraryAlbum',{'name':row['id'],'stars':row['kind']=='favorite','album':name});}
        }
        return;
      case 'Export PNG':case 'Export ZIP':
        await bridge.invokeMethod('libraryExport',[for(final row in list)await prepare(row)]);return;
      case 'Compare':
        final images=<Uint8List>[];
        for(final row in list){
          images.add((await bridge.invokeMethod<Uint8List>('libraryProof',await prepare(row)))!);
          if(!mounted)return;
        }
        await actionExit;
        if(!currentLibrary)return;
        final choice=await openPage<(int,String)>(context,_CompareSaved(images,list,labels),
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
    try{await _showActions(list);}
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
    final edit=r['kind']=='project'||r['linked']==true;
    final choices=<String,IconData>{
      if(tab==3)'Restore':Icons.restore
      else ...{
        if(!one&&tab==0)'Prepare favourites':Icons.collections_outlined,
        if(one)'Send':Icons.send_outlined,
        if(one&&studio.learnAuto&&tab==2&&const ['skipper','ringlet'].contains(r['frame']))
          'Rate frame result':Icons.rate_review_outlined,
        if(one&&edit)'Edit':Icons.edit_outlined,
        if(one)'Preview':Icons.fullscreen,
        if(one&&edit)'Rename':Icons.drive_file_rename_outline,
        if(list.length>=2&&list.length<=4)'Compare':Icons.compare_outlined,
        if(list.any((x)=>x['star']!=true))'Favourite':Icons.favorite_border,
        if(list.any((x)=>x['star']==true))'Unfavourite':Icons.heart_broken_outlined,
        if(one&&r['edit']!=null)'Save as Profile':Icons.bookmark_add_outlined,
        'Set album':Icons.folder_outlined,
        if(one&&edit)'Duplicate':Icons.copy,
        if(one)'Export PNG':Icons.download_outlined else 'Export ZIP':Icons.archive_outlined,
      },
      if(tab!=1)'Delete':Icons.delete_outline
    };
    ModalRoute<dynamic>? actionRoute;
    final choice=await showModalBottomSheet<String>(context:context,showDragHandle:true,isScrollControlled:true,
      sheetAnimationStyle:studio.motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
      builder:(ctx){
        actionRoute=ModalRoute.of(ctx);
        return SafeArea(child:ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.78),
        child:ListView(shrinkWrap:true,padding:const EdgeInsets.fromLTRB(14,0,14,12),children:[
          ListTile(title:Text(one?r['name']:trFormat('{count} selected',{'count':list.length})),
            leading:one&&tab!=3?SizedBox(width:48,height:56,child:r['kind']=='project'
              ?studio.projectPreviews.image(r['row'],140,enabled:true)
              :StatefulBuilder(builder:(_,refresh){
                  final key=thumbnailKey(r);
                  return _SavedPhotoPreview(thumbnail:photoThumbnail(r),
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
    if(choice!=null&&mounted){
      if(choice=='Edit'){Navigator.pop(context,r['project']);return;}
      if(choice=='Prepare favourites'){await actionRoute?.completed;if(mounted)await batchProfile(list);return;}
      if(choice=='Favourite'){queueFavorites(list);return;}
      await run(()=>perform(choice,list,actionExit:actionRoute?.completed));
    }
  }
  Widget tile(_RowData r,int decodeWidth,{VoidCallback? focusGallery,bool gallerySide=false,
      PageController? galleryMotion,int? galleryIndex,bool museumFrame=false}){
    final id=keyOf(r),checked=selected.contains(id);
    final pending=pinQueue.containsKey(pinKey(r)),star=isPinned(r);
    Widget artwork;
    if(tab==3){
      artwork=_libraryDeletedLabel(r['kind'],r['name']);
    }else if(r['kind']=='project'){
      artwork=studio.projectPreviews.image(r['row'],decodeWidth,enabled:true);
    }else{
      final hash=thumbnailKey(r);
      artwork=_SavedPhotoPreview(thumbnail:photoThumbnail(r),decodeWidth:decodeWidth,retryKey:ValueKey(id),
        retry:()=>setState(()=>thumbnails.remove(hash)));
    }
    double galleryDistance()=>galleryMotion!=null&&galleryIndex!=null&&
      galleryMotion.hasClients&&galleryMotion.position.hasContentDimensions?
      ((galleryMotion.page??galleryIndex.toDouble())-galleryIndex).abs():
      gallerySide?1:0;
    bool galleryCentred()=>galleryDistance()<.01;
    Widget galleryChrome(Widget button){
      if(galleryMotion==null||galleryIndex==null)return button;
      // Keep both action badges with the focused artwork, not the
      // page-change threshold. Neither can be tapped at the handoff.
      return AnimatedBuilder(animation:galleryMotion,child:button,builder:(_,child){
        final page=galleryMotion.hasClients&&galleryMotion.position.hasContentDimensions?
          galleryMotion.page??galleryIndex.toDouble():galleryIndex.toDouble();
        final visibility=Curves.easeInOut.transform((1-2*(page-galleryIndex).abs()).clamp(0.0,1.0));
        return ExcludeSemantics(excluding:visibility<.5,child:IgnorePointer(
          ignoring:visibility<.5,child:Opacity(opacity:visibility,child:child)));
      });
    }
    Widget favouriteButton()=>galleryChrome(IconButton(
      tooltip:tr(pending?'Saving…':star?'Unfavourite':'Favourite'),
      icon:_LibraryFavouriteMark(pending:pending,starred:star,animate:!studio.motionConserve),
      onPressed:pending||confirmedPins.contains(pinKey(r))||pinning&&star?null:
        star?()=>run(()=>perform('Unfavourite',[r])):()=>queueFavorites([r])));
    return Material(key:ValueKey('record-$id'),color:museumFrame&&!highContrast?const Color(0xfff2ebdd):surface,
      borderRadius:BorderRadius.circular(museumFrame?2:12),
      clipBehavior:Clip.antiAlias,child:InkWell(onLongPress:pinning||(gallerySide&&galleryMotion==null)?null:(){
          if(galleryMotion!=null&&!galleryCentred())return;
          final wasGallery=showingGallery;
          toggle(r);
          if(wasGallery)restoreGalleryGrid();
        },
        onTap:pinning?null:(){
          if(focusGallery!=null&&(galleryMotion==null||!galleryCentred())){
            focusGallery();return;
          }
          if(selectionMode){toggle(r);return;}
          if(tab==3||(!direct&&!full)){actions([r]);return;}
          if(tab==0){Navigator.pop(context,r['project']);return;}
          run(()=>preview(r));
        },
        child:Stack(fit:StackFit.expand,children:[
          if(galleryMotion!=null)AnimatedBuilder(animation:galleryMotion,child:artwork,builder:(_,child)=>
            Semantics(label:r['name'],selected:galleryCentred(),child:child))
          else Semantics(label:r['name'],selected:checked||showingGallery&&!gallerySide,child:artwork),
          if(checked)ColoredBox(color:_accentInk.withOpacity(.4),child:const Center(child:Icon(Icons.check_circle,color:Colors.white))),
          if(tab!=3&&r['kind']=='project'&&(r['count']??0)>0)
            const Positioned(bottom:5,left:5,child:IgnorePointer(child:Icon(Icons.check_circle,color:Colors.white,size:18))),
          if(tab!=3&&!selectionMode&&(!gallerySide||galleryMotion!=null)&&(direct||full))
            Positioned(right:0,bottom:0,child:galleryChrome(IconButton(tooltip:tr('Project options'),
              icon:_projectActionIcon(Icons.more_horiz),onPressed:()=>actions([r])))),
          if(tab!=3&&!selectionMode&&(!gallerySide||galleryMotion!=null))Positioned(right:0,top:0,child:favouriteButton())
        ])));
  }
  @override Widget build(BuildContext context){
    final list=visible(),picks=list.where((r)=>selected.contains(keyOf(r))).toList();
    final picking=selectionMode||picks.isNotEmpty;
    final ids=list.map(keyOf).toList();
    if(visibleIds[tab]!=null)anchors[tab].remap(scrolls[tab],visibleIds[tab]!,ids);
    visibleIds[tab]=ids;
    return PopScope(canPop:!full&&!busy&&!pinning&&!picking,onPopInvokedWithResult:(popped,_){
      if(!popped&&!busy&&!pinning){if(full){setState(()=>immersive=false);}else{setState(endSelection);}}
    },child:Scaffold(appBar:full?null:AppBar(
      leading:picking?IconButton(icon:const Icon(Icons.close),tooltip:tr('Clear selection'),onPressed:()=>setState(endSelection)):null,
      title:Text(picking?trFormat('{count} selected',{'count':picks.length}):
        pinning?'${tr("Library")} · ${tr("Saving…")}':tr(tab==3?'Recently deleted':'Library'),maxLines:1,overflow:TextOverflow.ellipsis),
      actions:[
        if(pinning&&pinQueue.length>1)TextButton(onPressed:()=>setState((){
          final active=pinQueue.keys.first;pinQueue.removeWhere((k,_)=>k!=active);
        }),child:Text('${tr("Cancel")} (${pinQueue.length-1})')),
        if(picking)IconButton(tooltip:tr('Select all'),icon:const Icon(Icons.select_all),
          onPressed:()=>setState(()=>selected.addAll(list.map(keyOf))))
        else if(tab!=3)...[
          if(showingGallery)IconButton(tooltip:tr('Full screen'),icon:const Icon(Icons.fullscreen),onPressed:list.isEmpty?null:(){FocusManager.instance.primaryFocus?.unfocus();setState(()=>immersive=true);}),
          if(!showingGallery)_LibraryBackToTop(scroll:scrolls[tab],enabled:!busy&&!pinning),
          IconButton(tooltip:tr('Select projects'),icon:const Icon(Icons.checklist),
            onPressed:busy||pinning||list.isEmpty?null:(){
              final wasGallery=showingGallery;
              setState((){FocusManager.instance.primaryFocus?.unfocus();selectionMode=true;});
              if(wasGallery)restoreGalleryGrid();
            }),
          PopupMenuButton<String>(tooltip:tr('Project options'),enabled:!busy&&!pinning,
            onSelected:(value)async{
              if(value=='direct'){setState(()=>direct=!direct);rememberBrowse(persist:true);return;}
              if(value=='trash'){switchTab(3);return;}
              await run(()async{
                final sizes=await bridge.invokeMethod<Map>('libraryStorage');
                if(!mounted)return;
                final settings=await _showLibraryStorage(context,sizes??{},showSettings:true);
                if(settings==true&&mounted)await openPage(context,Workspace(null,null,
                  catalog:studio.catalog,initialCategory:'library',storageOnly:true));
              });
            },
            itemBuilder:(_)=>[
              CheckedPopupMenuItem(value:'direct',checked:direct,child:Text(tr('Open on tap'))),
              PopupMenuItem(value:'storage',child:Text(tr('Storage'))),
              PopupMenuItem(value:'trash',child:Text(tr('Recently deleted'))),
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
        final wide=showingGallery&&box.maxWidth>=560&&box.maxWidth>box.maxHeight*1.4;
        final searchField=TextField(controller:search,enabled:!picking,
              decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr('Search photos and albums'),
                suffixIcon:(temporarySelectionScope||filters.isEmpty)&&search.text.isEmpty?null:IconButton(tooltip:tr('Clear filters'),icon:const Icon(Icons.clear),onPressed:picking?null:()=>setState(clear))),
              onChanged:(_)=>setState(resetGrid));
        final searchActions=<Widget>[
            IconButton(icon:const Icon(Icons.tune),tooltip:tr('Sort and filter'),onPressed:picking||pinning?null:filter),
            if(tab==1&&!picking)IconButton(
              key:const ValueKey('library-favourites-gallery-toggle'),
              tooltip:tr(favouriteGallery?'Grid view':'Gallery view'),
              icon:Icon(favouriteGallery?Icons.grid_view_outlined:Icons.view_carousel_outlined),
              onPressed:pinning?null:toggleGallery)
        ];
        final header=Column(mainAxisSize:MainAxisSize.min,children:[
          // A permanent progress gutter cannot shift the first row of
          // artwork when metadata or a native action is requested.
          SizedBox(height:4,child:busy&&(ModalRoute.isCurrentOf(context)??true)?
            const LinearProgressIndicator():null),
          if(tab!=3)...[
            Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:_HomeLibraryTabs(
              selected:tab,enabled:!picking,animate:!studio.motionConserve,onSelected:switchTab,allProjects:true)),
            Padding(padding:const EdgeInsets.all(12),child:wide?
              Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                searchField,Row(mainAxisAlignment:MainAxisAlignment.end,children:searchActions),
              ]):Row(children:[Expanded(child:searchField),...searchActions]))
          ]else ListTile(title:Text(tr('You can restore these items for seven days.')),
            leading:IconButton(icon:const Icon(Icons.photo_library_outlined),onPressed:()=>switchTab(previousTab))),
          if(tab==2&&studio.hardware=='other')Text(tr(_otherSentOnly),key:const ValueKey('library-direct-sent-only')),
          // The collection count and sort remain useful context while
          // the app bar identifies the selection. Retain their footprint
          // through any refresh of an already loaded collection.
          if(loaded||!busy)Padding(padding:const EdgeInsets.symmetric(horizontal:16),
            child:SizedBox(width:double.infinity,child:_libraryBrowseSummary(context,
              tab==0?_projectCount(list.length):'${list.length} ${tr(list.length==1?'photo':'photos')}',
              order,showSort:tab!=3))),
          if(failure!=null)TextButton(onPressed:()=>run(()async{}),child:Text(tr('Could not load photos')+' · '+tr('Retry'))),
        ]);
        final content=list.isEmpty?Center(child:Text(busy?'':tr(
          search.text.isNotEmpty||filters.isNotEmpty?'No matching projects':
          tab==0?'No recent projects':tab==1?'No favourites yet':tab==2?'No sent photos yet':'Recently deleted'))):
          showingGallery?(galleryRoom?_MuseumGallery(
            ids:ids,focusedId:galleryFocusedId,animate:!studio.motionConserve,
            onFocus:(id)=>galleryFocusedId=id,onCoverFlow:()=>setState(()=>galleryRoom=false),
            artwork:(i,decodeWidth,active,focus)=>tile(list[i],decodeWidth,
              gallerySide:!active,focusGallery:active?null:focus,museumFrame:true)):
          _FavouriteGallery(
            ids:ids,focusedId:galleryFocusedId,animate:!studio.motionConserve,
            onFocus:(id)=>galleryFocusedId=id,onRoom:()=>setState(()=>galleryRoom=true),
            artwork:(i,decodeWidth,active,focus,motion)=>tile(list[i],decodeWidth,
              gallerySide:!active,focusGallery:active&&motion==null?null:focus,galleryMotion:motion,galleryIndex:i))):
          LayoutBuilder(builder:(ctx,box){
            const gap=gridGap;
            final width=math.max(1.0,box.maxWidth-gridPadding*2);
            final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
            final columns=math.max(1,math.min(4,((width+gap)/(math.max(64.0,64*scale)+gap)).floor()));
            final tileWidth=(width-gap*(columns-1))/columns;
            final decodeWidth=(tileWidth*MediaQuery.devicePixelRatioOf(ctx)).ceil().clamp(1,360).toInt();
            final height=math.max(100.0,tileWidth*4/3);
            anchors[tab].layout(scrolls[tab],columns,height+gap);
            return GridView.builder(key:ValueKey(tab),controller:scrolls[tab],padding:const EdgeInsets.all(gridPadding),
              gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:columns,
                crossAxisSpacing:gap,mainAxisSpacing:gap,mainAxisExtent:height),
              itemCount:list.length,itemBuilder:(_,i)=>tile(list[i],decodeWidth));
          });
        if(full){
          return Column(children:[
            Row(children:[
              IconButton(tooltip:tr('Close'),icon:const Icon(Icons.fullscreen_exit),onPressed:()=>setState(()=>immersive=false)),
              const Spacer(),
              TextButton.icon(icon:const Icon(Icons.send_outlined),label:Text(tr('Send')),
                onPressed:list.isEmpty||pinning?null:(){
                  final target=ids.indexOf(galleryFocusedId??'');
                  if(target>=0)run(()=>send(list[target]));
                }),
            ]),
            Expanded(child:content),
          ]);
        }
        return Flex(direction:wide?Axis.horizontal:Axis.vertical,
          crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          if(wide)SizedBox(width:math.min(260.0,box.maxWidth*.4),
            child:DecoratedBox(decoration:BoxDecoration(
              border:BorderDirectional(end:BorderSide(color:_hairline))),
              child:SingleChildScrollView(child:header)))
          else header,
          Expanded(child:content),
        ]);
      })))));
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

/// A lazy, snapping perspective browser over the same stable record IDs
/// as the grid. Only the transforms repaint while a gesture is in flight.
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
  static const fraction=.64;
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
  bool get motion=>widget.animate&&_decorativeMotionEnabled(context);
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
    if(index!=next)setState(()=>index=next);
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
      // Limit the stage on wide/landscape displays so neighbours remain
      // visible even when the portrait artwork is constrained by height.
      final stageWidth=math.min(box.maxWidth,math.max(1.0,(box.maxHeight-48)*2.1));
      return Column(key:const ValueKey('library-favourites-gallery'),children:[
        Expanded(child:Center(child:SizedBox(width:stageWidth,child:Listener(onPointerDown:(_)=>releaseArrowIntent(),child:NotificationListener<ScrollEndNotification>(onNotification:(notification){
          if(notification.depth==0&&animate)commitFocus();
          return false;
        },child:PageView.builder(
          key:const ValueKey('favourites-gallery-pages'),controller:pages,itemCount:widget.ids.length,
          physics:animate?const _CoverFlowPhysics():null,
          onPageChanged:(next){
            if(remapping||next<0||next>=widget.ids.length)return;
            nearest=next;
            // Crossing a midpoint must not invalidate the moving sliver.
            // The live page drives both cards and their action chrome;
            // only the settled selection needs a gallery rebuild.
            if(!animate)setState(()=>index=next);
            widget.onFocus(widget.ids[next]);
          },
          findChildIndexCallback:(key){
            if(key is! ValueKey<String>)return null;
            final i=widget.ids.indexOf(key.value);
            return i<0?null:i;
          },
          itemBuilder:(_,i)=>LayoutBuilder(key:ValueKey(widget.ids[i]),builder:(ctx,card){
            final width=math.max(1.0,math.min(card.maxWidth-12,(card.maxHeight-12)*.75));
            final height=width*4/3;
            final decodeWidth=(width*MediaQuery.devicePixelRatioOf(ctx)).ceil().clamp(1,360).toInt();
            return Center(child:AnimatedBuilder(animation:pages,
              child:SizedBox(width:width,height:height,child:RepaintBoundary(
                child:widget.artwork(i,decodeWidth,i==index,()=>focus(i),animate?pages:null))),
              builder:(_,child){
                // Reduced motion and power saving stop the interpolated
                // transition, not the gallery's spatial composition.
                final page=animate&&pages.hasClients&&pages.position.hasContentDimensions?
                  pages.page??index.toDouble():index.toDouble();
                final delta=(i-page).clamp(-1.0,1.0).toDouble();
                final distance=delta.abs();
                // Flat tangents at both endpoints: the centre does not
                // abruptly tip away, and a side cover unfolds continuously
                // into the full-size image. Both input paths use live page.
                final depth=distance*distance*(3-2*distance);
                final side=delta.sign*(rtl?-1:1);
                final perspective=.70/width;
                final retreat=width*.20*depth;
                // Perspective scales with artwork size and the side cards
                // recede along Z rather than simply shrinking in 2D.
                final matrix=Matrix4.identity();
                if(depth>0){
                  matrix..setEntry(3,2,perspective)
                    ..setEntry(2,3,retreat)
                    ..setEntry(3,3,1+perspective*retreat)
                    ..rotateY(-side*depth*.96);
                }
                // Bring only the distant neighbours inward. The two
                // exchanging covers retain a small gap at mid-swipe rather
                // than meeting as an open book or obscuring each other.
                final nearEdge=((distance-.6)/.4).clamp(0.0,1.0).toDouble();
                final inset=nearEdge*nearEdge*(3-2*nearEdge);
                return Transform.translate(offset:Offset(-side*width*.23*inset,width*.032*depth),
                  child:Transform(key:ValueKey('favourites-gallery-transform-${widget.ids[i]}'),
                    alignment:Alignment.center,transform:matrix,
                    child:DecoratedBox(decoration:BoxDecoration(
                      borderRadius:BorderRadius.circular(12),
                      boxShadow:animate&&!highContrast?[BoxShadow(
                        color:Colors.black.withOpacity(.16-.09*depth),
                        blurRadius:10,offset:const Offset(0,4))]:null),
                      child:DecoratedBox(position:DecorationPosition.foreground,
                        decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),
                          gradient:!animate||highContrast||depth==0?null:LinearGradient(
                            begin:Alignment(-side,-1),end:Alignment(side,1),
                            colors:[Colors.white.withOpacity(.19*depth),Colors.transparent,
                              Colors.black.withOpacity(.24*depth)])),
                        child:child))));
              }));
          }))))))),

        if(box.maxHeight>=48)SizedBox(height:48,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton(tooltip:tr('Gallery room'),onPressed:widget.onRoom??(){},
            icon:const Icon(Icons.museum_outlined)),
          IconButton(tooltip:tr('Previous photo'),onPressed:(destination??index)==0?null:()=>step(-1),
            icon:Icon(rtl?Icons.chevron_right:Icons.chevron_left)),
          Flexible(child:Semantics(liveRegion:true,child:Text(trFormat('{current} of {total}',{'current':index+1,'total':widget.ids.length}),
            key:const ValueKey('favourites-gallery-position'),textAlign:TextAlign.center,
            style:Theme.of(context).textTheme.labelLarge))),
          IconButton(tooltip:tr('Next photo'),onPressed:(destination??index)==widget.ids.length-1?null:()=>step(1),
            icon:Icon(rtl?Icons.chevron_left:Icons.chevron_right))
        ]))
      ]);
    });
  }
}


/// The room is a continuous museum wall, not another carousel. Each lazy
/// column contains two or three framed prints; only the visible wall and
/// its immediate neighbours request thumbnails.
class _MuseumGallery extends StatefulWidget{
  final List<String> ids;
  final String? focusedId;
  final bool animate;
  final ValueChanged<String> onFocus;
  final VoidCallback onCoverFlow;
  final Widget Function(int index,int decodeWidth,bool active,VoidCallback focus) artwork;
  const _MuseumGallery({required this.ids,required this.focusedId,required this.animate,
    required this.onFocus,required this.onCoverFlow,required this.artwork});
  @override State<_MuseumGallery> createState()=>_MuseumGalleryState();
}
class _MuseumGalleryState extends State<_MuseumGallery>{
  late int index;
  ScrollController? wall;
  int rows=1,ticket=0;
  double stride=1,viewport=1,margin=12;
  bool revealing=false;
  bool get motion=>widget.animate&&_decorativeMotionEnabled(context);
  @override void initState(){
    super.initState();
    index=math.max(0,widget.ids.indexOf(widget.focusedId??''));
    widget.onFocus(widget.ids[index]);
  }
  @override void didUpdateWidget(covariant _MuseumGallery oldWidget){
    super.didUpdateWidget(oldWidget);
    if(listEquals(oldWidget.ids,widget.ids))return;
    final id=oldWidget.ids[index.clamp(0,oldWidget.ids.length-1).toInt()];
    final found=widget.ids.indexOf(id);
    index=found>=0?found:index.clamp(0,widget.ids.length-1).toInt();
    widget.onFocus(widget.ids[index]);
    alignAfterLayout();
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(!motion&&revealing)alignAfterLayout();
  }
  @override void dispose(){ticket++;wall?.dispose();super.dispose();}
  double get maximum=>math.max(0.0,((widget.ids.length+rows-1)~/rows)*stride+2*margin-viewport);
  double offsetFor(int position)=>((position~/rows+.5)*stride+margin-viewport/2).clamp(0.0,maximum);
  void alignAfterLayout(){
    final token=++ticket;
    revealing=true;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||token!=ticket)return;
      final c=wall;
      if(c!=null&&c.hasClients)c.jumpTo(offsetFor(index).clamp(0.0,c.position.maxScrollExtent));
      revealing=false;
    });
  }
  void select(int target){
    if(target<0||target>=widget.ids.length)return;
    if(index!=target){setState(()=>index=target);widget.onFocus(widget.ids[target]);}
    final c=wall;
    if(c==null||!c.hasClients)return;
    final next=offsetFor(target).clamp(0.0,c.position.maxScrollExtent);
    final token=++ticket;
    revealing=true;
    if(!motion||(next-c.offset).abs()<.5){
      c.jumpTo(next);revealing=false;return;
    }
    unawaited(c.animateTo(next,duration:const Duration(milliseconds:360),
      curve:const _CoverFlowArrival()).whenComplete((){
        if(mounted&&token==ticket)revealing=false;
      }));
  }
  void releaseReveal(){ticket++;revealing=false;}
  void followWall(){
    final c=wall;
    if(revealing||c==null||!c.hasClients||!c.position.hasContentDimensions)return;
    final start=c.offset,end=start+viewport;
    final centre=(index~/rows+.5)*stride+margin;
    // Browsing the wall must not change a still-visible print. When it
    // leaves the viewport, the nearest visible column keeps the same row.
    if(centre>=start&&centre<=end)return;
    final column=((start+viewport/2-margin)/stride-.5).round().clamp(0,(widget.ids.length-1)~/rows);
    final next=(column*rows+index%rows).clamp(0,widget.ids.length-1).toInt();
    if(index!=next){setState(()=>index=next);widget.onFocus(widget.ids[index]);}
  }
  @override Widget build(BuildContext context){
    final animate=motion,rtl=Directionality.of(context)==TextDirection.rtl;
    final theme=Theme.of(context).colorScheme;
    return LayoutBuilder(builder:(ctx,box){
      return Column(key:const ValueKey('library-favourites-gallery'),children:[
        Expanded(child:LayoutBuilder(builder:(ctx,stage){
          // A compact portrait viewport shows two rows, with three on
          // taller screens. A short landscape window keeps each print
          // usable rather than squeezing tiny action targets into rows.
          final height=math.max(1.0,stage.maxHeight-30);
          final nextRows=math.min(widget.ids.length,height>=570?3:height>=246?2:1);
          final baseMargin=stage.maxWidth<360?10.0:16.0;
          final gap=height>=246?14.0:8.0;
          final mat=stage.maxWidth<360?5.0:7.0;
          final cellHeight=math.max(1.0,(height-gap*(nextRows-1)-16)/nextRows);
          final width=math.max(1.0,math.min((stage.maxWidth-baseMargin*2)/2.35,
            (cellHeight-2*mat-6)*.75));
          final nextStride=width+2*mat+6+gap;
          final count=(widget.ids.length+nextRows-1)~/nextRows;
          final nextMargin=math.max(baseMargin,(stage.maxWidth-count*nextStride)/2);
          final layoutChanged=nextRows!=rows||(nextStride-stride).abs()>.01||
            (stage.maxWidth-viewport).abs()>.01||(nextMargin-margin).abs()>.01;
          rows=nextRows;stride=nextStride;viewport=stage.maxWidth;margin=nextMargin;
          if(wall==null){
            wall=ScrollController(initialScrollOffset:offsetFor(index),keepScrollOffset:false);
          }else if(layoutChanged){alignAfterLayout();}
          final c=wall!;
          final wallColors=highContrast?[theme.surface,theme.surface,theme.surface]:
            _light?const [Color(0xffded8ce),Color(0xfff7f2e9),Color(0xffd6c9ba)]:
              const [Color(0xff29262a),Color(0xff4a4540),Color(0xff2b2827)];
          return ClipRect(child:DecoratedBox(
            key:const ValueKey('museum-gallery-wall'),
            decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
              colors:wallColors,stops:const [0,.26,1])),
            child:Column(children:[
              Expanded(child:Listener(onPointerDown:(_)=>releaseReveal(),
                child:NotificationListener<ScrollEndNotification>(onNotification:(notice){
                  if(notice.depth==0)followWall();return false;
                },child:ListView.builder(
                  key:const ValueKey('museum-gallery-prints'),controller:c,scrollDirection:Axis.horizontal,
                  padding:EdgeInsets.symmetric(horizontal:margin),itemExtent:stride,itemCount:count,
                  cacheExtent:stride,addAutomaticKeepAlives:false,
                  itemBuilder:(_,column){
                    final child=Padding(padding:EdgeInsets.symmetric(horizontal:gap/2,vertical:8),
                      child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
                        for(int row=0;row<rows;row++)...[
                          if(row!=0)SizedBox(height:gap),
                          if(column*rows+row<widget.ids.length)
                            _museumPrint(column*rows+row,width,mat,animate,theme)
                          else SizedBox(height:width*4/3+2*mat+6),
                        ],
                      ]));
                    if(!animate||highContrast)return child;
                    return AnimatedBuilder(animation:c,child:child,builder:(_,art){
                      final offset=c.hasClients&&c.position.hasContentDimensions?c.offset:offsetFor(index);
                      final delta=((margin+(column+.5)*stride-offset-viewport/2)/(viewport/2))
                        .clamp(-1.0,1.0).toDouble();
                      // A slight change of perspective as a print moves
                      // along the wall gives depth without tipping away
                      // or scaling the art out of reach.
                      return Transform(alignment:Alignment.center,
                        transform:Matrix4.identity()..setEntry(3,2,.001)..rotateY(-delta*(rtl?-1:1)*.10),
                        child:art);
                    });
                  },
                )))),
              // Skirting and a narrow floor give the wall a room-like
              // horizon without using precious artwork space.
              Container(height:4,color:highContrast?theme.outline:wallColors.last),
              Container(height:26,decoration:BoxDecoration(
                gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
                  colors:highContrast?[theme.surface,theme.surface]:
                    _light?const [Color(0xff9e8876),Color(0xffc1a892)]:
                      const [Color(0xff211c1a),Color(0xff55463a)]))),
            ])));
        })),
        if(box.maxHeight>=48)SizedBox(height:48,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton(tooltip:tr('Cover Flow'),isSelected:true,onPressed:widget.onCoverFlow,
            icon:const Icon(Icons.view_carousel_outlined)),
          IconButton(tooltip:tr('Previous photo'),onPressed:index==0?null:()=>select(index-1),
            icon:Icon(rtl?Icons.chevron_right:Icons.chevron_left)),
          Flexible(child:Semantics(liveRegion:true,child:Text(trFormat('{current} of {total}',{'current':index+1,'total':widget.ids.length}),
            key:const ValueKey('favourites-gallery-position'),textAlign:TextAlign.center,
            style:Theme.of(context).textTheme.labelLarge))),
          IconButton(tooltip:tr('Next photo'),onPressed:index==widget.ids.length-1?null:()=>select(index+1),
            icon:Icon(rtl?Icons.chevron_left:Icons.chevron_right)),
        ]))
      ]);
    });
  }
  Widget _museumPrint(int i,double width,double mat,bool animate,ColorScheme theme){
    final active=i==index;
    final frame=highContrast?theme.outline:const Color(0xff302a26);
    return RepaintBoundary(key:ValueKey('museum-print-${widget.ids[i]}'),
      child:AnimatedContainer(duration:animate?const Duration(milliseconds:180):Duration.zero,
        width:width+2*mat+6,height:width*4/3+2*mat+6,
        padding:EdgeInsets.all(mat+3),
        decoration:BoxDecoration(
          color:highContrast?theme.surface:const Color(0xfff2ebdd),
          borderRadius:BorderRadius.circular(3),
          border:Border.all(width:3,color:active?theme.primary:frame),
          boxShadow:highContrast?null:const [BoxShadow(color:Color(0x55000000),blurRadius:9,offset:Offset(3,6))]),
        child:widget.artwork(i,(width*MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1,360).toInt(),
          active,()=>select(i))));
  }
}

/// A proof is read on demand, not during thumbnail browsing. Keep editing
/// and transfer as explicit actions so opening a proof cannot send a photo.
Widget _libraryProofReset(VoidCallback reset)=>IconButton(
  tooltip:tr('Reset zoom'),onPressed:reset,icon:const Icon(Icons.fit_screen_outlined));

Widget _libraryProofActions({required bool editable,required VoidCallback edit,required VoidCallback send})=>
  Padding(padding:const EdgeInsets.all(12),child:Wrap(alignment:WrapAlignment.center,spacing:12,runSpacing:8,children:[
    if(editable)OutlinedButton.icon(onPressed:edit,icon:const Icon(Icons.edit_outlined),label:Text(tr('Edit'))),
    FilledButton.icon(onPressed:send,icon:const Icon(Icons.send_outlined),label:Text(tr('Send'))),
  ]));

class _LibraryPreview extends StatefulWidget{
  final Uint8List bytes;
  final String name,details;
  final bool editable,conserveMotion;
  const _LibraryPreview(this.bytes,this.name,{required this.editable,required this.details,this.conserveMotion=false});
  @override State<_LibraryPreview> createState()=>_LibraryPreviewState();
}

class _LibraryPreviewState extends State<_LibraryPreview> with SingleTickerProviderStateMixin{
  var transform=TransformationController();
  final detailsScroll=ScrollController();
  final imageKey=GlobalKey();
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
  @override void dispose(){resetMotion.dispose();transform.dispose();detailsScroll.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.name,maxLines:1,overflow:TextOverflow.ellipsis),actions:[
      _libraryProofReset(resetZoom),
    ]),
    body:SafeArea(child:LayoutBuilder(builder:(ctx,space){
      final wide=space.maxWidth>=520&&space.maxWidth>space.maxHeight*1.5;
      final details=Scrollbar(controller:detailsScroll,thumbVisibility:true,
        child:SingleChildScrollView(key:const ValueKey('library-preview-details'),controller:detailsScroll,
          primary:false,padding:const EdgeInsets.all(12),
          child:Text(widget.details,textAlign:TextAlign.center)));
      final actions=_libraryProofActions(editable:widget.editable,edit:()=>Navigator.pop(context,'Edit'),
        send:()=>Navigator.pop(context,'Send'));
      // Keep artwork and transfer actions visible, even when the complete
      // saved recipe or album wraps across many lines at enlarged text.
      return Flex(direction:wide?Axis.horizontal:Axis.vertical,children:[
        Expanded(child:GestureDetector(onDoubleTap:(){
          stopReset();
          if(!transform.value.isIdentity()){resetZoom();return;}
          final size=imageKey.currentContext?.size;
          if(size!=null)transform.value=Matrix4.identity()..translate(-size.width,-size.height)..scale(3.0);
        },child:Listener(onPointerDown:(_)=>stopReset(),child:InteractiveViewer(
          key:ObjectKey(transform),transformationController:transform,
          maxScale:10,child:Center(child:Image.memory(widget.bytes,key:imageKey,
            fit:BoxFit.contain,filterQuality:FilterQuality.low)))))),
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
  const _LibraryDifferenceRow(this.field,this.values,this.selected,{super.key});
  @override Widget build(BuildContext context){
    final label=tr(field),style=Theme.of(context).textTheme;
    return Padding(padding:const EdgeInsets.only(bottom:10),child:Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Padding(padding:const EdgeInsets.only(bottom:6),child:Text(label,style:style.titleSmall)),
        LayoutBuilder(builder:(ctx,box){
          // Wide normal text can show all four cells; at larger text or narrow
          // side panels preserve room for each complete value and its letter.
          const space=6.0;
          final letterWidth=_editorOneLineWidth(ctx,const ['A','B','C','D'],style.labelLarge!);
          final wordWidth=_editorOneLineWidth(ctx,values.expand((v)=>v.split(RegExp(r'\s+'))),style.bodyMedium!);
          final minimum=math.max(math.max(84.0,MediaQuery.textScalerOf(ctx).scale(15)*3.6),
            letterWidth+wordWidth+19);
          // Prefer complete columns in pairs. Long album/profile names get
          // wider cells rather than being broken into a letter per line.
          final columns=[values.length,if(values.length>2)2,1].firstWhere(
            (n)=>(box.maxWidth-space*(n-1))/n>=minimum,orElse:()=>1);
          final width=(box.maxWidth-space*(columns-1))/columns;
          return Wrap(spacing:space,runSpacing:space,children:[
            for(int i=0;i<values.length;i++)Semantics(
              key:ValueKey('library-difference-$field-$i'),
              label:'$label, ${String.fromCharCode(65+i)}, ${values[i]}',
              selected:selected==i,excludeSemantics:true,
              child:SizedBox(width:width,child:Container(
                padding:const EdgeInsets.symmetric(horizontal:6,vertical:6),
                decoration:BoxDecoration(color:selected==i?_lilacWash:surface,
                  borderRadius:BorderRadius.circular(10),
                  border:Border.all(color:selected==i?_accentInk:_hairline)),
                child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(String.fromCharCode(65+i),style:style.labelLarge?.copyWith(
                    color:selected==i?_accentInk:_secondaryText)),
                  const SizedBox(width:5),
                  Expanded(child:Text(values[i],style:style.bodyMedium?.copyWith(color:_primaryText))),
                ])))),
          ]);
        }),
      ]));
  }
}

ChoiceChip _libraryComparisonChoice(int i,{required bool selected,required bool compact,required ValueChanged<bool> onSelected})=>
  ChoiceChip(label:Text(String.fromCharCode(65+i)),selected:selected,showCheckmark:!compact,
    side:compact?BorderSide(color:selected?_accentInk:_hairline,width:selected?2:1):null,
    onSelected:onSelected);

class _CompareSaved extends StatefulWidget{
  final List<Uint8List> photos;
  final List<_RowData> rows;
  final Map<String,String> Function(Map) labels;
  const _CompareSaved(this.photos,this.rows,this.labels);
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
          const gap=6.0;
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
    final sliderControls=Row(children:[
      TextButton(onPressed:()=>setState(()=>current=0),child:const Text('A')),
      Expanded(child:Slider(value:split,onChanged:(v)=>setState(()=>split=v))),
      TextButton(onPressed:()=>setState(()=>current=1),child:const Text('B'))]);
    final differences=ListView(padding:const EdgeInsets.symmetric(horizontal:16),children:[
      for(final key in keys)_LibraryDifferenceRow(key,
        [for(int i=0;i<n;i++)'${recipes[i][key]??"—"}'],current,
        key:ValueKey('library-difference-$key')),
      if(keys.isEmpty)Text(tr('No recorded differences'))
    ]);
    final actions=Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:4,children:[
      if(widget.rows[current]['edit']!=null)TextButton(onPressed:()=>choose('Save as Profile'),child:Text(tr('Save as Profile'))),
      FilledButton(onPressed:()=>choose('Send'),child:Text('${tr("Send")} ${String.fromCharCode(65+current)}'))]);
    return Scaffold(appBar:AppBar(title:Text(tr('Compare')),actions:[
      if(n==2)IconButton(icon:Icon(slider?Icons.grid_view:Icons.compare),tooltip:tr('Compare'),
        onPressed:()=>setState((){slider=!slider;transform.value=Matrix4.identity();})),
      IconButton(icon:const Icon(Icons.zoom_out_map),onPressed:()=>transform.value=Matrix4.identity())
    ]),body:SafeArea(child:LayoutBuilder(builder:(_,space){
      final wide=space.maxWidth>=520&&space.maxWidth>space.maxHeight*1.5;
      if(wide)return Row(children:[
        Expanded(child:Column(children:[Expanded(child:artwork),if(slider)sliderControls])),
        VerticalDivider(width:1,color:_hairline),
        SizedBox(width:math.min(340.0,space.maxWidth*.42),child:Column(children:[
          Expanded(child:differences),actions,
        ]))
      ]);
      return Column(children:[
        Expanded(flex:3,child:artwork),
        if(slider)sliderControls,
        Expanded(child:differences),
        actions,
      ]);
    })));
  }
}
class _SplitClip extends CustomClipper<Rect>{
  final double split;
  const _SplitClip(this.split);
  @override Rect getClip(Size size)=>Rect.fromLTWH(0,0,size.width*split,size.height);
  @override bool shouldReclip(_SplitClip oldClipper)=>oldClipper.split!=split;
}
