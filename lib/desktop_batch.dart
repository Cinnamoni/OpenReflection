// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Never invent a duration before a real successful export sample. The active
/// item's elapsed work is subtracted separately from the untouched jobs.
int? desktopBatchRemainingMs(List<int> samples,int queued,{bool active=false,int activeElapsedMs=0}){
  assert(queued>=0&&activeElapsedMs>=0&&samples.every((ms)=>ms>0));
  if(samples.isEmpty)return null;
  final mean=(samples.reduce((a,b)=>a+b)/samples.length).ceil();
  return mean*queued+(active?math.max(0,mean-activeElapsedMs):0);
}
String desktopBatchEta(int milliseconds){
  final seconds=(milliseconds+999)~/1000;
  String two(int n)=>n.toString().padLeft(2,'0');
  return seconds>=3600?'${seconds~/3600}:${two(seconds~/60%60)}:${two(seconds%60)}':
    '${two(seconds~/60)}:${two(seconds%60)}';
}

// Serialize OS status changes across route lifetimes, so clearing an old
// workspace cannot race a subsequently opened batch. The optional Shell
// service never participates in native render/persistence success.
Future<void> _batchTaskbarUpdates=Future<void>.value();
void _batchTaskbar(String state,int processed,int total){
  final payload={'state':state,'processed':processed,'total':total};
  _batchTaskbarUpdates=_batchTaskbarUpdates.then((_)async{
    try{await bridge.invokeMethod<bool>('desktopBatchProgress',payload);}catch(_){}
  });
  unawaited(_batchTaskbarUpdates);
}

/// Stable, previewable names for future exports. Never rename the source.
class DesktopBatchNames {
  static const defaultPattern='[source]-OpenReflection';
  static String sourceStem(String source){
    var stem=source.split(RegExp(r'[/\\]')).last.replaceFirst(RegExp(r'\.[^.]*$'),'')
      .replaceAll(RegExp(r'[^A-Za-z0-9_-]',unicode:true),'-');
    if(stem.isEmpty||!RegExp(r'^[A-Za-z0-9]').hasMatch(stem))stem='Photo-$stem';
    return stem.length>75?stem.substring(0,75):stem;
  }
  static String? resolve(String pattern,String source,int index){
    if(pattern.isEmpty||pattern.length>100||index<1||index>256)return null;
    final name=pattern.replaceAll('[source]',sourceStem(source))
      .replaceAll('[index]',index.toString().padLeft(3,'0'));
    return WindowsFileActions.validBatchStem(name)?name:null;
  }
  static bool validPattern(String pattern)=>resolve(pattern,'Photo.png',1)!=null;
}

Map<String,num> _batchRecipe(Object? input){
  if(input is! Map||input.isEmpty||
      !input.entries.every((e)=>e.key is String&&e.value is num&&(e.value as num).isFinite))
    throw const FormatException('Invalid batch recipe');
  return Map<String,num>.from(input);
}

List<DesktopBatchJob> batchWithoutCompleted(Iterable<DesktopBatchJob> jobs)=>
    jobs.where((job)=>job.state!='Completed').toList();

List<DesktopBatchJob> batchRetryFailed(Iterable<DesktopBatchJob> jobs,String identity)=>[
  for(final job in jobs)
    if(job.state=='Failed'&&job.catalogIdentity==identity)
      job.copyWith(state:'Queued',output:'',error:'')
    else job,
];

/// Desktop-local queue; never added to the shared portable workspace.
class DesktopBatchJob {
  final String source,folder,catalogIdentity,namePattern;
  final int nameIndex;
  final Map<String,num> recipe;
  String state,output,error;
  DesktopBatchJob(this.source,this.folder,this.catalogIdentity,Map<String,num> recipe,
    {this.state='Queued',this.output='',this.error='',this.namePattern='',this.nameIndex=1})
    : recipe=Map.unmodifiable(recipe);
  String? get outputStem=>namePattern.isEmpty?null:DesktopBatchNames.resolve(namePattern,source,nameIndex);
  DesktopBatchJob copyWith({String? folder,Map<String,num>? recipe,String? namePattern,int? nameIndex,
      String? state,String? output,String? error})=>DesktopBatchJob(source,folder??this.folder,catalogIdentity,
    recipe??this.recipe,namePattern:namePattern??this.namePattern,nameIndex:nameIndex??this.nameIndex,
    state:state??this.state,output:output??this.output,error:error??this.error);
  Map<String,Object> toJson()=>{'source':source,'folder':folder,'catalog':catalogIdentity,
    'recipe':recipe,'state':state,'output':output,'error':error,
    if(namePattern.isNotEmpty)'namePattern':namePattern,if(namePattern.isNotEmpty)'nameIndex':nameIndex};
  static DesktopBatchJob fromJson(Map data){
    final source=data['source'],folder=data['folder'],identity=data['catalog'];
    final recipe=_batchRecipe(data['recipe']),state=data['state'],output=data['output'],error=data['error'];
    final pattern=data['namePattern']??'',index=data['nameIndex']??1;
    if(source is! String||source.isEmpty||folder is! String||folder.isEmpty||
        identity is! String||!['Queued','Rendering','Completed','Failed','Interrupted','Paused','Cancelled'].contains(state)||
        output is! String||error is! String||pattern is! String||index is! int||index<1||index>256||
        (pattern.isNotEmpty&&DesktopBatchNames.resolve(pattern,source,index)==null))
      throw const FormatException('Invalid batch job');
    return DesktopBatchJob(source,folder,identity,recipe,namePattern:pattern,nameIndex:index,
      state:state=='Rendering'?'Interrupted':state as String,output:output,
      error:state=='Rendering'?'Previous run interrupted; check destination before retrying.':error);
  }
}

