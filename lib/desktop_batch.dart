// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Desktop-local queue; never added to the shared portable workspace.
class DesktopBatchJob {
  final String source,folder,catalogIdentity;
  final Map<String,num> recipe;
  String state,output,error;
  DesktopBatchJob(this.source,this.folder,this.catalogIdentity,Map<String,num> recipe,
    {this.state='Queued',this.output='',this.error=''}) : recipe=Map.unmodifiable(recipe);
  Map<String,Object> toJson()=>{'source':source,'folder':folder,'catalog':catalogIdentity,
    'recipe':recipe,'state':state,'output':output,'error':error};
  static DesktopBatchJob fromJson(Map data){
    final source=data['source'],folder=data['folder'],identity=data['catalog'];
    final recipe=data['recipe'],state=data['state'],output=data['output'],error=data['error'];
    if(source is! String||source.isEmpty||folder is! String||folder.isEmpty||
        identity is! String||recipe is! Map||recipe.isEmpty||
        !recipe.entries.every((e)=>e.key is String&&e.value is num&&(e.value as num).isFinite)||
        !['Queued','Rendering','Completed','Failed','Interrupted','Paused','Cancelled'].contains(state)||
        output is! String||error is! String)throw const FormatException('Invalid batch job');
    return DesktopBatchJob(source,folder,identity,Map<String,num>.from(recipe),
      state:state=='Rendering'?'Interrupted':state as String,output:output,
      error:state=='Rendering'?'Previous run interrupted; check destination before retrying.':error);
  }
}

List<DesktopBatchJob> readDesktopBatchQueue(String? json){
  if(json==null)return [];
  final data=jsonDecode(json);
  if(data is! Map||data['version']!=1||data['jobs'] is! List||
      (data['jobs'] as List).length>256)throw const FormatException('Invalid batch queue');
  return [for(final row in data['jobs'])DesktopBatchJob.fromJson(row as Map)];
}
String encodeDesktopBatchQueue(List<DesktopBatchJob> jobs)=>jsonEncode({
  'version':1,'jobs':[for(final job in jobs)job.toJson()]});

extension _DesktopBatch on _StudioState {
  Future<void> desktopBatchWorkspace({List<String>? sources})async{
    if(!_desktop||!desktopCommandsAvailable||busy||catalog.isEmpty)return;
    final recipe={...(values.isEmpty?defaults:values),'zoom':1.0,'x':0,'y':0,'rotation':0,'flip':0}
      ..removeWhere((k,v)=>k.startsWith('@'));
    final identity=jsonEncode([catalog['Profile'],catalog['Color'],catalog['Dither'],
      catalog['Mono'],catalog['autoIdentity'],catalog['derivativeBaseIdentity']]);
    setState(()=>openingTransfer=true);
    try{
      await openPage<void>(context,_DesktopBatchWorkspace(recipe,identity,sources),
        conserveMotion:motionConserve,waitForExit:true);
    }finally{if(mounted)setState(()=>openingTransfer=false);}
  }
}

