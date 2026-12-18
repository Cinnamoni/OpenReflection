part of 'main.dart';

typedef _Edit=Map<String,num>;

extension _Workbench on _StudioState {
  void step(bool forward){
    final from=forward?future:history,to=forward?history:future;
    if(from.isEmpty)return;
    to.add({...values});values=from.removeLast();
    render();
  }

  String get ideaKey=>jsonEncode([project,values['Color']==0,
    for(final e in values.entries)if(_framing.contains(e.key)||e.key.startsWith('@'))e.value]);

  Future<void> prepareIdeas(int ticket)async{
    final key=ideaKey;
    try{
      final rows=await bridge.invokeListMethod<dynamic>('smartImage');
      if(!mounted||ticket!=generation||rows==null||rows.length<3)return;
      final presets=<_Edit>[];
      for(final index in [0,2,1]){
        final row=rows[index] as Map;
        final profile=(catalog['Profile'] as List).indexOf(row['profile']);
        final modes=catalog[row['profile']=='Manga'?'Mono':'Dither'] as List;
        final ink=(catalog['Color'] as List).indexOf(index==2?'Vivid 6':row['color']);
        final method=modes.indexOf(index==1?'Adaptive ordered':'Adaptive regional');
        presets.add({...values,for(final key in sliders.keys)if(row[key] is num)key:row[key] as num,
          'Profile':math.max(0,profile),'Dither':index==0?0:math.max(0,method),'PC-98':0,
          if(values['Color']!=0&&ink>=0)'Color':ink,
          if(index==0)'Saturation':100,
          if(index==2&&row['profile']!='Manga')'Saturation':((row['Saturation']??100) as num).toInt()+12,
          if(index==1)...{'Clarity':4,'Sharpness':10,'Strength':100}
        });
      }
      setState((){ideas=presets;suggested=-1;});
      for(final edit in presets){
        if(!mounted||generation!=ticket)return;
        final bytes=await thumbnail(edit);
        if(!mounted||generation!=ticket)return;
        if(bytes!=null)setState(()=>miniatures[jsonEncode(edit)]=bytes);
      }
      double high=double.negativeInfinity;
      int winner=-1;
      for(int i=0;i<presets.length;i++){
        if(!mounted||generation!=ticket)return;
        final score=await bridge.invokeMethod<num>('scorePreview',presets[i]);
        if(score!=null&&score.isFinite&&score>high){winner=i;high=score.toDouble();}
      }
      if(mounted&&generation==ticket)setState((){suggested=winner;ideasFor=key;});
    }on PlatformException{/* Auto is still available for a manual retry. */}
  }
  Future<Uint8List?> thumbnail(_Edit edit)async{
    final key=jsonEncode(edit);
    if(miniatures.containsKey(key))return miniatures[key];
    final epoch=project;
    final result=await bridge.invokeMethod<Uint8List>('optionPreview',{...edit,'previewWidth':120,'projectId':epoch});
    if(result!=null&&mounted&&project==epoch){
      if(miniatures.length>=48)miniatures.remove(miniatures.keys.first);
      miniatures[key]=result;
    }
    return result;
  }
  Widget recommendations()=>Row(children:[
    for(int i=0;i<3;i++)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),
      child:Builder(builder:(_){
        final bytes=ideas.length==3?miniatures[jsonEncode(ideas[i])]:null;
        final name=tr((proEdit?['Faithful','Vivid','Smooth']:['Natural','Vibrant','Smooth'])[i]);
        final best=i==suggested&&ideasFor==ideaKey;
        return Semantics(button:true,hint:best?tr('Recommended'):null,
          child:Material(color:surface,clipBehavior:Clip.antiAlias,
            shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),
              side:BorderSide(color:best?accent:Colors.white24,width:best?2:1)),
            child:InkWell(onTap:ideas.length!=3?null:()=>change({...ideas[i],
              for(final k in _framing)if(values.containsKey(k))k:values[k]!}),
              child:Stack(fit:StackFit.expand,children:[
                if(bytes!=null)Image.memory(bytes,fit:BoxFit.cover,excludeFromSemantics:true)
                else const _LoadingTile(),
                const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(
                  begin:Alignment.topCenter,end:Alignment.bottomCenter,
                  colors:[Colors.transparent,Colors.black87],stops:[.35,1]))),
                if(best)Positioned(right:4,top:4,child:Tooltip(message:tr('Recommended'),
                  child:const CircleAvatar(radius:10,backgroundColor:accent,child:Icon(Icons.star,size:15,color:Colors.black)))),
                Align(alignment:Alignment.bottomCenter,child:Padding(padding:const EdgeInsets.all(5),
                  child:FittedBox(fit:BoxFit.scaleDown,child:Text(name,style:const TextStyle(
                    fontSize:14,fontWeight:FontWeight.w600,color:Colors.white))))),
              ]))));
      }))),
  ]);
  Future<void> refreshProjects()async{
    try{
      final rows=await bridge.invokeListMethod<dynamic>('projects');
      if(mounted)setState(()=>projects=rows??[]);
    }on PlatformException catch(e){error(e);}
  }
  Future<void> saveProject({bool image=false})async{
    if(project.isEmpty||original==null||original!.length<4)return;
    final id=project,epoch=original![3],ticket=generation;
    final state=jsonEncode({'edit':values,'past':history,'future':future,'pin':referenceSettings,'split':split});
    try{
      final thumb=image?await thumbnail({...values}):null;
      if(!mounted||id!=project||ticket!=generation)return;
      await bridge.invokeMethod('saveProject',{'id':id,'epoch':epoch,'state':state,'thumb':thumb});
    }on PlatformException catch(e){error(e);}
  }
  Future<void> resumeProject(String id)async{
    if(picking)return;
    setState(()=>picking=true);
    try{
      final state=jsonDecode((await bridge.invokeMethod<String>('openProject',id))!) as Map;
      final input=await bridge.invokeMethod<List>('source');
      if(!mounted)return;
      _Edit read(Map data)=>restoreEdit(data,defaults,catalog);
      List<_Edit> snapshots(dynamic rows)=>rows is List?
        rows.whereType<Map>().take(30).map(read).toList():<_Edit>[];
      final edit=read(state['edit'] as Map);
      final past=snapshots(state['past']),redo=snapshots(state['future']);
      optionCache.clear();original=input;project=id;values=edit;
      history..clear()..addAll(past);
      future..clear()..addAll(redo);
      reference=null;referenceSettings=null;ideas=[];miniatures.clear();
      split=state['split'] is num?(state['split'] as num).clamp(0,1).toDouble():.5;
      if(state['pin'] is Map){
        final pin=read(state['pin']);
        try{reference=await bridge.invokeMethod<Uint8List>('inkProof',pin);}
        on PlatformException{reference=null;}
        if(reference!=null)referenceSettings=pin;
      }
      if(!mounted)return;
      editing=true;folded=false;tab='Frame';texture=null;proof=null;render(immediate:true);
    }catch(e){error(e);}finally{if(mounted)setState(()=>picking=false);}
  }
  Future<void> projectAction(String id,String action)async{
    if(action=='delete'){
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:Text(tr('Delete project?')),content:Text(tr('The photo in your gallery stays unchanged.')),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          TextButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Delete')))]));
      if(ok!=true)return;
    }
    try{
      if(action=='delete'){await bridge.invokeMethod('removeProject',id);tags.remove(id);await bridge.invokeMethod('projectTags',jsonEncode(tags));}
      else{await bridge.invokeMethod('copyProject',{'id':id,'next':DateTime.now().microsecondsSinceEpoch.toString()});}
      await refreshProjects();
    }catch(e){error(e);}
  }
  Future<void> home()async{
    await saveProject(image:true);
    if(!mounted)return;
    setState((){project='';values={};history.clear();future.clear();reference=null;referenceSettings=null;
      original=null;texture=null;proof=null;ideas=[];miniatures.clear();editing=false;});
    await refreshProjects();await load();
  }
  Widget dashboard(BuildContext context)=>ListView(padding:const EdgeInsets.symmetric(vertical:12),children:[
    if(projects.isEmpty)Container(height:158,alignment:Alignment.center,
      decoration:BoxDecoration(borderRadius:_panelRadius,gradient:LinearGradient(
        colors:[Theme.of(context).colorScheme.primaryContainer,Theme.of(context).colorScheme.secondaryContainer])),
      child:Icon(Icons.photo_library_outlined,size:72,color:Theme.of(context).colorScheme.onPrimaryContainer)),
    if(projects.isEmpty)Padding(padding:const EdgeInsets.only(top:18),child:Text(tr('Choose a photo to preview it on E Ink.'),
      textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleMedium)),
    const SizedBox(height:12),
    FilledButton.icon(style:FilledButton.styleFrom(minimumSize:const Size(0,62)),onPressed:picking?null:catalog.isEmpty?load:pick,
      icon:const Icon(Icons.add_photo_alternate_outlined),label:Text(tr('Choose photo'))),
    const SizedBox(height:14),
    group([
      if(projects.isNotEmpty)rowTile(Icons.play_circle_outline,tr('Continue editing'),picking?null:()=>resumeProject(projects.first[0])),
      rowTile(Icons.dashboard_outlined,tr('Create collage'),picking||catalog.isEmpty?null:()async{
        if(await openPage<bool>(context,const LayoutEditor())==true&&mounted)await newPhoto();
      }),
    ]),
    if(projects.isNotEmpty)...[
      Row(children:[Expanded(child:Text(tr('Recent projects'),style:Theme.of(context).textTheme.titleMedium)),
        TextButton(onPressed:()async{final id=await openPage<String>(context,_ProjectsPage(projects,tags));
          if(!mounted)return;await refreshProjects();if(mounted&&id!=null)await resumeProject(id);},child:Text(tr('Manage')))]),
      const SizedBox(height:10),
      SizedBox(height:226,child:ListView.separated(scrollDirection:Axis.horizontal,
        itemCount:projects.length,separatorBuilder:(_,i)=>const SizedBox(width:12),
        itemBuilder:(ctx,i){
          final row=projects[i] as List;
          final date=DateTime.fromMillisecondsSinceEpoch(row[1]);
          return SizedBox(width:154,child:Material(color:Theme.of(context).colorScheme.surface,borderRadius:BorderRadius.circular(18),
            clipBehavior:Clip.antiAlias,child:InkWell(onTap:()=>resumeProject(row[0]),child:Column(children:[
              Expanded(child:Stack(fit:StackFit.expand,children:[
                if(row[2]!=null)Image.memory(row[2],fit:BoxFit.cover)else const Icon(Icons.photo_outlined),
                Positioned(right:3,top:3,child:Material(shape:const CircleBorder(),color:Colors.black54,
                  child:PopupMenuButton<String>(onSelected:(s)=>projectAction(row[0],s),itemBuilder:(_)=>[
                    PopupMenuItem(value:'copy',child:Text(tr('Duplicate'))),
                    PopupMenuItem(value:'delete',child:Text(tr('Delete')))]))),
              ])),
              Padding(padding:const EdgeInsets.all(8),child:Text(tags[row[0]]?['name']??MaterialLocalizations.of(context).formatShortDate(date),
                maxLines:1,overflow:TextOverflow.ellipsis)),
            ]))));
        })),
      const SizedBox(height:18),
    ],
    if(proEdit&&looksBank.isNotEmpty)...[
      Text(tr('Favourite looks'),style:Theme.of(context).textTheme.titleMedium),
      Wrap(spacing:8,children:[for(final name in looksBank.keys)ActionChip(label:Text(name),
        onPressed:()=>pick(look:Map<String,num>.from(looksBank[name])))])
    ],
    Text(tr('Projects are saved on this device.'),style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant)),
  ]);
}