/// Presets are local configuration snapshots, separate from saved editor looks.
class DesktopBatchPreset {
  final String name,folder,catalogIdentity,namePattern;
  final Map<String,num> recipe;
  DesktopBatchPreset(this.name,this.folder,this.catalogIdentity,Map<String,num> recipe,this.namePattern)
    : recipe=Map.unmodifiable(recipe);
  static bool validName(String name)=>name.isNotEmpty&&name.length<=64&&name==name.trim()&&
    !RegExp(r'[\x00-\x1f\x7f]').hasMatch(name);
  Map<String,Object> toJson()=>{'name':name,'folder':folder,'catalog':catalogIdentity,
    'recipe':recipe,'namePattern':namePattern};
  static DesktopBatchPreset fromJson(Map data){
    final name=data['name'],folder=data['folder'],identity=data['catalog'],pattern=data['namePattern'];
    if(name is! String||!validName(name)||folder is! String||folder.isEmpty||identity is! String||
        pattern is! String||!DesktopBatchNames.validPattern(pattern))
      throw const FormatException('Invalid batch export preset');
    return DesktopBatchPreset(name,folder,identity,_batchRecipe(data['recipe']),pattern);
  }
}
Map _batchQueueDocument(String? json){
  if(json==null)return {'version':1,'jobs':[]};
  final data=jsonDecode(json);
  if(data is! Map||data['version']!=1||data['jobs'] is! List||
      (data['jobs'] as List).length>256)throw const FormatException('Invalid batch queue');
  return data;
}
List<DesktopBatchJob> readDesktopBatchQueue(String? json)=>[
  for(final row in _batchQueueDocument(json)['jobs'])DesktopBatchJob.fromJson(row as Map)];
List<DesktopBatchPreset> readDesktopBatchPresets(String? json){
  final rows=_batchQueueDocument(json)['presets']??[];
  if(rows is! List||rows.length>16)throw const FormatException('Invalid batch export presets');
  final presets=[for(final row in rows)DesktopBatchPreset.fromJson(row as Map)];
  if(presets.map((p)=>p.name.toLowerCase()).toSet().length!=presets.length)
    throw const FormatException('Duplicate batch export preset');
  return presets;
}
String encodeDesktopBatchQueue(List<DesktopBatchJob> jobs,{List<DesktopBatchPreset> presets=const []})=>jsonEncode({
  'version':1,'jobs':[for(final job in jobs)job.toJson()],
  if(presets.isNotEmpty)'presets':[for(final preset in presets)preset.toJson()]});

extension _DesktopBatch on _StudioState {
  Future<void> desktopBatchWorkspace({List<String>? sources})async{
    if(!_desktop||!desktopCommandsAvailable||busy||catalog.isEmpty)return;
    final recipe={...(values.isEmpty?defaults:values),'zoom':1.0,'x':0,'y':0,'rotation':0,'flip':0}
      ..removeWhere((k,v)=>k.startsWith('@'));
    final identity=jsonEncode([catalog['Profile'],catalog['Color'],catalog['Dither'],
      catalog['Mono'],catalog['autoIdentity'],catalog['derivativeBaseIdentity']]);
    String? destination;
    setState(()=>openingTransfer=true);
    try{
      destination=await openPage<String>(context,PageStorage(bucket:desktopBatchStorage,
        child:_DesktopBatchWorkspace(recipe,identity,sources,Map.unmodifiable(catalog),this)),
        conserveMotion:motionConserve,waitForExit:true);
    }finally{if(mounted)setState(()=>openingTransfer=false);}
    if(mounted&&destination!=null)desktopNavigate(destination);
  }
}

