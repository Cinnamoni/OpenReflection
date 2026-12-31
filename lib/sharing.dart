part of 'main.dart';

// Only recognised rendering fields can cross the document boundary.
Map<String,int> portableLook(Map input,Map catalog){
  final limits={...adjustments,...details,...pro,
    for(int i=0;i<27;i++)'mix$i':[i%3==0?-60:-100,i%3==0?60:100]};
  final result=<String,int>{};
  for(final key in ['Profile','Color','Dither','Texture','Filter']){
    final names=catalog[key=='Dither'&&catalog['Profile'][result['Profile']]=='Manga'?'Mono':key] as List;
    final n=input[key];
    if(key=='Color'&&n is int&&n>=0&&n<names.length&&names[n]==''){
      final migrated=_colourId(n,names);
      if(migrated>0){result[key]=migrated;continue;}
    }
    if(key=='Profile'&&n is int&&n>=0&&n<names.length&&(names[n]==''||_retiredProfiles.contains(names[n]))){
      result[key]=availableProfile(n,catalog);continue;
    }
    if(key=='Dither'&&n is int&&n>=0&&n<names.length&&names[n]==''){
      result[key]=0;continue;
    }
    if(n is! int||n<0||n>=names.length||names[n]=='')throw const FormatException('Unsupported look');
    result[key]=n;
  }
  for(final e in limits.entries){
    if(_framing.contains(e.key)||!input.containsKey(e.key))continue;
    final n=input[e.key];
    if(n is! int||n<e.value[0]||n>e.value[1])throw FormatException('Invalid ${e.key}');
    result[e.key]=n;
  }
  return result;
}

// Share exactly the same document parser between the in-app picker and
// Windows Explorer launches. Only a valid portable recipe can be saved.
({Map<String,int> look,String name}) _readPortableLook(String bytes,Map catalog){
  final data=jsonDecode(bytes);
  if(data is! Map||data['format']!='orlook-1'||data['settings'] is! Map)throw const FormatException('Invalid .orlook file');
  return (look:portableLook(data['settings'],catalog),
    name:data['name'] is String&&data['name'].length<=40?data['name'] as String:'Imported');
}

extension _Sharing on _WorkspaceState{
  Future<void> importLook()async{
    final selected=_desktop?await bridge.invokeMethod<Map>('importLookDocument'):null;
    final bytes=_desktop?(selected?['bytes'] as String?):await bridge.invokeMethod<String>('importLook');
    if(bytes==null||!mounted)return;
    final document=_readPortableLook(bytes,widget.catalog);
    final name=await _nameDialog(context,'Save imported look',initial:document.name);
    if(name==null||name.isEmpty)return;
    if(presets.containsKey(name))throw StateError('Choose a different name');
    final saved=await bridge.invokeMethod('presets',jsonEncode({...presets,name:document.look}));
    if(_desktop&&saved==true&&selected?['path'] is String)
      await bridge.invokeMethod<void>('recordRecentFile',selected!['path']);
    await load();
  }
  Future<void> exportLook()async{
    ModalRoute<dynamic>? route;
    final name=_desktop?await _motionActionDialog<String>(context,(ctx)=>DesktopFormDialog(
      title:tr('Export .orlook'),width:480,
      content:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        Text(tr('Saved looks'),style:Theme.of(ctx).textTheme.titleSmall),
        const SizedBox(height:_WinSpace.related),
        for(final key in presets.keys)Padding(padding:const EdgeInsets.only(bottom:_WinSpace.related),
          child:OutlinedButton(key:ValueKey('windows-export-look-$key'),
            onPressed:()=>Navigator.pop(ctx,key),child:Padding(
              padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),
              child:Row(children:[
                const _StudioIcon(Icons.bookmark_outline),const SizedBox(width:_WinSpace.related),
                Expanded(child:Text(key,textAlign:TextAlign.start)),
                const SizedBox(width:_WinSpace.related),const _StudioIcon(Icons.chevron_right),
              ])))),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]),
      conserveMotion:conserveMotion):
      await _adaptiveTool<String>(context:context,showDragHandle:true,
        sheetAnimationStyle:conserveMotion?AnimationStyle.noAnimation:_sheetMotion(context),builder:(ctx){
          route=ModalRoute.of(ctx);
          return SafeArea(child:ListView(shrinkWrap:true,children:[for(final key in presets.keys)
            ListTile(title:Text(key),onTap:()=>Navigator.pop(ctx,key))]));
        });
    await route?.completed;
    if(!mounted||name==null)return;
    // Export the effective creative finishes of an older local look.
    // Keep the stored recipe untouched and incoming .orlook validation strict.
    final local=Map.of(presets[name] as Map);
    for(final key in ['Texture','Filter']){
      final value=local[key];
      if(value is num)local[key]=_creativeFinishId(value,widget.catalog[key] as List?);
    }
    final settings=portableLook(local,widget.catalog);
    await bridge.invokeMethod('exportLook',jsonEncode({'format':'orlook-1','name':name,'settings':settings}));
  }
}