extension _EditingTools on _StudioState {
  Future<void> local()async{
    final bytes=await snapshot();
    if(!mounted||bytes==null)return;
    final result=await openPage<_Edit>(context,_Selective({...values},bytes));
    if(!mounted||result==null)return;
    remember();values=result;render();
  }
  Future<void> simulation()async{
    final selected={...values};
    final choice=await showModalBottomSheet<_Edit>(context:context,showDragHandle:true,useSafeArea:true,
      builder:(ctx)=>StatefulBuilder(builder:(_,update)=>SingleChildScrollView(
        padding:const EdgeInsets.fromLTRB(18,0,18,30),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(tr('Frame simulation'),style:Theme.of(ctx).textTheme.titleLarge),
          Text(tr('Preview only · Uses camera measurements when available')),
          for(final key in ['light','distanceSim'])...[
            const SizedBox(height:16),Text(tr(key=='light'?'Lighting':'Viewing distance')),
            Wrap(spacing:6,children:[for(int k=0;k<4;k++)ChoiceChip(showCheckmark:false,
              label:Text(tr((key=='light'?['Daylight','Warm','Cool','Dim']:['Pixels','60 cm','1 m','2 m'])[k])),
              selected:(selected[key]??0)==k,onSelected:(_)=>update(()=>selected[key]=k))]),
          ],
          FilledButton(onPressed:()=>Navigator.pop(ctx,{...selected,'paper':1}),child:Text(tr('Preview on frame'))),
          TextButton(onPressed:()=>Navigator.pop(ctx,{...selected,'paper':0}),child:Text(tr('Turn off'))),
        ]))));
    if(mounted&&choice!=null)change(choice);
  }

  String describeStage(_Edit a,_Edit b){
    for(final key in ['Profile','Color','Dither','Texture','Filter']){
      if(a[key]!=b[key]){
        final names=catalog[key=='Dither'&&catalog['Profile'][b['Profile']]=='Manga'?'Mono':key] as List;
        return '${sectionName(key)} · ${optionName(key,names[b[key]!.toInt()],proEdit)}';
      }
    }
    for(final k in {...a.keys,...b.keys}){
      if(a[k]==b[k])continue;
      if(k.startsWith('@'))return tr('Selective');
      if(k.startsWith('mix'))return tr('Mixer');
      if(_framing.contains(k))return tr(['light','paper','distanceSim'].contains(k)?'Frame simulation':'Frame');
      return '${sectionName(k)} · ${a[k]??"–"} → ${b[k]??"–"}';
    }
    return tr('Edit');
  }
  Future<void> timeline()async{
    final all=[...history,{...values},...future.reversed];
    final current=history.length;
    final labels=[for(int i=0;i<all.length;i++)'${i+1} · ${i==0?tr("Start"):describeStage(all[i-1],all[i])}'];
    final choice=await showModalBottomSheet<int>(context:context,isScrollControlled:true,useSafeArea:true,
      showDragHandle:true,builder:(_)=>_OptionBrowser(tr('History'),labels,current,(i)=>all[i]));
    if(choice==null||choice==current||!mounted)return;
    final action=await showModalBottomSheet<String>(context:context,showDragHandle:true,builder:(ctx)=>
      SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
        rowTile(Icons.history,tr('Restore'),()=>Navigator.pop(ctx,'restore')),
        rowTile(Icons.compare,tr('Compare with current'),()=>Navigator.pop(ctx,'compare')),
        rowTile(Icons.copy,tr('Branch into new project'),()=>Navigator.pop(ctx,'branch')),
      ])));
    if(!mounted||action==null)return;
    if(action=='compare'){
      final a=await bridge.invokeMethod<Uint8List>('inkProof',all[choice]),b=await snapshot();
      if(!mounted||a==null||b==null)return;
      final result=await openPage<int>(context,_ProofPair(a,b,labels[choice],labels[current],allowSwap:false));
      if(!mounted||result!=0)return;
    }
    if(action=='branch'){
      await saveProject(image:true);
      if(!mounted)return;
      final next=DateTime.now().microsecondsSinceEpoch.toString();
      try{await bridge.invokeMethod('copyProject',{'id':project,'next':next});}
      catch(e){error(e);return;}
      if(!mounted)return;
      project=next;
    }
    history..clear()..addAll(all.take(choice));
    future..clear()..addAll(all.skip(choice+1).toList().reversed);
    values={...all[choice]};render();
  }
}