class _DesktopBatchWorkspace extends StatefulWidget{
  final Map<String,num> recipe;
  final String identity;
  final List<String>? sources;
  final Map catalog;
  final _StudioState studio;
  const _DesktopBatchWorkspace(this.recipe,this.identity,this.sources,this.catalog,this.studio);
  @override State<_DesktopBatchWorkspace> createState()=>_DesktopBatchWorkspaceState();
}
class _DesktopBatchWorkspaceState extends State<_DesktopBatchWorkspace>{
  List<DesktopBatchJob> jobs=[];
  List<DesktopBatchPreset> presets=[];
  bool loading=true,working=false,processing=false;
  String? stopMode,activeRequestId;
  int requestSequence=0;
  int runTotal=0,runProcessed=0,runFailures=0;
  final durations=<int>[];
  Stopwatch? activeClock;
  Timer? etaTimer;
  bool taskbarActive=false;
  void taskbar(String state){
    if(state=='clear'){
      if(!taskbarActive)return;
      taskbarActive=false;
      _batchTaskbar('clear',0,0);
    }else{
      taskbarActive=true;
      _batchTaskbar(state,runProcessed,runTotal);
    }
  }
  void acknowledge(DesktopBatchJob job){
    if(!mounted||job.state=='Cancelled')return;
    runProcessed++;
    if(job.state=='Failed')runFailures++;
    taskbar('running');
  }
  @override void dispose(){
    etaTimer?.cancel();taskbar('clear');super.dispose();
  }
  String? problem;
  @override void initState(){super.initState();restore();}
  Future<void> restore()async{
    try{
      final json=await bridge.invokeMethod<String>('desktopBatchQueue');
      final rows=readDesktopBatchQueue(json),saved=readDesktopBatchPresets(json);
      if(!mounted)return;
      setState((){jobs=rows;presets=saved;});
    }catch(e){if(mounted)setState(()=>problem=e.toString());}
    finally{if(mounted)setState(()=>loading=false);}
    if(!mounted||problem!=null||widget.sources==null)return;
    final sources=widget.sources!;
    if(sources.length+jobs.length>256){
      notice(context,tr('Queue is limited to 256 images'));return;
    }
    // A native destination chooser must not appear under the confirmation's
    // closing route or start if the batch workspace has since been left.
    final confirmed=await _motionActionDialog<bool>(context,(ctx)=>DesktopFormDialog(
      title:tr('Import image folder'),width:400,
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text('${sources.length} ${tr("Photos")}',key:const ValueKey('windows-folder-import-count'),
          style:Theme.of(ctx).textTheme.titleMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()])),
        const SizedBox(height:_WinSpace.related),
        Text(tr('Choose an output folder to add these photos to the batch queue.'),
          key:const ValueKey('windows-folder-import-instruction'),style:Theme.of(ctx).textTheme.bodyMedium),
      ]),
      actions:[
        TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Choose folder'))),
      ]),conserveMotion:widget.studio.motionConserve);
    if(mounted&&confirmed==true&&ModalRoute.isCurrentOf(context)==true)await add(sources:sources);
  }
  Future<void> persist(List<DesktopBatchJob> rows,{List<DesktopBatchPreset>? saved})async{
    if(await bridge.invokeMethod<bool>('saveDesktopBatchQueue',encodeDesktopBatchQueue(rows,presets:saved??presets))!=true)
      throw StateError(tr('Could not save batch queue'));
  }
  Future<void> add({List<String>? sources})async{
    if(working||loading||problem!=null)return;
    setState(()=>working=true);
    try{
      final paths=sources??await bridge.invokeListMethod<String>('chooseBatchPhotos');
      if(paths==null||paths.isEmpty||!mounted)return;
      if(paths.length+jobs.length>256)throw StateError(tr('Queue is limited to 256 images'));
      final folder=await bridge.invokeMethod<String>('chooseFolder');
      if(folder==null||folder.isEmpty||!mounted)return;
      final next=[...jobs,for(final path in paths)DesktopBatchJob(path,folder,widget.identity,widget.recipe)];
      await persist(next);
      if(mounted)setState(()=>jobs=next);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>working=false);}
  }
  Future<void> changeQueue({bool all=false,bool retryFailed=false})async{
    if(working||loading||problem!=null)return;
    setState(()=>working=true);
    try{
      if(all){
        final confirmed=await _motionActionDialog<bool>(context,(ctx)=>DesktopFormDialog(
          title:tr('Clear all'),width:400,
          content:Text(tr('Remove all jobs from the queue? Exported files will be kept.')),
          actions:[
            TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
            FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Clear all'))),
          ]),conserveMotion:widget.studio.motionConserve);
        if(!mounted||confirmed!=true)return;
      }
      final next=all?<DesktopBatchJob>[]:retryFailed?
          batchRetryFailed(jobs,widget.identity):batchWithoutCompleted(jobs);
      await persist(next);
      if(mounted)setState(()=>jobs=next);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>working=false);}
  }
  bool get idle=>!working&&!loading&&problem==null;
  bool pending(DesktopBatchJob job)=>job.state=='Queued'||job.state=='Paused';
  bool editable(DesktopBatchJob job)=>pending(job)&&job.catalogIdentity==widget.identity;
  Future<void> saveChanges(List<DesktopBatchJob> rows,{List<DesktopBatchPreset>? saved})async{
    if(!idle)return;
    setState(()=>working=true);
    try{
      await persist(rows,saved:saved);
      if(mounted)setState((){jobs=rows;if(saved!=null)presets=saved;});
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>working=false);}
  }
  String profileLabel(DesktopBatchJob job){
    final names=widget.catalog['Profile'] as List;
    final id=job.recipe['Profile']?.toInt();
    return job.catalogIdentity==widget.identity&&id!=null&&id>=0&&id<names.length?
      _recipeTitle(names[id] as String):tr('Unavailable');
  }
  Future<void> changeProfile(DesktopBatchJob job)async{
    if(!idle||!editable(job))return;
    final names=widget.catalog['Profile'] as List;
    final allowed=openingProfileChoices(widget.catalog).toSet();
    final current=job.recipe['Profile'];
    final id=await _motionActionDialog<int>(context,(ctx){
      final colors=Theme.of(ctx).colorScheme;
      return DesktopFormDialog(title:tr('Choose profile'),width:360,
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          for(final i in catalogOptionIds('Profile',names,catalog:widget.catalog))if(allowed.contains(names[i]))
            ListTile(key:ValueKey('windows-batch-profile-$i'),selected:current==i,
              selectedTileColor:colors.secondaryContainer,selectedColor:colors.onSecondaryContainer,
              contentPadding:_WinSpace.rail,minLeadingWidth:_WinSpace.icon,
              horizontalTitleGap:_WinSpace.related,
              leading:SizedBox.square(dimension:_WinSpace.icon,
                child:current==i?const _StudioIcon(Icons.check,size:_WinSpace.icon):null),
              title:Text(_recipeTitle(names[i] as String)),
              onTap:()=>Navigator.pop(ctx,i)),
        ]),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]);
    },conserveMotion:widget.studio.motionConserve);
    if(!mounted||id==null||!idle||!jobs.contains(job)||ModalRoute.isCurrentOf(context)!=true)return;
    // The editor's existing explicit profile resolver is authoritative,
    // including native IDs, per-profile defaults and Manga finish handling.
    final recipe=profileEdit(id,widget.catalog,{...widget.recipe,...job.recipe});
    await saveChanges([for(final row in jobs)identical(row,job)?job.copyWith(recipe:recipe):row]);
  }
  Future<void> renameBatch()async{
    if(!idle||!jobs.any(pending))return;
    final indices=[for(int i=0;i<jobs.length;i++)if(pending(jobs[i]))i];
    var pattern=jobs[indices.first].namePattern;
    if(pattern.isEmpty)pattern=DesktopBatchNames.defaultPattern;
    // Keep the queue and filenames unchanged until the modal finishes its
    // exit, and respect the same motion preference as folder import.
    final selection=await _motionActionDialog<String>(context,(ctx)=>StatefulBuilder(builder:(ctx,update){
      final previews=[for(final i in indices)DesktopBatchNames.resolve(pattern,jobs[i].source,i+1)];
      final valid=previews.every((name)=>name!=null);
      final theme=Theme.of(ctx),colors=theme.colorScheme;
      final secondary=highContrast?colors.onSurface:colors.onSurfaceVariant;
      final numbers=theme.textTheme.bodyMedium?.copyWith(color:secondary,
        fontFeatures:const [ui.FontFeature.tabularFigures()]);
      return AlertDialog(scrollable:true,title:Text(tr('Batch rename')),
        titlePadding:const EdgeInsetsDirectional.fromSTEB(20,16,20,0),
        contentPadding:const EdgeInsetsDirectional.fromSTEB(20,8,20,12),
        actionsPadding:const EdgeInsetsDirectional.fromSTEB(16,0,16,12),
        content:SizedBox(width:460,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(tr('Name future exports using [source] and [index]. Originals are unchanged. Existing names get a unique suffix.'),
            style:theme.textTheme.bodyMedium?.copyWith(color:secondary)),
          const SizedBox(height:12),
          TextFormField(key:const ValueKey('windows-batch-name-pattern'),initialValue:pattern,
            textDirection:TextDirection.ltr,
            decoration:InputDecoration(labelText:tr('Output name pattern'),
              errorText:valid?null:tr('Enter a valid Windows filename pattern')),
            onChanged:(value)=>update(()=>pattern=value)),
          const SizedBox(height:10),
          Container(key:const ValueKey('windows-batch-name-preview-panel'),
            padding:const EdgeInsetsDirectional.fromSTEB(12,10,12,8),
            decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
              borderRadius:_desktopControlRadius),
            child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Text(tr('Preview'),style:theme.textTheme.labelMedium?.copyWith(
                color:secondary,fontWeight:FontWeight.w600)),
              const SizedBox(height:4),
              for(int i=0;i<math.min(3,previews.length);i++)...[
                if(i>0)const Divider(height:1),
                Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Row(
                  crossAxisAlignment:CrossAxisAlignment.start,children:[
                    SizedBox(width:math.max(34.0,MediaQuery.textScalerOf(ctx).scale(16)*2.4),
                      child:Text('${indices[i]+1}',textDirection:TextDirection.ltr,style:numbers)),
                    const SizedBox(width:8),
                    Expanded(child:SelectableText(previews[i]==null?'—':'${previews[i]}.png',
                      key:ValueKey('windows-batch-name-preview-${indices[i]}'),textDirection:TextDirection.ltr,
                      style:theme.textTheme.bodyMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()]))),
                  ])),
              ],
            ])),
        ])),actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(onPressed:valid?()=>Navigator.pop(ctx,pattern):null,child:Text(tr('Apply'))),
        ]);
    }),conserveMotion:widget.studio.motionConserve);
    if(!mounted||selection==null||!idle||ModalRoute.isCurrentOf(context)!=true)return;
    await saveChanges([for(int i=0;i<jobs.length;i++)pending(jobs[i])?
      jobs[i].copyWith(namePattern:selection,nameIndex:i+1):jobs[i]]);
  }
  Future<void> savePreset(DesktopBatchJob job)async{
    if(!idle||!editable(job)||presets.length>=16)return;
    var name='';
    final selection=await _motionActionDialog<String>(context,(ctx)=>StatefulBuilder(builder:(ctx,update){
      final valid=DesktopBatchPreset.validName(name)&&!presets.any((p)=>p.name.toLowerCase()==name.toLowerCase());
      final theme=Theme.of(ctx),colors=theme.colorScheme;
      final secondary=highContrast?colors.onSurface:colors.onSurfaceVariant;
      final labelStyle=theme.textTheme.labelMedium?.copyWith(color:secondary);
      return DesktopFormDialog(title:tr('Save export preset'),width:400,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          TextFormField(key:const ValueKey('windows-batch-preset-name'),maxLength:64,
            initialValue:name,decoration:InputDecoration(labelText:tr('Name')),
            onChanged:(value)=>update(()=>name=value.trim())),
          const SizedBox(height:_WinSpace.related),
          DecoratedBox(key:const ValueKey('windows-batch-preset-summary'),
            decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
            borderRadius:_desktopPanelRadius),
            child:Padding(padding:_WinSpace.panelInsets,child:Column(
              mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Text(tr('Profile'),style:labelStyle),
                Text(profileLabel(job),style:theme.textTheme.titleSmall),
                const SizedBox(height:_WinSpace.related),
                Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  _StudioIcon(Icons.folder_outlined,size:_WinSpace.icon,color:secondary),
                  const SizedBox(width:_WinSpace.related),
                  Expanded(child:SelectableText(job.folder,key:const ValueKey('windows-batch-preset-summary-folder'),
                    textDirection:TextDirection.ltr,style:theme.textTheme.bodySmall)),
                ]),
                const SizedBox(height:_WinSpace.related),
                Text(tr('Output name pattern'),style:labelStyle),
                SelectableText(job.namePattern.isEmpty?DesktopBatchNames.defaultPattern:job.namePattern,
                  key:const ValueKey('windows-batch-preset-summary-pattern'),textDirection:TextDirection.ltr,
                  style:theme.textTheme.bodyMedium),
              ]))),
        ]),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(onPressed:valid?()=>Navigator.pop(ctx,name):null,child:Text(tr('Save')))]);
    }),conserveMotion:widget.studio.motionConserve);
    if(!mounted||selection==null||!idle||!jobs.contains(job)||ModalRoute.isCurrentOf(context)!=true)return;
    final preset=DesktopBatchPreset(selection,job.folder,job.catalogIdentity,job.recipe,
      job.namePattern.isEmpty?DesktopBatchNames.defaultPattern:job.namePattern);
    await saveChanges(jobs,saved:[...presets,preset]);
  }
  Future<void> managePresets()async{
    if(!idle||presets.isEmpty)return;
    bool applicable(DesktopBatchPreset preset)=>preset.catalogIdentity==widget.identity&&jobs.any(editable)&&
      [for(int i=0;i<jobs.length;i++)if(editable(jobs[i]))
        DesktopBatchNames.resolve(preset.namePattern,jobs[i].source,i+1)].every((name)=>name!=null);
    final action=await _motionActionDialog<(bool,int)>(context,(ctx){
      final theme=Theme.of(ctx),colors=theme.colorScheme;
      Widget presetRow(int i){
        final preset=presets[i],enabled=applicable(preset);
        final disabledColor=theme.disabledColor;
        return ListTile(
          key:ValueKey('windows-batch-preset-row-$i'),
          contentPadding:const EdgeInsetsDirectional.fromSTEB(8,4,4,4),
          horizontalTitleGap:8,
          title:Text(preset.name,style:theme.textTheme.titleSmall?.copyWith(
            color:enabled?colors.onSurface:disabledColor)),
          subtitle:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
            const SizedBox(height:2),
            Text(preset.folder,key:ValueKey('windows-batch-preset-folder-$i'),
              textDirection:TextDirection.ltr,softWrap:true,
              style:theme.textTheme.bodySmall?.copyWith(
                color:enabled?colors.onSurfaceVariant:disabledColor)),
            if(preset.catalogIdentity!=widget.identity)Padding(
              padding:const EdgeInsets.only(top:4),
              child:Text(tr('Catalogue changed'),style:theme.textTheme.labelMedium?.copyWith(color:colors.onSurfaceVariant))),
          ]),
          enabled:enabled,onTap:enabled?()=>Navigator.pop(ctx,(true,i)):null,
          trailing:IconButton(tooltip:tr('Delete preset'),onPressed:()async{
            // Keep the preset list and its focus/scroll position underneath
            // confirmation. Cancelling never changes the queue or presets.
            final confirmed=await _motionActionDialog<bool>(ctx,(confirmCtx){
              final confirmationTheme=Theme.of(confirmCtx);
              final confirmationColors=confirmationTheme.colorScheme;
              return DesktopFormDialog(
                key:const ValueKey('windows-batch-preset-delete-dialog'),
                title:tr('Delete preset'),width:400,
                content:Column(mainAxisSize:MainAxisSize.min,
                  crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                    Text(preset.name,style:confirmationTheme.textTheme.titleMedium),
                    const SizedBox(height:_WinSpace.related),
                    Text(tr('This cannot be undone.')),
                  ]),
                actions:[
                  TextButton(key:const ValueKey('windows-batch-preset-delete-cancel'),
                    autofocus:true,onPressed:()=>Navigator.pop(confirmCtx,false),
                    child:Text(tr('Cancel'))),
                  FilledButton(key:const ValueKey('windows-batch-preset-delete-confirm'),
                    style:FilledButton.styleFrom(backgroundColor:confirmationColors.error,
                      foregroundColor:confirmationColors.onError),
                    onPressed:()=>Navigator.pop(confirmCtx,true),child:Text(tr('Delete'))),
                ]);
            },conserveMotion:widget.studio.motionConserve);
            if(confirmed==true&&ctx.mounted&&ModalRoute.isCurrentOf(ctx)==true)
              Navigator.pop(ctx,(false,i));
          },icon:const _StudioIcon(Icons.delete_outline)),
        );
      }
      return AlertDialog(
        insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
        contentPadding:const EdgeInsetsDirectional.fromSTEB(20,12,20,12),
        scrollable:true,title:Text(tr('Export presets')),
        content:SizedBox(width:520,child:Column(
          key:const ValueKey('windows-batch-preset-list'),
          mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(tr('Apply a preset to pending images with the active catalogue.'),
              style:theme.textTheme.bodyMedium),
            const SizedBox(height:12),
            DecoratedBox(decoration:BoxDecoration(
              border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(8)),
              child:Column(mainAxisSize:MainAxisSize.min,children:[
                for(int i=0;i<presets.length;i++)...[
                  if(i>0)Divider(height:1,color:colors.outlineVariant),
                  presetRow(i),
                ],
              ])),
          ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close')))]);
    },conserveMotion:widget.studio.motionConserve);
    if(!mounted||action==null||!idle||ModalRoute.isCurrentOf(context)!=true)return;
    final (apply,id)=action;
    final preset=presets[id];
    if(!apply){
      await saveChanges(jobs,saved:[for(int i=0;i<presets.length;i++)if(i!=id)presets[i]]);
    }else if(applicable(preset)){
      await saveChanges([for(int i=0;i<jobs.length;i++)editable(jobs[i])?
        jobs[i].copyWith(recipe:preset.recipe,folder:preset.folder,namePattern:preset.namePattern,nameIndex:i+1):jobs[i]]);
    }
  }
  Future<void> retry(DesktopBatchJob job)async{
    if(working||loading||problem!=null||job.catalogIdentity!=widget.identity||
        !['Failed','Interrupted','Cancelled'].contains(job.state))return;
    setState(()=>working=true);
    try{
      final replacement=job.copyWith(state:'Queued',output:'',error:'');
      final next=[for(final row in jobs)identical(row,job)?replacement:row];
      await persist(next);
      if(mounted)setState(()=>jobs=next);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>working=false);}
  }
  Future<void> stop(String mode)async{
    if(!processing||stopMode=='cancel')return;
    setState(()=>stopMode=mode);
    final requestId=activeRequestId;
    if(mode=='cancel'&&requestId!=null){
      try{await bridge.invokeMethod<bool>('cancelBatchItem',requestId);}
      catch(e){if(mounted)notice(context,tr('Could not interrupt current render; cancelling remaining images after it finishes.'));}
    }
  }
  Future<void> cancelPaused()async{
    if(working||loading||problem!=null)return;
    setState(()=>working=true);
    try{
      final next=[for(final job in jobs)
        if(job.state=='Paused'||job.state=='Queued')
          job.copyWith(state:'Cancelled')
        else job];
      await persist(next);
      if(mounted){setState(()=>jobs=next);taskbar('clear');}
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>working=false);}
  }
  Future<void> run()async{
    if(working||loading||problem!=null)return;
    final total=jobs.where(pending).length;
    if(total==0)return;
    final resuming=jobs.any((job)=>job.state=='Paused');
    setState((){working=true;processing=true;stopMode=null;runTotal=total;runProcessed=0;runFailures=0;
      if(!resuming)durations.clear();
      for(final job in jobs){if(job.state=='Paused')job.state='Queued';}});
    taskbar('running');
    etaTimer?.cancel();
    etaTimer=Timer.periodic(const Duration(seconds:1),(_){
      if(mounted&&processing)setState((){});
    });
    bool pausedStatus=false;
    Future<void> checkpoint(int index)async{
      final job=jobs[index];
      if(!Platform.isWindows||job.state!='Rendering'&&
          ((runProcessed+1)%32==0||runProcessed+1==total)){
        await persist(jobs);return;
      }
      if(await bridge.invokeMethod<bool>('desktopBatchProgressSave',{
        'index':index,'state':job.state,'output':job.output,'error':job.error,
      })!=true)throw StateError(tr('Could not save batch queue'));
    }
    try{
      await persist(jobs);
      for(var index=0;index<jobs.length;index++){
        final job=jobs[index];
        if(job.state!='Queued')continue;
        if(!mounted)return;
        if(stopMode!=null)break;
        if(job.catalogIdentity!=widget.identity){
          setState((){job.state='Failed';job.error='Catalogue changed; add the image again with the current look.';});
          await checkpoint(index);acknowledge(job);continue;
        }
        setState((){job.state='Rendering';job.error='';});
        // Persist before work; a crash cannot silently become a completed item.
        await checkpoint(index);
        if(!mounted)return;
        if(stopMode!=null){setState(()=>job.state='Queued');break;}
        final requestId='${DateTime.now().microsecondsSinceEpoch}-${++requestSequence}';
        activeRequestId=requestId;
        final clock=Stopwatch()..start();activeClock=clock;
        try{
          final output=await bridge.invokeMethod<String>('renderBatchItem',
            {'source':job.source,'folder':job.folder,'recipe':job.recipe,'requestId':requestId,if(job.outputStem!=null)'outputStem':job.outputStem});
          if(!mounted)return;
          if(output==null&&stopMode=='cancel'){
            setState(()=>job.state='Cancelled');
          }else{
            if(output==null||output.isEmpty)throw StateError('Export not acknowledged');
            // A cancellation racing the commit must not discard a real output.
            setState((){job.state='Completed';job.output=output;
              durations.add(math.max(1,clock.elapsedMilliseconds));});
          }
        }catch(e){
          if(!mounted)return;
          setState((){job.state='Failed';job.error=e is StateError&&e.message=='Export not acknowledged'?e.message:e.toString();});
        }finally{activeRequestId=null;clock.stop();activeClock=null;}
        await checkpoint(index);acknowledge(job);
      }
      if(!mounted)return;
      if(stopMode!=null){
        setState((){
          // Freeze the final stop decision before persisting the queue.
          processing=false;
          for(final job in jobs){
            if(job.state=='Queued')job.state=stopMode=='pause'?'Paused':'Cancelled';
          }
        });
        await persist(jobs);
        if(mounted&&stopMode=='pause'&&jobs.any((j)=>j.state=='Paused')){
          pausedStatus=true;taskbar('paused');
        }
      }else if(runProcessed==total){
        // Only a natural, nonempty run with acknowledged terminal outcomes
        // can notify. Notification delivery is optional, not export success.
        unawaited(DesktopNotifications.batchCompleted(currentLanguage.code,hadErrors:runFailures>0));
      }
    }catch(e){if(mounted)setState(()=>problem=e.toString());}
    finally{
      etaTimer?.cancel();etaTimer=null;activeClock=null;
      if(!pausedStatus)taskbar('clear');
      if(mounted)setState((){working=false;processing=false;stopMode=null;});
    }
  }
  @override Widget build(BuildContext context){
    final complete=jobs.where((j)=>j.state=='Completed').length;
    final queued=jobs.where((j)=>j.state=='Queued').length;
    final paused=jobs.where((j)=>j.state=='Paused').length;
    final failed=jobs.where((j)=>j.state=='Failed').length;
    final eta=desktopBatchRemainingMs(durations,queued,active:jobs.any((j)=>j.state=='Rendering'),
      activeElapsedMs:activeClock?.elapsedMilliseconds??0);
    final theme=Theme.of(context);
    Widget commandGroup(String key,List<Widget> children)=>Wrap(
      key:ValueKey(key),spacing:_WinSpace.related,runSpacing:_WinSpace.micro,
      crossAxisAlignment:WrapCrossAlignment.center,children:children);
    // Keep run controls, configuration and queue housekeeping distinct even
    // when they wrap. No operation is hidden in a menu or changes enablement.
    final toolbar=Wrap(key:const ValueKey('windows-batch-toolbar'),
      spacing:_WinSpace.group,runSpacing:_WinSpace.related,
      crossAxisAlignment:WrapCrossAlignment.center,children:[
      commandGroup('windows-batch-run-commands',[
        FilledButton.icon(key:const ValueKey('windows-batch-add'),onPressed:working||loading||problem!=null?null:add,
          icon:const _StudioIcon(Icons.add),label:Text(tr('Choose photos'))),
        FilledButton.tonal(onPressed:working||loading||problem!=null||queued+paused==0?null:run,
          child:Text(tr(paused>0?'Resume batch':'Start batch'))),
        if(processing)TextButton(onPressed:stopMode==null?()=>stop('pause'):null,
          child:Text(tr('Pause after current image'))),
        if(processing||paused>0||queued>0)TextButton(
          onPressed:loading||problem!=null?null:processing?stopMode=='cancel'?null:()=>stop('cancel'):working?null:cancelPaused,
          child:Text(tr('Cancel batch'))),
        if(stopMode!=null)Text(tr(stopMode=='pause'?'Pausing after current image':'Cancelling'),
          style:theme.textTheme.bodySmall),
      ]),
      commandGroup('windows-batch-config-commands',[
        TextButton(onPressed:idle&&jobs.any(pending)?renameBatch:null,child:Text(tr('Batch rename'))),
        TextButton(onPressed:idle&&presets.isNotEmpty?managePresets:null,child:Text(tr('Export presets'))),
      ]),
      commandGroup('windows-batch-queue-commands',[
        if(failed>0)TextButton(onPressed:idle&&jobs.any((j)=>j.state=='Failed'&&j.catalogIdentity==widget.identity)?
          ()=>changeQueue(retryFailed:true):null,child:Text(tr('Retry failed'))),
        TextButton(onPressed:idle&&complete>0?()=>changeQueue():null,child:Text(tr('Clear completed'))),
        if(jobs.isNotEmpty)TextButton(onPressed:idle?()=>changeQueue(all:true):null,child:Text(tr('Clear all'))),
      ]),
    ]);
    final queueStatus=Column(key:const ValueKey('windows-batch-status'),
      mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(loading?tr('Checking…'):problem!=null&&jobs.isEmpty?tr('Unavailable'):
          '$complete / ${jobs.length} ${tr('Completed')} · $queued ${tr('Queued')}${paused>0?' · $paused ${tr('Paused')}':''}${failed>0?' · $failed ${tr('Failed')}':''}',
          style:theme.textTheme.labelMedium?.copyWith(color:theme.colorScheme.onSurface)),
        if(processing)Text(eta==null?tr('Estimating remaining time…'):
          '${tr("Estimated time remaining")}: ${desktopBatchEta(eta)}',
          style:theme.textTheme.bodySmall,key:const ValueKey('windows-batch-eta')),
      ]);
    final header=<Widget>[
      if(loading)const LinearProgressIndicator(),
      if(problem!=null&&jobs.isNotEmpty)Padding(padding:const EdgeInsets.all(12),child:Text(problem!)),
      DecoratedBox(decoration:BoxDecoration(color:theme.colorScheme.surfaceContainerLow,
        border:Border(bottom:BorderSide(color:theme.colorScheme.outlineVariant))),
        child:Padding(padding:const EdgeInsets.symmetric(horizontal:_WinSpace.panel,vertical:_gap),
          child:LayoutBuilder(builder:(ctx,box){
            final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
            if(box.maxWidth>=900*scale)return Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
              Expanded(child:toolbar),const SizedBox(width:12),
              ConstrainedBox(constraints:BoxConstraints(maxWidth:280*scale),child:queueStatus),
            ]);
            return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              toolbar,const SizedBox(height:4),queueStatus,
            ]);
          }))),
      if(jobs.isNotEmpty)LinearProgressIndicator(value:complete/jobs.length,minHeight:3),
    ];
    Widget emptyQueue(){
      final colors=theme.colorScheme;
      final error=problem!=null;
      final label=loading?tr('Checking…'):error?tr('Unavailable'):tr('Choose photos');
      return Center(child:Padding(padding:_WinSpace.pageInsets,child:ConstrainedBox(
        constraints:const BoxConstraints(maxWidth:340),
        child:Semantics(liveRegion:true,container:true,
          child:Column(key:ValueKey(loading?'windows-batch-loading':error?'windows-batch-error':'windows-batch-empty'),
            mainAxisSize:MainAxisSize.min,children:[
              ExcludeSemantics(child:_StudioIcon(
                loading?Icons.hourglass_top:error?Icons.error_outline:Icons.photo_library_outlined,
                size:32,color:highContrast?colors.onSurface:error?colors.error:colors.onSurfaceVariant)),
              const SizedBox(height:_WinSpace.related),
              Text(label,textAlign:TextAlign.center,style:theme.textTheme.titleMedium),
              if(error)...[
                const SizedBox(height:_WinSpace.related),
                Text(problem!,textAlign:TextAlign.center,style:theme.textTheme.bodyMedium),
              ],
            ])))));
    }
    Widget jobTile(int i,{required bool compact}){
      final job=jobs[i],name=job.source.split(RegExp(r'[/\\]')).last;
      final destination=job.output.isEmpty?job.folder:job.output;
      final wrapPaths=compact||MediaQuery.textScalerOf(context).scale(16)>20.8;
      final detail=Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(profileLabel(job),style:theme.textTheme.labelMedium?.copyWith(color:theme.colorScheme.onSurface)),
        Tooltip(message:destination,child:Text(destination,key:ValueKey('windows-batch-destination-$i'),
          style:theme.textTheme.bodySmall,
          maxLines:wrapPaths?null:1,overflow:wrapPaths?null:TextOverflow.ellipsis)),
        if(job.output.isEmpty&&job.outputStem!=null)Text('${job.outputStem}.png',style:theme.textTheme.bodySmall),
        if(job.error.isNotEmpty)Text(tr(job.error),style:theme.textTheme.bodySmall?.copyWith(color:theme.colorScheme.error)),
      ]);
      final actions=<Widget>[
        Padding(padding:const EdgeInsets.symmetric(vertical:4),child:DecoratedBox(
          decoration:BoxDecoration(color:theme.colorScheme.surfaceContainerHighest,borderRadius:_desktopControlRadius),
          child:Padding(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),
            child:Text(tr(job.state),style:theme.textTheme.labelMedium)))),
        if(editable(job))PopupMenuButton<String>(
          tooltip:tr('Batch job actions'),enabled:idle,
          itemBuilder:(_)=>[
            PopupMenuItem(value:'profile',child:Text(tr('Change profile'))),
            PopupMenuItem(value:'preset',enabled:presets.length<16,child:Text(tr('Save export preset'))),
          ],
          onSelected:(action)=>action=='profile'?changeProfile(job):savePreset(job),
        ),
        if(job.state=='Completed'&&job.output.isNotEmpty)IconButton(
          tooltip:tr('Reveal in Explorer'),icon:const _StudioIcon(Icons.folder_open),
          onPressed:()async{
            try{if(await WindowsFileActions.revealExport(job.output))return;}catch(_){}
            if(mounted)notice(context,tr('Could not reveal export'));
          }),
        if(['Failed','Interrupted','Cancelled'].contains(job.state))TextButton(
          onPressed:working||problem!=null||job.catalogIdentity!=widget.identity?null:()=>retry(job),
          child:Text(tr('Queue retry'))),
      ];
      return ListTile(key:ValueKey('windows-batch-job-$i'),dense:!compact,
        contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:4),
        minLeadingWidth:24,horizontalTitleGap:_gap,
        leading:job.state=='Rendering'?const SizedBox.square(dimension:24,child:CircularProgressIndicator()):
          _StudioIcon(job.state=='Completed'?Icons.check_circle_outline:
            job.state=='Failed'||job.state=='Interrupted'?Icons.error_outline:Icons.schedule,size:20),
        title:Tooltip(message:name,child:Text(name,key:ValueKey('windows-batch-name-$i'),
          maxLines:wrapPaths?null:1,overflow:wrapPaths?null:TextOverflow.ellipsis,
          style:theme.textTheme.titleSmall)),
        subtitle:compact?Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          detail,Wrap(spacing:_gap,runSpacing:_gap,crossAxisAlignment:WrapCrossAlignment.center,children:actions),
        ]):detail,
        trailing:compact?null:Row(mainAxisSize:MainAxisSize.min,children:actions));
    }
    return PopScope(canPop:!working,child:Scaffold(
      appBar:AppBar(title:Text(tr('Batch processing')),centerTitle:false,
        toolbarHeight:_WinSpace.toolbarHeight(context),actions:[
        if(!working&&!loading&&MediaQuery.sizeOf(context).width>=760)
          widget.studio.desktopDestinations(false,const [],page:'Batch',leave:(id){
            if(mounted&&!working)Navigator.pop(context,id);
          }),
      ]),
      body:SafeArea(child:LayoutBuilder(builder:(ctx,box){
        final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
        // When magnified controls would fill the window, allow the toolbar
        // and virtualized jobs to scroll together. Stack each job's status
        // and actions beneath its details rather than squeezing the filename.
        final compact=box.maxHeight<360||box.maxHeight<250*scale||box.maxWidth<400*scale;
        if(compact)return CustomScrollView(key:const PageStorageKey('batch-compact'),slivers:[
          SliverToBoxAdapter(child:Column(children:header)),
          if(jobs.isEmpty)SliverToBoxAdapter(child:emptyQueue())
          else SliverList(delegate:SliverChildBuilderDelegate((ctx,i)=>jobTile(i,compact:true),childCount:jobs.length)),
        ]);
        return Column(children:[...header,
          Expanded(child:jobs.isEmpty?emptyQueue():ListView.builder(
            key:const PageStorageKey('batch-list'),itemCount:jobs.length,itemBuilder:(ctx,i)=>jobTile(i,compact:false))),
        ]);
      }))));
  }
}
