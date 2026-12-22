part of 'main.dart';

String _projectTitle(List row,Map tags)=>tags[row[0]]?['name']??
  '${tr('Photo')} ${DateTime.fromMillisecondsSinceEpoch(row[1]).toString().substring(0,16)}';

String _projectCount(int count)=>'$count ${tr(count==1?'project':'projects')}';

/// The Home carousel and Manage grid use the same metadata dialog and
/// persistence path. Do not show edits that the platform failed to save.
Future<bool> _editProjectMetadata(BuildContext context,Map tags,String id,String field)async{
  final old=Map.of(tags[id] as Map? ?? {});
  final text=await _nameDialog(context,tr(field=='name'?'Rename project':'Album name · blank to remove'),
    initial:old[field] as String? ?? '');
  if(text==null||!context.mounted)return false;
  if(text.isEmpty){old.remove(field);}else{old[field]=text;}
  final updated=Map.of(tags)..[id]=old;
  final saved=await bridge.invokeMethod('projectTags',jsonEncode(updated));
  if(saved==false)throw StateError('Project metadata not saved');
  tags[id]=old;
  return true;
}

/// One lazy, bounded thumbnail cache shared by the Home and Manage views.
/// The index revision prevents old artwork surviving a saved project edit.
class _ProjectPreviews{
  final cache=<String,Future<Uint8List?>>{};
  Future<Uint8List?> load(List row){
    final key='${row[0]}/${row[1]}/${row[4]}';
    final cached=cache.remove(key);
    final result=cached??bridge.invokeMethod<Uint8List>('projectThumb',row[0]);
    cache[key]=result;
    while(cache.length>40){cache.remove(cache.keys.first);}
    return result;
  }
  Widget image(List row,int width){
    Widget preview(Uint8List bytes)=>Image.memory(bytes,fit:BoxFit.contain,cacheWidth:width,
      errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.broken_image_outlined)));
    if(row.length>2&&row[2] is Uint8List)return preview(row[2]);
    if(row.length<5||row[4]==0)return const Center(child:Icon(Icons.photo_outlined));
    return FutureBuilder<Uint8List?>(future:load(row),builder:(_,state){
      final bytes=state.data;
      if(state.hasError)return const Center(child:Icon(Icons.broken_image_outlined));
      if(state.connectionState==ConnectionState.done&&bytes!=null&&bytes.isNotEmpty)return preview(bytes);
      return Center(child:Icon(state.connectionState==ConnectionState.done?
        Icons.photo_outlined:Icons.hourglass_empty_rounded));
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
  bool favourites=false,showAll=false,removing=false;
  final marked=<String>{};
  final search=TextEditingController();
  bool get filtering=>query.isNotEmpty||favourites||album!=null||order!='Recent';
  void changeFilter(VoidCallback update){if(!removing)setState((){marked.clear();update();});}
  @override void dispose(){search.dispose();super.dispose();}
  Map info(String id)=>widget.tags.putIfAbsent(id,()=>{});
  int bytes(List row)=>row.length>3?row[3] as int:0;
  Future<void> persist()async{
    await bridge.invokeMethod('projectTags',jsonEncode(widget.tags));
    if(mounted)setState((){});
  }
  Future<void> edit(String id,String key)async{
    try{
      if(await _editProjectMetadata(context,widget.tags,id,key)&&mounted)setState(()=>album=null);
    }catch(_){if(mounted)notice(context,tr('Could not save project. Please try again.'));}

  }
  Future<void> remove()async{
    if(removing||marked.isEmpty)return;
    setState(()=>removing=true);
    try{
      final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:Text(norwegian?'Slette ${marked.length} prosjekter?':'Delete ${marked.length} projects?'),content:Text(tr('This removes saved edits and working copies. Gallery photos stay unchanged.')),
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
        album=null;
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
    for(final row in showAll||filtering?recent:recent.take(recentLimit)){
      final fields=info(row[0]);
      if(favourites&&fields['star']!=true||album!=null&&fields['album']!=album)continue;
      if(!'${_projectTitle(row,widget.tags)} ${fields["album"]??""}'.toLowerCase().contains(query))continue;
      rows.add(row);
    }
    if(order=='Name')rows.sort((a,b)=>_projectTitle(a,widget.tags).compareTo(_projectTitle(b,widget.tags)));
    if(order=='Size')rows.sort((a,b)=>bytes(b).compareTo(bytes(a)));
    return PopScope(canPop:!removing,child:Scaffold(appBar:AppBar(title:Text('${tr('Projects')} · ${(total/1048576).toStringAsFixed(1)} MB'),
      actions:[if(marked.isNotEmpty)IconButton(tooltip:tr('Delete selected'),onPressed:removing?null:remove,icon:const Icon(Icons.delete_outline))]),
      body:SafeArea(child:Column(children:[
        if(removing&&(ModalRoute.isCurrentOf(context)??true))const LinearProgressIndicator(minHeight:2),
        Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(
          controller:search,enabled:!removing,
          decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr('Search photos and albums'),
            suffixIcon:search.text.isEmpty?null:IconButton(tooltip:tr('Clear search'),
              onPressed:()=>changeFilter((){search.clear();query='';}),icon:const Icon(Icons.close))),
          onChanged:(s)=>changeFilter(()=>query=s.toLowerCase().trim()))),
        SizedBox(height:56,child:ListView(scrollDirection:Axis.horizontal,children:[
          IconButton(tooltip:tr('Favourites'),onPressed:()=>changeFilter(()=>favourites=!favourites),
            icon:Icon(favourites?Icons.favorite:Icons.favorite_border,color:_accentInk)),
          DropdownButton<String>(value:order,items:[for(final k in ['Recent','Name','Size'])DropdownMenuItem(value:k,child:Text(tr(k)))],
            onChanged:(s)=>changeFilter(()=>order=s??'Recent')),
          const SizedBox(width:12),
          for(final a in albums)FilterChip(selected:a==album,label:Text(a),onSelected:(v)=>changeFilter(()=>album=v?a:null))
        ])),
        Padding(padding:const EdgeInsets.fromLTRB(16,3,16,10),
          child:Align(alignment:Alignment.centerLeft,child:Wrap(
            spacing:8,crossAxisAlignment:WrapCrossAlignment.center,children:[
              Text(rows.length==widget.rows.length?_projectCount(rows.length):
                '${rows.length} / ${_projectCount(widget.rows.length)}',
                style:Theme.of(context).textTheme.bodySmall),
              if(filtering)Text(tr('All projects'),key:const ValueKey('manage-filter-scope'),
                style:Theme.of(context).textTheme.bodySmall)
              else if(widget.rows.length>recentLimit)TextButton(
                key:const ValueKey('manage-projects-scope'),
                onPressed:()=>changeFilter(()=>showAll=!showAll),
                child:Text(tr(showAll?'Recent projects':'View all'))),
            ]))),
        Expanded(child:rows.isEmpty?Center(child:Text(tr('No matching projects'))):
          LayoutBuilder(builder:(ctx,box){
            final scale=MediaQuery.textScalerOf(context).scale(16)/16;
            final width=math.max(1.0,box.maxWidth-32);
            const gap=8.0;
            // Preserve the requested four columns in normal phone layouts;
            // give titles and touch targets extra room at large text sizes.
            final minimum=math.max(64.0,64*scale);
            final columns=math.max(1,math.min(4,((width+gap)/(minimum+gap)).floor()));
            final tileWidth=(width-gap*(columns-1))/columns;
            final decodeWidth=(tileWidth*MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1,360).toInt();
            final footer=62+20*scale;
            return GridView.builder(key:const ValueKey('manage-project-grid'),
              padding:const EdgeInsets.fromLTRB(16,0,16,16),
              gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:columns,
                crossAxisSpacing:gap,mainAxisSpacing:gap,mainAxisExtent:tileWidth*4/3+footer),
              itemCount:rows.length,itemBuilder:(_,i){
                final row=rows[i];final String id=row[0];final fields=info(id);
                final selected=marked.contains(id);
                void select(){if(!removing)setState((){if(!marked.remove(id))marked.add(id);});}
                void open(){if(removing)return;if(marked.isNotEmpty){select();}else{Navigator.pop(context,id);}}
                return Material(key:ValueKey('manage-project-$id'),color:surface,
                  shape:RoundedRectangleBorder(borderRadius:_panelRadius,
                    side:BorderSide(color:selected?_accentInk:_hairline,width:selected?2:1)),
                  clipBehavior:Clip.antiAlias,
                  child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                    Expanded(child:InkWell(onTap:open,onLongPress:select,
                      child:Semantics(selected:selected,button:true,label:_projectTitle(row,widget.tags),
                        child:ColoredBox(color:_interactive,child:widget.previews.image(row,decodeWidth))))),
                    InkWell(onTap:open,onLongPress:select,child:Padding(
                      padding:const EdgeInsets.fromLTRB(6,5,6,0),
                      child:Text(_projectTitle(row,widget.tags),
                        style:Theme.of(context).textTheme.titleSmall,
                        maxLines:1,overflow:TextOverflow.ellipsis))),
                    Row(children:[
                      Expanded(child:tileWidth>=120?Padding(
                        padding:const EdgeInsets.only(left:6),
                        child:Text('${fields["album"]??tr("Unfiled")} · ${(bytes(row)/1048576).toStringAsFixed(1)} MB',
                          style:Theme.of(context).textTheme.bodySmall,maxLines:1,overflow:TextOverflow.ellipsis)):
                        const SizedBox.shrink()),
                      if(selected)IconButton(tooltip:tr('Deselect'),onPressed:select,
                        icon:Icon(Icons.check_circle,color:_accentInk))
                      else PopupMenuButton<String>(tooltip:tr('Project options'),enabled:!removing,onSelected:(s)async{
                        if(s=='select'){select();return;}
                        if(s=='star'){fields['star']=fields['star']!=true;await persist();return;}
                        await edit(id,s);
                      },itemBuilder:(_)=>[
                        PopupMenuItem(value:'name',child:Text(tr('Rename'))),
                        PopupMenuItem(value:'album',child:Text(tr('Set album'))),
                        PopupMenuItem(value:'star',child:Text(tr(fields['star']==true?'Unfavourite':'Favourite'))),
                        PopupMenuItem(value:'select',child:Text(tr('Select for deletion'))),
                      ]),
                    ]),
                  ]));
              });
          })),

      ]))));
  }
}