class _DesktopBatchWorkspace extends StatefulWidget{
  final Map<String,num> recipe;
  final String identity;
  final List<String>? sources;
  const _DesktopBatchWorkspace(this.recipe,this.identity,this.sources);
  @override State<_DesktopBatchWorkspace> createState()=>_DesktopBatchWorkspaceState();
}
class _DesktopBatchWorkspaceState extends State<_DesktopBatchWorkspace>{
  List<DesktopBatchJob> jobs=[];
  bool loading=true,working=false,processing=false;
  String? stopMode,activeRequestId;
  int requestSequence=0;
  String? problem;
  @override void initState(){super.initState();restore();}
  Future<void> restore()async{
    try{
      final rows=readDesktopBatchQueue(await bridge.invokeMethod<String>('desktopBatchQueue'));
      if(!mounted)return;
      setState(()=>jobs=rows);
    }catch(e){if(mounted)setState(()=>problem=e.toString());}
    finally{if(mounted)setState(()=>loading=false);}
    if(!mounted||problem!=null||widget.sources==null)return;
    final sources=widget.sources!;
    if(sources.length+jobs.length>256){
      notice(context,tr('Queue is limited to 256 images'));return;
    }
    final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(tr('Import image folder')),
      content:Text('${sources.length} ${tr("Photos")} · ${tr("Choose an output folder to add these photos to the batch queue.")}'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Choose folder'))),
      ]));
    if(mounted&&confirmed==true)await add(sources:sources);
  }
  Future<void> persist(List<DesktopBatchJob> rows)async{
    if(await bridge.invokeMethod<bool>('saveDesktopBatchQueue',encodeDesktopBatchQueue(rows))!=true)
      throw StateError('Could not save batch queue');
  }
  Future<void> add({List<String>? sources})async{
    if(working||loading||problem!=null)return;
    setState(()=>working=true);
    try{
      final paths=sources??await bridge.invokeListMethod<String>('chooseBatchPhotos');
      if(paths==null||paths.isEmpty||!mounted)return;
      if(paths.length+jobs.length>256)throw StateError('Queue is limited to 256 images');
      final folder=await bridge.invokeMethod<String>('chooseFolder');
      if(folder==null||folder.isEmpty||!mounted)return;
      final next=[...jobs,for(final path in paths)DesktopBatchJob(path,folder,widget.identity,widget.recipe)];
      await persist(next);
      if(mounted)setState(()=>jobs=next);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>working=false);}
  }
  Future<void> clearFinished()async{
    if(working||loading||problem!=null)return;
    setState(()=>working=true);
    try{
      final next=jobs.where((j)=>j.state=='Queued'||j.state=='Paused').toList();
      await persist(next);
      if(mounted)setState(()=>jobs=next);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>working=false);}
  }
  Future<void> retry(DesktopBatchJob job)async{
    if(working||loading||problem!=null||job.catalogIdentity!=widget.identity||
        !['Failed','Interrupted','Cancelled'].contains(job.state))return;
    setState(()=>working=true);
    try{
      final replacement=DesktopBatchJob(job.source,job.folder,job.catalogIdentity,job.recipe);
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
      catch(e){if(mounted)notice(context,'Could not interrupt current render; cancelling remaining images after it finishes.');}
    }
  }
  Future<void> cancelPaused()async{
    if(working||loading||problem!=null)return;
    setState(()=>working=true);
    try{
      final next=[for(final job in jobs)
        if(job.state=='Paused'||job.state=='Queued')
          DesktopBatchJob(job.source,job.folder,job.catalogIdentity,job.recipe,state:'Cancelled')
        else job];
      await persist(next);
      if(mounted)setState(()=>jobs=next);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>working=false);}
  }
  Future<void> run()async{
    if(working||loading||problem!=null)return;
    setState((){working=true;processing=true;stopMode=null;
      for(final job in jobs){if(job.state=='Paused')job.state='Queued';}});
    try{
      await persist(jobs);
      for(final job in jobs.where((j)=>j.state=='Queued')){
        if(!mounted)return;
        if(stopMode!=null)break;
        if(job.catalogIdentity!=widget.identity){
          setState((){job.state='Failed';job.error='Catalogue changed; add the image again with the current look.';});
          await persist(jobs);continue;
        }
        setState((){job.state='Rendering';job.error='';});
        // Persist before work; a crash cannot silently become a completed item.
        await persist(jobs);
        if(!mounted)return;
        if(stopMode!=null){setState(()=>job.state='Queued');break;}
        final requestId='${DateTime.now().microsecondsSinceEpoch}-${++requestSequence}';
        activeRequestId=requestId;
        try{
          final output=await bridge.invokeMethod<String>('renderBatchItem',
            {'source':job.source,'folder':job.folder,'recipe':job.recipe,'requestId':requestId});
          if(!mounted)return;
          if(output==null&&stopMode=='cancel'){
            setState(()=>job.state='Cancelled');
          }else{
            if(output==null||output.isEmpty)throw StateError('Export not acknowledged');
            // A cancellation racing the commit must not discard a real output.
            setState((){job.state='Completed';job.output=output;});
          }
        }catch(e){
          if(!mounted)return;
          setState((){job.state='Failed';job.error=e.toString();});
        }finally{activeRequestId=null;}
        await persist(jobs);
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
      }
    }catch(e){if(mounted)setState(()=>problem=e.toString());}
    finally{if(mounted)setState((){working=false;processing=false;stopMode=null;});}
  }
  @override Widget build(BuildContext context){
    final complete=jobs.where((j)=>j.state=='Completed').length;
    final queued=jobs.where((j)=>j.state=='Queued').length;
    final paused=jobs.where((j)=>j.state=='Paused').length;
    return PopScope(canPop:!working,child:Scaffold(
      appBar:AppBar(title:Text(tr('Batch processing'))),
      body:SafeArea(child:Column(children:[
        if(loading)const LinearProgressIndicator(),
        if(problem!=null)Padding(padding:const EdgeInsets.all(12),child:Text(problem!)),
        Padding(padding:const EdgeInsets.all(12),child:Wrap(spacing:10,runSpacing:8,
          crossAxisAlignment:WrapCrossAlignment.center,children:[
          FilledButton.icon(key:const ValueKey('windows-batch-add'),onPressed:working||loading||problem!=null?null:add,
            icon:const _StudioIcon(Icons.add),label:Text(tr('Choose photos'))),
          FilledButton.tonal(onPressed:working||loading||problem!=null||queued+paused==0?null:run,
            child:Text(tr(paused>0?'Resume batch':'Start batch'))),
          if(processing)TextButton(onPressed:stopMode==null?()=>stop('pause'):null,
            child:Text(tr('Pause after current image'))),
          if(processing||paused>0||queued>0)TextButton(
            onPressed:loading||problem!=null?null:processing?stopMode=='cancel'?null:()=>stop('cancel'):working?null:cancelPaused,
            child:Text(tr('Cancel batch'))),
          if(stopMode!=null)Text(tr(stopMode=='pause'?'Pausing after current image':'Cancelling')),
          TextButton(onPressed:working||loading||problem!=null||jobs.every((j)=>j.state=='Queued'||j.state=='Paused')?null:clearFinished,
            child:Text(tr('Clear finished'))),
          Text('$complete / ${jobs.length} ${tr('Completed')} · $queued ${tr('Queued')}${paused>0?' · $paused ${tr('Paused')}':''}'),
        ])),
        if(jobs.isNotEmpty)LinearProgressIndicator(value:complete/jobs.length),
        Expanded(child:jobs.isEmpty?Center(child:Text(tr('Choose photos'))):ListView.builder(
          itemCount:jobs.length,itemBuilder:(_,i){
            final job=jobs[i],name=job.source.split(RegExp(r'[/\\]')).last;
            return ListTile(key:ValueKey('windows-batch-job-$i'),
              leading:job.state=='Rendering'?const SizedBox.square(dimension:24,child:CircularProgressIndicator()):
                _StudioIcon(job.state=='Completed'?Icons.check_circle_outline:
                  job.state=='Failed'||job.state=='Interrupted'?Icons.error_outline:Icons.schedule),
              title:Text(name,maxLines:1,overflow:TextOverflow.ellipsis),
              subtitle:Text([job.output.isEmpty?job.folder:job.output,if(job.error.isNotEmpty)job.error].join('\n')),
              trailing:Row(mainAxisSize:MainAxisSize.min,children:[
                Text(tr(job.state)),
                if(job.state=='Completed'&&job.output.isNotEmpty)IconButton(
                  tooltip:tr('Reveal in Explorer'),icon:const _StudioIcon(Icons.folder_open),
                  onPressed:()async{
                    try{if(await WindowsFileActions.revealExport(job.output))return;}catch(_){}
                    if(mounted)notice(context,tr('Could not reveal export'));
                  }),
                if(['Failed','Interrupted','Cancelled'].contains(job.state))TextButton(
                  onPressed:working||problem!=null||job.catalogIdentity!=widget.identity?null:()=>retry(job),
                  child:Text(tr('Queue retry'))),
              ]));
          })),
      ]))));
  }
}
