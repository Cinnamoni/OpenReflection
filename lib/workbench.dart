part of 'main.dart';

typedef _Edit=Map<String,num>;

extension _Workbench on _StudioState {
  void step(bool forward){
    if(autoLocked)return;
    final next=_edits.step(values,forward:forward);
    if(next==null)return;
    values=next;
    render(direction:forward?1:-1);
  }

  String get ideaKey=>jsonEncode([project,values['Color']==0,
    for(final e in values.entries)if(_framing.contains(e.key)||e.key.startsWith('@'))e.value]);

  Future<void> prepareIdeas(int ticket)async{
    final key=ideaKey;
    try{
      final rows=await bridge.invokeListMethod<dynamic>('smartImage');
      if(!canSuggest||ticket!=generation||rows==null||rows.length<3)return;
      final presets=<_Edit>[];
      for(final index in [0,2,1]){
        final row=rows[index] as Map;
        final profile=(catalog['Profile'] as List).indexOf(row['profile']);
        final modes=catalog[row['profile']=='Manga'?'Mono':'Dither'] as List;
        final ink=(catalog['Color'] as List).indexOf(row['color']);
        final method=modes.indexOf(index==1?'Adaptive ordered':'Adaptive');
        presets.add(suggestionRecipe(catalog,{...values,for(final key in sliders.keys)if(row[key] is num)key:row[key] as num,
          'Profile':math.max(0,profile),'Dither':index==0?0:math.max(0,method),'PC-98':0,
          if(values['Color']!=0&&ink>=0)'Color':ink,
          if(index==0)'Saturation':100,
          if(index==2&&row['profile']!='Manga')'Saturation':((row['Saturation']??100) as num).toInt()+12,
          if(index==1)...{'Clarity':4,'Sharpness':10,'Strength':100}
        }));
      }
      setState((){ideas=presets;suggested=-1;});
      double high=double.negativeInfinity;
      int winner=-1;
      for(int i=0;i<presets.length;i++){
        if(!canSuggest||generation!=ticket)return;
        final score=await bridge.invokeMethod<num>('scorePreview',{...presets[i],'previewChannel':'ideas'});
        if(score!=null&&score.isFinite&&score>high){winner=i;high=score.toDouble();}
      }
      if(canSuggest&&generation==ticket)setState((){suggested=winner;ideasFor=key;});
    }on PlatformException{/* Auto is still available for a manual retry. */}
  }
  Future<Uint8List?> thumbnail(_Edit edit)async{
    final key=jsonEncode(edit);
    if(miniatures.containsKey(key))return miniatures[key];
    final epoch=project;
    final result=await bridge.invokeMethod<Uint8List>('optionPreview',{...edit,'previewWidth':120,'projectId':epoch});
    // A failed encoding is not a reusable preview. It must not reach
    // Image.memory in context help or replace the live editor proof.
    if(result==null||result.isEmpty)return null;
    if(mounted&&project==epoch){
      if(miniatures.length>=48)miniatures.remove(miniatures.keys.first);
      miniatures[key]=result;
    }
    return result;
  }
  Future<void> refreshProjects()async{
    if(!mounted)return;
    final request=++projectRefreshEpoch;
    setState((){projectsLoading=true;projectsFailed=false;});
    try{
      final rows=await bridge.invokeListMethod<dynamic>('projects',true);
      if(rows==null)throw StateError('Missing project index');
      if(mounted&&request==projectRefreshEpoch)setState((){
        projects=List<dynamic>.of(rows);
        final ids=rows.map((row)=>row[0]).toSet();
        tags.removeWhere((id,_)=>!ids.contains(id));
        if(_desktop)desktopTabs.removeWhere((id,_)=>id!=project&&!ids.contains(id));
      });
    }catch(_){
      // A failed index read is not an empty library. Retain any prior rows
      // and give the user an explicit retry instead of a transient error.
      if(mounted&&request==projectRefreshEpoch)setState(()=>projectsFailed=true);
    }finally{
      if(mounted&&request==projectRefreshEpoch)setState(()=>projectsLoading=false);
    }
  }
  // One debounced write per settled edit. Render completion supplies the
  // thumbnail, so saving never creates a second dither/render request.
  Future<bool> saveProject({bool flush=false})async{
    _saves.cancel();
    if(project.isEmpty||original==null||original!.length<4)return true;
    // A late acknowledgement cannot clear a newer edit or a different tab.
    final revision=_desktop?++desktopSaveRevision:0;
    final owner=project;
    void notice(String label){
      if(!_desktop)return;
      scheduleMicrotask((){
        if(mounted&&revision==desktopSaveRevision&&owner==project){
          desktopSaveNotice.value=(owner,label);
        }
      });
    }
    notice(flush?'Saving…':'Unsaved changes');
    if(!flush){
      _saves.debounce((){
        if(!mounted)return;
        if(busy||dragging){saveProject();return;}
        saveProject(flush:true);
      });
      return true;
    }
    final id=project,epoch=original![3],key='$id/$epoch';
    // Reuse identical history fragments. Capture values before awaiting prior writes.
    final state='{"edit":${_saves.encodeEdit(values)},"past":[${history.map(_saves.encodeEdit).join(',')}],'
        '"auto":${jsonEncode(suggestionState(savedSuggestions))},"bookmarks":[${checkpoints.map(_saves.encodeEdit).join(',')}],"future":[${future.map(_saves.encodeEdit).join(',')}],"pin":${jsonEncode(referenceSettings)},"split":${jsonEncode(split)}}';
    final renderTicket=generation;
    var thumb=thumbnailGeneration==renderTicket?completedThumbnail:null;
    final token=thumbnailGeneration==renderTicket?thumbnailToken:null;
    // Snapshot synchronously and serialize writes; a later flush waits for
    // all earlier writes before replacing the native source.
    final saved=await _saves.save(key,state,()async{
      if(thumb==null&&token!=null){
        try{
          // A previous flush may already have encoded the same thumbnail.
          thumb=thumbnailToken==token?completedThumbnail:null;
          thumb??=await bridge.invokeMethod<Uint8List>('projectPreviewThumbnail',token);
          if(mounted&&thumbnailGeneration==renderTicket&&thumbnailToken==token){
            completedThumbnail=thumb;
          }
        }catch(_){/* Save the edit even if thumbnail encoding is unavailable. */}
      }
      return thumb;
    },(changedThumb)async{
      try{
        return await bridge.invokeMethod<bool>('saveProject',{
          'id':id,'epoch':epoch,'state':state,'thumb':changedThumb})==true;
      }catch(e){error(e);return false;}
    });
    notice(saved?'Saved':'Save failed');
    return saved;
  }
  Future<List> _readWorkingSource()async{
    final input=await bridge.invokeMethod<List>('source');
    if(input==null||input.length<3||input[0] is! int||
        input[1] is! int||input[2] is! int||input[1]<=0||input[2]<=0)
      throw StateError('Invalid working image');
    return input;
  }
  Future<bool?> _retryOpen(String title,String detail){
    if(_desktop)return _motionActionDialog<bool>(context,(ctx){
      final theme=Theme.of(ctx);
      return DesktopFormDialog(title:tr(title),width:420,
        content:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          ExcludeSemantics(child:_StudioIcon(Icons.error_outline,
            color:theme.colorScheme.error,size:_WinSpace.icon)),
          const SizedBox(width:_WinSpace.related),
          Expanded(child:Text(tr(detail),key:const ValueKey('windows-open-retry-detail'),
            style:theme.textTheme.bodyMedium)),
        ]),
        actions:[
          TextButton(key:const ValueKey('windows-open-retry-cancel'),autofocus:true,
            onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
          FilledButton(key:const ValueKey('windows-open-retry-confirm'),
            onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Retry'))),
        ]);
    },conserveMotion:motionConserve);
    return showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(tr(title)),content:Text(tr(detail)),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Retry'))),
      ]));
  }
  Future<bool> _retryPhotoImport(String detail)async{
    if(!mounted)return false;
    // Loading is suspended while the user decides whether to retry.
    if(receivingShared)setState(()=>sharedImportPaused=true);
    try{
      return await _retryOpen('Could not open photo',detail)==true;
    }finally{
      if(mounted&&receivingShared)setState(()=>sharedImportPaused=false);
    }
  }
  // Prepare the complete working copy before mutating any editor state.
  // A failed source or edit read must never start a render/autosave.
  Future<({List input,_Edit edit,List<_Edit> past,List<_Edit> redo,List<_Edit> bookmarks,
      _AutoResults? suggestions,_Edit? pin,Uint8List? reference,double split})> _readProjectForResume(String id)async{
    final saved=await bridge.invokeMethod<String>('openProject',id);
    if(saved==null||saved.isEmpty)throw StateError('Missing saved project');
    final state=jsonDecode(saved) as Map;
    final input=await _readWorkingSource();
    _Edit read(Map data)=>restoreEdit(data,defaults,catalog);
    List<_Edit> snapshots(dynamic rows)=>rows is List?
      rows.whereType<Map>().take(30).map(read).toList():<_Edit>[];
    final edit=read(state['edit'] as Map);
    final past=snapshots(state['past']),redo=snapshots(state['future']);
    final divider=state['split'] is num?(state['split'] as num).clamp(0,1).toDouble():.5;
    _Edit? pin;
    Uint8List? proof;
    // A failed optional comparison image must not prevent opening the edit.
    if(mounted&&state['pin'] is Map){
      try{
        pin=read(state['pin']);
        final result=await bridge.invokeMethod<Uint8List>('inkProof',pin);
        if(_comparisonPngIntact(result))proof=result;
      }catch(_){/* The saved edit remains usable without the optional A/B preview. */}
    }
    return (suggestions:readSuggestions(state['auto'],this),input:input,edit:edit,past:past,redo:redo,bookmarks:snapshots(state['bookmarks']).take(12).toList(),pin:pin,reference:proof,split:divider);
  }
  Future<void> saveAndroidPresentation()async{
    try{
      await bridge.invokeMethod<void>('androidPresentation',jsonEncode({
        'version':1,'id':project,'pro':proEdit,'tab':tab,'section':section,
        'adjust':adjust,'drawer':drawerLevel,'zoom':inspectionZoom,
        'x':inspectionPan.dx,'y':inspectionPan.dy,
      }));
    }catch(_){/* Optional UI memory must never block a project save. */}
  }

  Future<Map?> readAndroidPresentation(String id)async{
    try{
      final raw=await bridge.invokeMethod<String>('androidPresentation');
      if(raw==null||raw.length>1024)return null;
      final data=jsonDecode(raw);
      if(data is Map&&id.isNotEmpty&&data['version'] is int&&data['version']==1&&data['id']==id&&data['pro']==proEdit)return data;
    }catch(_){/* Missing or incompatible local state. */}
    return null;
  }

  void restoreAndroidPresentation(Map data){
    final group=data['section'],tool=data['tab'],key=data['adjust'],level=data['drawer'];
    final zoom=data['zoom'],x=data['x'],y=data['y'];
    if(group is! String||!_sections.contains(group)||level is! int||level<0||level>2||
        zoom is! num||!zoom.isFinite||zoom<1||zoom>10||
        x is! num||y is! num||!x.isFinite||!y.isFinite)return;
    if(tool=='Adjust'){
      if(key is! String||!sliders.containsKey(key)||!commands(group).contains(key)||reason(key)!=null)return;
      sliderSection=group;adjust=key;
    }else if(group=='Looks'){
      if(!const ['Profile','Filter','Texture'].contains(tool)||catalog[tool] is! List||(catalog[tool] as List).isEmpty)return;
    }else if(tool!=group||group=='Adjust'){
      return;
    }
    tab=tool;drawerLevel=level;
    if(group!='Frame'){
      inspectionZoom=zoom.toDouble();
      inspectionPan=inspectionClamp(Offset(x.toDouble(),y.toDouble()),inspectionZoom);
    }
  }

  Future<void> resumeProject(String id,{bool fromHome=false})async{
    if(picking||homeAwaitingProof)return;
    setState((){picking=true;homeNavigationRequest=fromHome;});
    try{
      if(!await saveProject(flush:true)){
        if(mounted)notice(context,tr('Could not save project. Please try again.'));
        return;
      }
      while(mounted){
        ({List input,_Edit edit,List<_Edit> past,List<_Edit> redo,List<_Edit> bookmarks,
          _AutoResults? suggestions,_Edit? pin,Uint8List? reference,double split}) loaded;
        try{loaded=await _readProjectForResume(id);}
        catch(_){
          if(!mounted)return;
          final retry=await _retryOpen('Could not open project',
            'Try opening this saved project again. Your library has not changed.');
          if(retry!=true){
            // The native source may already have changed before metadata
            // failed. A tab switch cannot expose the previous edit on it.
            if(_desktop&&!fromHome&&project.isNotEmpty)await restoreAfterFailedReplacement();
            return;
          }
          continue;
        }
        if(!mounted)return;
        final presentation=_desktop?null:await readAndroidPresentation(id);
        if(!mounted)return;
        optionCache.clear();resetInspection();original=loaded.input;project=id;resetAndroidPanelMemory();homeOpenedProject=fromHome?id:null;
        homeAwaitingProof=fromHome&&!hasTexture;homeDecodeTicket++;values=loaded.edit;
        checkpoints..clear()..addAll(loaded.bookmarks);
        history..clear()..addAll(loaded.past);
        future..clear()..addAll(loaded.redo);
        reference=loaded.reference;referenceSettings=loaded.pin;ideas=[];miniatures.clear();
        split=loaded.split;
        editing=true;folded=false;tab=_desktop?'Adjust':'Frame';texture=null;proof=null;
        if(_desktop)sliderSection='Adjust';
        if(presentation!=null)restoreAndroidPresentation(presentation);
        render(immediate:true);
        savedSuggestions=autoResults=loaded.suggestions;
        return;
      }
    }catch(e){error(e);}finally{if(mounted)setState((){picking=false;homeNavigationRequest=false;});}
  }
  Future<void> projectAction(String id,String action,{Future<dynamic>? menuExit})async{
    if(picking||busy||projectsLoading||projectsFailed)return;
    setState(()=>picking=true);
    try{
      if(const ['delete','name','album'].contains(action)){
        await menuExit;
        if(!mounted||!foreground||editing||returningHome||ModalRoute.isCurrentOf(context)!=true||
            !projects.any((row)=>row[0]==id))return;
      }
      if(action=='delete'){
        final ok=await _motionActionDialog<bool>(context,(ctx)=>AlertDialog(
        title:Text(tr('Delete project?')),content:Text(tr(tags[id]?['star']==true?'This includes favourite projects. Saved images remain available.':'The photo in your gallery stays unchanged.')),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          TextButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Delete')))]),
          conserveMotion:motionConserve);
        if(ok!=true||!mounted)return;
      }
      if(action=='name'||action=='album'){
        if(await _editProjectMetadata(context,tags,id,action,conserveMotion:motionConserve)&&mounted)setState((){});
        return;
      }
      if(action=='star'){
        await _saveProjectField(tags,id,'star',tags[id]?['star']==true?null:true);
        if(mounted)setState(()=>savedShelfVersion++);
        return;
      }
      if(action=='delete'){
        final removed=await bridge.invokeMethod<Object>('removeProject',id);
        if(removed!=true&&removed is! String)throw StateError('Project not removed');
        if(removed is String&&mounted)_undoLibraryRemoval(context,[removed],()async{
          await load();if(mounted)await refreshProjects();
        });
        if(!mounted)return;
        setState((){projects.removeWhere((row)=>row[0]==id);tags.remove(id);});
        try{
          if(await bridge.invokeMethod('projectTags',jsonEncode(tags))==false)
            throw StateError('Could not update project labels');
        }catch(_){if(mounted)notice(context,tr('Projects removed, but their labels could not be updated.'));}
      }
      else if(action=='copy'){await bridge.invokeMethod('copyProject',{'id':id,'next':DateTime.now().microsecondsSinceEpoch.toString()});}
      else{return;}
      await refreshProjects();
    }catch(e){
      if(!mounted)return;
      if(action=='name'||action=='album'||action=='star')notice(context,tr('Could not save project. Please try again.'));
      else if(action=='delete')notice(context,tr('Could not delete project. Please try again.'));
      else error(e);
    }finally{if(mounted)setState(()=>picking=false);}
  }
  Future<void> finishEditing()async{
    if(!editing||finishingEditor||returningHome||openingTransfer||picking||autoLocked)return;
    // A second finger or Back can finish editing while the original-photo
    // hold or pixel loupe is still active. Never carry that transient overlay
    // into Ready, even if the original gesture is removed before releasing.
    endHold();
    setState(()=>finishingEditor=true);
    final id=project;
    try{
      // Settle an interrupted crop before capturing the state to save.
      if(dragging||snap.isAnimating)render();
      while(mounted&&editing&&project==id){
        final ticket=generation,edit={...values},pin=referenceSettings,divider=split;
        if(!await saveProject(flush:true)){
          if(mounted&&editing&&project==id)notice(context,tr('Could not save project. Please try again.'));
          return;
        }
        if(!mounted||!editing||project!=id)return;
        // A gesture or already queued edit can finish while the save is pending.
        // Never leave the editor on acknowledgment of an older snapshot.
        if(ticket!=generation||!mapEquals(edit,values)||!mapEquals(pin,referenceSettings)||divider!=split)continue;
        setState(()=>editing=false);
        return;
      }
    }finally{if(mounted)setState(()=>finishingEditor=false);}
  }
  Future<void> home()async{
    if(autoLocked||returningHome||openingTransfer||picking||finishingEditor||values.isEmpty)return;
    setState(()=>returningHome=true);
    try{
      if(analysing)cancelAuto();
      // As with Done, stop an active crop/snap and save the settled geometry.
      // Otherwise Home can persist a transient overscroll that Fill clamps
      // only when the project is reopened.
      if(dragging||snap.isAnimating)render();
      if(!await saveProject(flush:true)){
        if(mounted)notice(context,tr('Could not save project. Please try again.'));
        return;
      }
      if(!mounted)return;
      final sourceEpoch=original!=null&&original!.length>3?original![3] as int:null;
      await leaveSavedEditor(sourceEpoch,animateReturn:true);
    }finally{if(mounted)setState((){returningHome=false;homeReturnPrepared=false;homeReturnMotion=null;});}
  }
  // Only call after the current project has been saved. An import failure
  // can leave the native source unknown, in which case do not release by
  // the old epoch or try to save the old edit onto the replacement.
  Future<void> leaveSavedEditor(int? sourceEpoch,{bool animateReturn=false})async{
    // Do not let an in-flight preview or delayed autosave restore the editor
    // after navigating home. The source and current edit were saved first.
    final wasFailed=failed;
    invalidate();
    _saves.cancel();
    if(animateReturn){
      // Rendering is cancelled, but the last painted proof/texture remains
      // live. Reconcile the Home index and preferences before showing it.
      setState((){busy=false;failed=wasFailed;homeShelf=0;});
      await refreshProjects();
      if(!mounted)return;
      await load();
      if(!mounted)return;
      // A failed hardware/preferences read can replace the Studio route.
      // In that case skip the visual handoff and just retire the saved edit.
      if(hardware!=null&&hardware!=''&&!startupFailed){
        final motion=Completer<void>();
        setState((){homeReturnPrepared=true;homeReturnMotion=motion;});
        await motion.future;
        if(!mounted)return;
        homeReturnMotion=null;
      }
    }
    setState((){savedSuggestions=null;project='';homeOpenedProject=null;homeAwaitingProof=false;homeDecodeTicket++;values={};checkpoints.clear();history.clear();future.clear();reference=null;referenceSettings=null;
      original=null;texture=null;proof=null;ideas=[];miniatures.clear();optionCache.clear();editing=false;homeShelf=0;
      completedThumbnail=null;_saves.forget();
      thumbnailGeneration=-1;thumbnailToken=null;
      // Review, Lab and export routes can add saved images while editing.
      savedShelfVersion++;
      busy=false;failed=false;dragging=false;gpu=false;});
    if(_desktop)desktopStopLivePreview();
    // The saved project is authoritative; no reason to retain its decoded
    // image, native proof buffers or editor textures while browsing Home.
    if(sourceEpoch!=null)try{
      await bridge.invokeMethod<bool>('releaseSource',sourceEpoch);
    }on PlatformException{/* Older hosts can keep their working source. */}
    on MissingPluginException{/* Compatible with an older native bridge. */}
    if(!animateReturn){await refreshProjects();await load();}
  }
  Future<void> restoreAfterFailedReplacement()async{
    final id=project;
    if(!mounted||id.isEmpty||values.isEmpty)return;
    // The successful picker already changed the host's source, even if the
    // subsequent source metadata request failed. Reload the saved original
    // before exposing Ready/Send or permitting edits on it.
    try{
      final saved=await bridge.invokeMethod<String>('openProject',id);
      if(saved==null||saved.isEmpty)throw StateError('Missing saved project');
      final input=await _readWorkingSource();
      if(!mounted||project!=id)return;
      original=input;texture=null;proof=null;miniatures.clear();optionCache.clear();
      render(immediate:true);
    }catch(_){
      if(!mounted||project!=id)return;
      // The previous project was flushed before the picker. If restoring it
      // also fails, return to the library rather than expose a stale proof.
      await leaveSavedEditor(null);
      if(mounted)notice(context,tr('Could not open project'));
    }
  }
  Future<void> createCollage({List<String>? desktopInputs})async{
    if(picking||busy||catalog.isEmpty)return;
    setState(()=>picking=true);
    try{
      List? photos;
      if(desktopInputs!=null){
        if(!await saveProject(flush:true)||!mounted)return;
        photos=await bridge.invokeMethod<List>('photosPaths',desktopInputs);
        if(photos==null||photos.length!=desktopInputs.length||!mounted)return;
      }
      if(await openPage<bool>(context,LayoutEditor(catalog:catalog,initialPhotos:photos,conserveMotion:motionConserve))==true&&mounted)await newPhoto();
    }catch(e){error(e);}finally{if(mounted)setState(()=>picking=false);}
  }
  Future<void> openSavedPhoto(bool stars,String name)async{
    if(picking||busy)return;
    setState((){picking=true;homeNavigationRequest=true;});
    try{
      final revision=savedShelfVersion;
      final bytes=await _readSavedPhoto(context,{'name':name,'stars':stars});
      if(mounted&&bytes!=null){
        // Decode the selected raster while Home is still visible. The
        // whole review page then takes the existing directional slide.
        bool decoded=true;
        await precacheImage(MemoryImage(bytes),context,onError:(_,__)=>decoded=false);
        if(!mounted||ModalRoute.isCurrentOf(context)!=true||!foreground||editing)return;
        if(!decoded){notice(context,tr('Preview unavailable'));return;}
        await openPage(context,Review(bytes,'Saved photo',
          conserveMotion:motionConserve,
          onLibraryChanged:(){if(mounted)setState(()=>savedShelfVersion++);}),
          conserveMotion:motionConserve,sideTransition:true);
      }
      if(mounted&&revision!=savedShelfVersion)await load();
    }catch(e){if(mounted)error(e);}
    // Returning without starring/sending preserves both the shelf and its
    // cached previews, even after a failed read or a cancelled retry.
    finally{if(mounted)setState((){picking=false;homeNavigationRequest=false;});}
  }
  Widget dashboard(BuildContext context)=>LayoutBuilder(builder:(ctx,box){
    final theme=Theme.of(context);
    // The entire outgoing Home is touch/focus locked by the handoff.
    // Keep its chrome visually steady instead of dimming every tile and
    // label in the frame before it leaves.
    final enabled=(homeVisualReady||(!picking&&!busy&&!homeAwaitingProof))&&!catalog.isEmpty&&(!returningHome||homeReturnPrepared);
    final projectEnabled=enabled&&!projectsLoading&&!projectsFailed;
    final scale=MediaQuery.textScalerOf(context).scale(16)/16;
    // A wide Windows window still has room for its two-pane workspace at
    // larger text sizes. Grow the navigation rail, reserving artwork width,
    // rather than replacing the entire grid with the compact horizontal shelf.
    final largeText=math.max(0.0,scale-1.3);
    final desktopRailWidth=272.0+160*largeText;
    final desktopWide=_desktop&&math.min(box.maxWidth,2400.0)>=920+160*largeText&&
      box.maxHeight>=420+140*largeText;
    // Wide touch screens can retain their artwork pane at larger text too.
    // Grow the creation rail with the same space requirement, never at the
    // expense of the complete 600 px minimum artwork shelf.
    final touchRailWidth=224.0+160*largeText;
    final expandedTouch=!_desktop&&math.min(box.maxWidth,1200.0)>=840+160*largeText&&
      box.maxHeight>=420+140*largeText;
    final shortTouch=!_desktop&&box.maxHeight<520&&box.maxWidth>=620&&scale<=1.3;
    final cap=desktopWide?2400.0:expandedTouch?1200.0:shortTouch?1000.0:700.0;
    final inset=math.max(0.0,(box.maxWidth-cap)/2);
    final width=math.min(cap,box.maxWidth);
    // On short, wide screens keep creation controls beside the artwork,
    // rather than making users scroll past them to reach the library.
    final splitLayout=desktopWide||expandedTouch||width>=620&&box.maxHeight<520&&
      MediaQuery.textScalerOf(context).scale(16)<=20.8;
    final railWidth=desktopWide?desktopRailWidth:expandedTouch?touchRailWidth:math.min(224.0,width*.34);
    final libraryWidth=splitLayout?width-railWidth-16:width;
    // Always fit complete portrait cards; avoid a clipped third/fourth
    // picture at wider sizes and overflow at very narrow sizes.
    final sizes=desktopWide?(_desktopLibraryThumbnailSizes[this]??=<int,DesktopLibraryThumbnailSize>{}):null;
    final size=sizes?[homeShelf]??DesktopLibraryThumbnailSize.standard;
    final gridWidth=desktopWide?libraryWidth-_WinSpace.panel:libraryWidth;
    final columns=desktopWide?size.columns(gridWidth,scale,gap:_artworkGap):
      expandedTouch&&libraryWidth>=860?5:libraryWidth>=650?4:libraryWidth>=510?3:libraryWidth>=260?2:1;
    final tileWidth=(gridWidth-_artworkGap*(columns-1))/columns;
    Widget fill(Widget child)=>desktopWide?Expanded(child:child):child;
    final decodeWidth=(tileWidth*MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1,360).toInt();
    Future<void> manage()async{
      if(await libraryManager(legacyFallback:true)||!mounted)return;
      final id=await openPage<String>(context,_ProjectsPage(projects,tags,projectPreviews));
      if(!mounted)return;
      setState(()=>savedShelfVersion++);
      if(id=='library'){await libraryManager();return;}
      if(id!=null){
        // Manage already holds the selected ID. Re-indexing every saved
        // project here delays the editor and disables Home unnecessarily.
        // A successful open refreshes the library on the next return home.
        await resumeProject(id);
        if(!mounted||editing)return;
      }
      // Back without opening, or a cancelled/failed open: reconcile the
      // authoritative index now, retaining the existing retry behavior.
      await refreshProjects();
    }
    final VoidCallback? continueProject=projectEnabled&&projects.isNotEmpty?
      ()=>resumeProject(projects.first[0],fromHome:true):null;
    final resumeLabel=projects.isEmpty?tr('Continue editing'):
      '${tr('Continue editing')}: ${_projectTitle(projects.first,tags)}';
    final resumeButton=TextButton.icon(
      key:const ValueKey('home-continue-project'),
      onPressed:continueProject,
      icon:projects.isEmpty?const _StudioIcon(Icons.play_circle_outline,size:20):
        ClipRRect(borderRadius:BorderRadius.circular(6),child:SizedBox(width:30,height:40,
          child:projectPreviews.browse(projects.first,decodeWidth,original:true,enabled:projectEnabled))),
      label:Text(tr('Continue editing'),semanticsLabel:_desktop?resumeLabel:null));
    final resume=Align(alignment:AlignmentDirectional.centerStart,
      // Name the actual destination without adding text to the artwork.
      // On desktop, retain the TextButton's own focus and action semantics;
      // the tooltip also names the project for pointer users.
      child:_desktop?Tooltip(message:resumeLabel,excludeFromSemantics:true,
        child:resumeButton):Semantics(
        key:const ValueKey('android-home-continue-semantics'),
        container:true,button:true,enabled:continueProject!=null,
        label:resumeLabel,
        excludeSemantics:true,onTap:continueProject,child:resumeButton));
    final commands=desktopWide?desktopCommands():const <DesktopCommand>[];
    Widget quick(String id,IconData icon){
      final command=commands.firstWhere((entry)=>entry.id==id);
      // Use the resolved registry label just like the menu and palette.
      final label=command.label;
      // The Home handoff blocks input above this rail. Keep its resting
      // colours and shortcut widths while the editor releases its surface.
      final binding=DesktopShortcutBindings.token(command.shortcut);
      final hint=desktopShortcutsRestored&&binding!=DesktopShortcutBindings.off?binding:null;
      final available=enabled&&(homeVisualReady||command.enabled);
      // At accessibility text sizes a remapped shortcut can occupy much of
      // this rail. Let the command label and chord use the same full line
      // instead of making the label wrap in the remaining sliver of space.
      // The chord itself is a stable left-to-right keyboard token.
      final stackedHint=hint!=null&&scale>1.3;
      final shortcut=hint==null?null:Text(hint,style:theme.textTheme.labelSmall,
        textDirection:TextDirection.ltr,textAlign:Directionality.of(context)==TextDirection.rtl?
          TextAlign.right:TextAlign.left);
      return desktopCommandHint(label,id,ListTile(
        key:ValueKey('windows-home-$id'),dense:true,
        shape:_desktopControlShape,
        contentPadding:_WinSpace.rail,minLeadingWidth:_WinSpace.icon,horizontalTitleGap:_gap,
        leading:_StudioIcon(icon,size:20),title:Text(tr(label)),
        subtitle:stackedHint?shortcut:null,trailing:stackedHint?null:shortcut,
        enabled:available,onTap:available?()=>desktopExecuteCommand(command):null),
        enabled:available);
    }
    Widget favouriteLook(String name,double? availableWidth){
      final VoidCallback? choose=enabled?()=>pick(look:Map<String,num>.from(looksBank[name])):null;
      // Each saved look starts the same import workflow as before. On Windows
      // it is an alternate command, so inherit desktop command geometry and
      // the focus outline instead of using a touch-style chip.
      if(_desktop)return OutlinedButton(key:ValueKey('windows-home-look-$name'),
        onPressed:choose,child:Text(name));
      return ActionChip(onPressed:choose,label:Builder(builder:(ctx){
        final inherited=DefaultTextStyle.of(ctx),chip=ChipTheme.of(ctx);
        // RawChip otherwise imposes a single-line fading label. Bound its
        // initial measurement as well as its final layout so long user names
        // can grow vertically. The default horizontal label inset can shrink
        // with text scale; reserve its largest value to avoid a second wrap
        // after the chip has computed its content height.
        final inset=(chip.padding??const EdgeInsets.all(8)).horizontal+
          (chip.labelPadding??const EdgeInsets.symmetric(horizontal:8)).horizontal;
        return ConstrainedBox(constraints:BoxConstraints(maxWidth:math.max(1.0,availableWidth!-inset)),
          child:DefaultTextStyle(style:inherited.style,textAlign:inherited.textAlign,
            softWrap:true,overflow:TextOverflow.clip,child:Text(name)));
      }));
    }
    Widget favouriteLooks([double? availableWidth])=>Wrap(
      key:_desktop?const ValueKey('windows-home-favourite-looks'):null,
      spacing:_gap,runSpacing:_desktop?_gap:0,
      children:[for(final name in looksBank.keys)favouriteLook(name,availableWidth)]);
    final looks=<Widget>[
      if(looksBank.isNotEmpty)...[
        SizedBox(height:_desktop?_gap:10),
        Text(tr('Favourite looks'),style:theme.textTheme.titleMedium),
        _desktop?favouriteLooks():LayoutBuilder(builder:(_,box)=>favouriteLooks(box.maxWidth)),
      ],
    ];
    Widget homeHeading(String label,String id){
      final title=Text(tr(label),key:ValueKey(id),style:theme.textTheme.titleLarge);
      // The frame selector may wrap to another line. Give each heading
      // its own toolbar minimum so neither depends on adjacent actions.
      return desktopWide?ConstrainedBox(constraints:const BoxConstraints(minHeight:_WinSpace.toolbar),
        child:Align(widthFactor:1,heightFactor:1,alignment:AlignmentDirectional.centerStart,child:title)):title;
    }
    Widget frameChooser(String name){
      final VoidCallback? choose=enabled?()async{
        if(await openPage<bool>(context,_FramePicker(current:hardware))==true&&mounted)await load();
      }:null;
      // Match the chooser's translated Frame hardware heading rather
      // than the editor's separate Frame simulation adjustment command.
      // Keep the compact status and the button's own focus/action.
      final simulationLabel='${tr('Frame hardware')}: ${tr(name)}';
      final button=TextButton.icon(onPressed:choose,
        icon:const _StudioIcon(Icons.photo_size_select_actual_outlined,size:16),
        label:Text(tr(name),style:theme.textTheme.bodySmall,
          semanticsLabel:_desktop?simulationLabel:null));
      if(_desktop)return Tooltip(message:simulationLabel,excludeFromSemantics:true,child:button);
      // The visible hardware name is a compact status, but the same control
      // also opens the chooser. State that action independently of the glyph.
      return Semantics(key:const ValueKey('android-home-frame-chooser'),
        container:true,button:true,enabled:enabled,
        label:'${tr('Choose your frame')}: ${tr(name)}',
        excludeSemantics:true,onTap:choose,
        child:Tooltip(message:tr('Choose your frame'),child:button));
    }
    final creation=<Widget>[
        Wrap(spacing:_desktop?_gap:10,runSpacing:_desktop?_gap:3,crossAxisAlignment:WrapCrossAlignment.center,children:[
          homeHeading('Create','home-create-heading'),
          if(_frames[hardware]!=null)frameChooser(_frames[hardware]!),
        ]),
        SizedBox(height:_desktop?_gap:10),
        homeActions(context),
        if(desktopWide)...[
          SizedBox(height:_desktop?_gap:10),
          quick('folder',Icons.folder_open_outlined),
          quick('paste',Icons.content_paste_outlined),
          quick('batchWorkspace',Icons.layers_outlined),
          const Divider(height:_inset),
          quick('library',Icons.photo_library_outlined),
          quick('settings',Icons.settings_outlined),
        ],
        if(splitLayout&&homeShelf==0&&projects.isNotEmpty)...[
          const SizedBox(height:8),resume,
        ],
        if(desktopWide)...looks,
    ];
    final VoidCallback? openLibrary=enabled?()=>libraryManager():null;
    // Saved shelves have a distinct View all action and no Recent
    // resume row, leaving room for a full Library heading touch target.
    // Keep the compact populated Recent artwork position unchanged.
    final libraryHeadingContent=ConstrainedBox(constraints:BoxConstraints(
      minHeight:!_desktop&&(splitLayout||homeShelf!=0||projects.isEmpty)?_target:0),
      child:Row(mainAxisSize:MainAxisSize.min,children:[
        Flexible(child:homeHeading('Library','home-library-heading')),
        const _StudioIcon(Icons.chevron_right,size:20)]));
    final libraryHeadingTooltip=desktopCommandTooltip('Manage library','library',enabled:enabled);
    final libraryHeadingAction=_desktop?_WindowsHomeActionButton(
      actionKey:const ValueKey('home-library-heading-action'),
      // The compact fallback loses the wide heading's toolbar height.
      // Keep the full desktop command target without growing the text.
      onTap:openLibrary,tooltip:libraryHeadingTooltip,
      child:ConstrainedBox(constraints:BoxConstraints(minHeight:_WinSpace.commandHeight(context)),
        child:libraryHeadingContent)):
      Tooltip(message:libraryHeadingTooltip,child:InkWell(
        key:const ValueKey('home-library-heading-action'),
        onTap:openLibrary,child:libraryHeadingContent));
    final recentCount=homeShelf==0&&projects.isNotEmpty?_projectCount(projects.length):null;
    Widget projectCount()=>Text(recentCount!,key:const ValueKey('home-project-count'),
      style:theme.textTheme.bodySmall);
    final standardHeading=Wrap(spacing:8,runSpacing:_desktop?_gap:2,crossAxisAlignment:WrapCrossAlignment.center,children:[
      // The heading is a command, not merely text with a gesture. Expose one
      // button node to TalkBack while keeping the visual tooltip and hit area.
      _desktop?libraryHeadingAction:Semantics(
        key:const ValueKey('android-home-library-heading-semantics'),
        container:true,button:true,enabled:enabled,label:tr('Manage library'),
        excludeSemantics:true,onTap:openLibrary,child:libraryHeadingAction),
      if(recentCount!=null)projectCount(),
      if(homeShelf==2&&hardware=='other'&&!_desktop)Text(tr(_otherSentOnly),
        key:const ValueKey('home-direct-sent-only'),style:theme.textTheme.bodySmall),
    ]);
    // In compact Recent the title alone is too short for a touch command.
    // Its existing count and adjacent Manage row already reserve the space
    // for one complete target. Combine title and count without pushing the
    // artwork down; expose the count as the accessible command's value.
    final compactRecentHeading=!_desktop&&!splitLayout&&recentCount!=null;
    final heading=compactRecentHeading?Semantics(
      key:const ValueKey('android-home-library-heading-semantics'),
      container:true,button:true,enabled:enabled,label:tr('Manage library'),
      value:recentCount,excludeSemantics:true,onTap:openLibrary,
      child:Tooltip(message:libraryHeadingTooltip,child:InkWell(
        key:const ValueKey('home-library-heading-action'),onTap:openLibrary,
        child:ConstrainedBox(constraints:const BoxConstraints(minHeight:_target),
          child:Align(alignment:AlignmentDirectional.centerStart,widthFactor:1,heightFactor:1,
            child:Wrap(spacing:8,runSpacing:2,crossAxisAlignment:WrapCrossAlignment.center,
              children:[libraryHeadingContent,projectCount()])))))):standardHeading;
    final Widget? libraryAction=homeShelf==0?
      projects.isEmpty?null:TextButton(onPressed:projectEnabled?manage:null,child:Text(tr('Manage'))):
      TextButton(onPressed:enabled?()async{
        if(await libraryManager(legacyFallback:true)||!mounted)return;
        final cache=homeSavedCaches[homeShelf-1],revision=savedShelfVersion;
        String? selection;
        bool launch=false;
        await openPage<void>(context,LibraryGrid(homeShelf==1,otherDevice:hardware=='other'&&!_desktop,
          manage:(name){
            launch=true;
            if(name!=null)selection=homeShelf==1?'favorite/$name':'sent/$name';
            Navigator.pop(context);
          },
          warmPreviews:()=>cache.warmPreviews(revision),
          onListLoaded:(files){
            if(mounted&&savedShelfVersion==revision&&cache.reconcile(revision,files))setState((){});
          },
          onLibraryChanged:(){if(mounted)setState(()=>savedShelfVersion++);}));
        if(mounted&&launch){await libraryManager(select:selection);}
        else if(mounted&&revision!=savedShelfVersion){await load();}
      }:null,child:Text(tr('View all')));
    final librarySize=desktopWide?PopupMenuButton<DesktopLibraryThumbnailSize>(
      key:const ValueKey('windows-home-size'),tooltip:tr('Size'),enabled:enabled,
      icon:const _StudioIcon(Icons.grid_view_outlined),initialValue:size,
      onSelected:(value)=>setState(()=>sizes![homeShelf]=value),
      itemBuilder:(_)=>[for(final option in DesktopLibraryThumbnailSize.values)
        CheckedPopupMenuItem(value:option,checked:size==option,child:Text(tr(option.label)))]):null;
    final library=<Widget>[
      if(libraryWidth<300||scale>1.3)
        Wrap(spacing:8,runSpacing:_desktop?_gap:0,crossAxisAlignment:WrapCrossAlignment.center,children:[
          heading,if(librarySize!=null)librarySize,if(libraryAction!=null)libraryAction,
        ])
      else Row(children:[Expanded(child:heading),
        if(librarySize!=null)librarySize,if(libraryAction!=null)libraryAction]),
        _HomeLibraryTabs(selected:homeShelf,enabled:enabled,homePalette:true,
          animate:!motionConserve,onSelected:(index){
            if(homeShelf!=index){_studioHaptic();setState(()=>homeShelf=index);}
          }),
        // Use the existing shelf separator for an in-flight Recent
        // refresh, so the resume action and artwork do not jump on return.
        SizedBox(height:_desktop?_gap:10,child:homeShelf==0&&projectsLoading&&projects.isNotEmpty?
          const Align(alignment:Alignment.center,child:LinearProgressIndicator(minHeight:2)):null),
        if(homeShelf!=0)
          fill(_HomeSavedPhotos(studio:this,columns:desktopWide?columns:0,key:ValueKey('saved-$homeShelf-$savedShelfVersion-${homeSavedCaches[homeShelf-1].indexVersion}'),
            stars:homeShelf==1,otherDevice:hardware=='other'&&!_desktop,tileWidth:tileWidth,enabled:enabled,animate:!motionConserve,bookmark:homeBookmarks[homeShelf],
            cache:homeSavedCaches[homeShelf-1],revision:savedShelfVersion,
            onSelect:(name)=>libraryManager(select:homeShelf==1?'favorite/$name':'sent/$name'),
            onPhoto:(name)=>openSavedPhoto(homeShelf==1,name)))
        else...[
          if(projectsFailed)_HomeLibraryMessage(
            key:const ValueKey('home-project-error'),icon:Icons.error_outline,
            title:'Could not load projects',
            detail:projects.isEmpty?'Please try again.':'Showing previously loaded projects. Refresh before editing.',
            retry:projectsLoading?null:refreshProjects),
          if(projectsLoading&&projects.isEmpty)
            fill(_HomeShelfLoading(key:const ValueKey('home-project-loading'),label:'Loading projects',columns:desktopWide?columns:0,
              tileWidth:tileWidth,height:tileWidth*4/3))
          else if(projects.isEmpty&&!projectsFailed)
            desktopWide?Expanded(child:Padding(padding:const EdgeInsetsDirectional.only(end:12,bottom:12),
              child:Material(color:surface,shape:RoundedRectangleBorder(borderRadius:_artworkRadius,
                side:BorderSide(color:_regularHairline)),child:_WindowsHomeActionButton(
                  actionKey:const ValueKey('windows-home-drop'),borderRadius:_artworkRadius,
                  onTap:enabled?pick:null,child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
                    _StudioIcon(Icons.add_photo_alternate_outlined,color:_regularAccentInk,size:44),
                    const SizedBox(height:_inset),
                    Text(tr('Drop photos here'),style:theme.textTheme.titleLarge),
                    const SizedBox(height:_gap),
                    Text(tr('Click to browse or drag photos from File Explorer.'),textAlign:TextAlign.center),
                  ])))))):
            const _HomeLibraryMessage(icon:Icons.history_outlined,title:'No recent projects',
              detail:'New projects appear here after editing.')
          else if(projects.isNotEmpty)...[
            if(projectsFailed)const SizedBox(height:8),
            if(!splitLayout)...[resume,const SizedBox(height:4)],
          fill(_GroupedShelf(studio:this,tab:0,revision:savedShelfVersion,enabled:projectEnabled,
            ids:[for(final row in projects)row[0] as String],
            open:(id)=>resumeProject(id,fromHome:true),
            shelf:(ids,builder)=>_HomeArtworkShelf(columns:desktopWide?columns:0,
            key:ValueKey('recent-shelf-${projects.first[0]}-${projects.first[1]}'),
            storageId:'recent-${projects.first[0]}-${projects.first[1]}',
            ids:ids,bookmark:homeBookmarks[0],
            tileWidth:tileWidth,height:tileWidth*4/3,
            enabled:projectEnabled,animate:!motionConserve,itemBuilder:builder),tile:(ctx,i,openGroup){
              final row=projects[i] as List;
              final String name=_projectTitle(row,tags);
              final starred=tags[row[0]]?['star']==true;
              final VoidCallback? open=projectEnabled?openGroup:null;
              // Match the trailing touch action on saved artwork in either
              // reading direction. Keep desktop context-menu geometry intact.
              final menuOnRight=_desktop||Directionality.of(ctx)==TextDirection.ltr;
              final tile=SizedBox(width:tileWidth,child:Material(color:surface,
                shape:RoundedRectangleBorder(borderRadius:_artworkRadius,side:BorderSide(color:_regularHairline)),
                clipBehavior:Clip.antiAlias,
                child:Stack(fit:StackFit.expand,children:[
                  Semantics(key:ValueKey('home-open-project-${row[0]}'),
                    label:_projectArtworkLabel(name,starred),button:true,enabled:projectEnabled,explicitChildNodes:true,onTap:open,
                    child:InkWell(onTap:open,onLongPress:projectEnabled?()=>libraryManager(select:'project/${row[0]}'):null,excludeFromSemantics:true,
                      child:ColoredBox(color:_interactive,child:_projectArtwork(projectPreviews.browse(row,decodeWidth,original:true,enabled:projectEnabled),starred)))),
                  Positioned(left:menuOnRight?null:0,right:menuOnRight?0:null,bottom:0,
                    child:SizedBox.square(dimension:48,
                    child:_PhotoActionMenu(key:ValueKey('home-project-actions-${row[0]}'),
                      // Identify the specific artwork to a screen reader
                      // without adding a title overlay to the image itself.
                      tooltip:'${tr('Project options')}: $name',
                      enabled:projectEnabled,conserveMotion:motionConserve,
                      icon:_projectActionIcon(Icons.more_vert),
                      onSelected:(s,exit)=>projectAction(row[0],s,menuExit:exit),
                      leadingEntries:(ctx)=>[_projectMenuHeading(ctx,name,tags[row[0]] as Map? ?? const {})],
                      dividerBefore:const {'name','delete'},
                      items:[
                        ('name','Rename'),('album','Set album'),('star',starred?'Unfavourite':'Favourite'),
                        ('copy','Duplicate'),('delete','Delete')]))),
                ])));
              // A compact Windows window still supports secondary click and
              // keyboard context actions. Only the layout changes at the breakpoint.
              if(!_desktop||open==null)return tile;
              return _desktopActions(tile,{
                'Open':open,
                'Rename':()=>projectAction(row[0],'name'),
                'Set album':()=>projectAction(row[0],'album'),
                (starred?'Unfavourite':'Favourite'):()=>projectAction(row[0],'star'),
                'Duplicate':()=>projectAction(row[0],'copy'),
                'Delete':()=>projectAction(row[0],'delete'),
              });
            })),
          ],
        ],
        if(!desktopWide)...[
          ...looks,
          SizedBox(height:_desktop?_gap:10),
          Text(tr(homeShelf==0?'Projects are saved on this device.':'Photos are saved on this device.'),style:theme.textTheme.bodySmall),
        ],
    ];
    if(desktopWide){
      return Padding(key:const ValueKey('home-dashboard'),
        padding:EdgeInsets.symmetric(horizontal:inset,vertical:_inset),
        child:Row(key:const ValueKey('home-landscape-layout'),
          crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            SizedBox(width:railWidth,child:ListView(primary:false,
              key:const PageStorageKey('windows-home-actions'),
              padding:_WinSpace.rail,children:creation)),
            const VerticalDivider(width:16),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:library)),
          ]));
    }
    return ListView(key:const ValueKey('home-dashboard'),
      padding:EdgeInsets.fromLTRB(inset,12,inset,18),children:splitLayout?[
        Row(key:const ValueKey('home-landscape-layout'),
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            SizedBox(width:railWidth,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:creation)),
            const SizedBox(width:16),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:library)),
          ]),
      ]:[...creation,const SizedBox(height:14),...library]);
  });

}

/// A single, compact row rather than three independent wrapping chips.
class _HomeLibraryTabs extends StatefulWidget {
  final int selected;
  final bool enabled,animate,allProjects,homePalette;
  final ValueChanged<int> onSelected;
  const _HomeLibraryTabs({required this.selected,required this.enabled,
    required this.animate,required this.onSelected,this.allProjects=false,this.homePalette=false});
  @override State<_HomeLibraryTabs> createState()=>_HomeLibraryTabsState();
}

class _HomeLibraryTabsState extends State<_HomeLibraryTabs> {
  final scroll=ScrollController(keepScrollOffset:false);
  final tabFocus=[for(var i=0;i<3;i++)FocusNode(debugLabel:'Windows Home shelf $i')];
  ({int selected,TextDirection direction,double viewport,double start,double width,double track})? layout;
  int? previousSelection;
  @override void dispose(){
    for(final node in tabFocus)node.dispose();
    scroll.dispose();super.dispose();
  }

  // The focused Windows Home segment is the keyboard navigation origin.
  // Arrow keys follow the physical reading direction; Home and End select
  // the first and last shelf. Tab/Enter and mouse selection remain ordinary
  // InkWell actions. Never consume modified application shortcuts.
  KeyEventResult navigate(KeyEvent event,TextDirection direction){
    if(!widget.enabled||event is! KeyDownEvent&&event is! KeyRepeatEvent)return KeyEventResult.ignored;
    final keyboard=HardwareKeyboard.instance;
    if(keyboard.isControlPressed||keyboard.isAltPressed||keyboard.isShiftPressed||keyboard.isMetaPressed)
      return KeyEventResult.ignored;
    final current=tabFocus.indexWhere((node)=>node.hasFocus);
    if(current<0)return KeyEventResult.ignored;
    final key=event.logicalKey;
    final forward=direction==TextDirection.ltr?1:-1;
    final int next;
    if(key==LogicalKeyboardKey.arrowRight)next=(current+forward)%tabFocus.length;
    else if(key==LogicalKeyboardKey.arrowLeft)next=(current-forward)%tabFocus.length;
    else if(key==LogicalKeyboardKey.home)next=0;
    else if(key==LogicalKeyboardKey.end)next=tabFocus.length-1;
    else return KeyEventResult.ignored;
    if(next!=widget.selected)widget.onSelected(next);
    tabFocus[next].requestFocus();
    return KeyEventResult.handled;
  }

  // Preserve deliberate swipes. Reveal a tab only when the selection or its
  // measured geometry changes (locale, width, text size or orientation).
  void revealSelection(int selected,TextDirection direction,double viewport,
      double start,double width,double track,{List<double>? focusWidths}){
    final next=(selected:selected,direction:direction,viewport:viewport,
      start:start,width:width,track:track);
    if(layout==next)return;
    layout=next;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||layout!=next||!scroll.hasClients||!scroll.position.hasContentDimensions)return;
      final pos=scroll.position;
      // Geometry-only changes must not scroll a focused, unselected
      // Windows Home command away from its keyboard user. Ordinary
      // selection changes still reveal the selected command.
      final focused=focusWidths==null?-1:tabFocus.indexWhere((node)=>node.hasPrimaryFocus);
      final revealStart=focused<0?start:focusWidths!.take(focused).fold(0.0,(a,b)=>a+b);
      final revealWidth=focused<0?width:focusWidths![focused];
      revealBounds(pos,revealStart,revealWidth,viewport);
    });
  }

  void revealBounds(ScrollPosition pos,double start,double width,double viewport){
    var target=pos.pixels;
    if(width>viewport||start<target)target=start;
    else if(start+width>target+viewport)target=start+width-viewport;
    target=target.clamp(pos.minScrollExtent,pos.maxScrollExtent).toDouble();
    if((target-pos.pixels).abs()>.01)scroll.jumpTo(target);
  }

  // Tab traversal can focus a shelf without selecting it. Flutter's
  // default ensureVisible may leave a partially hidden RTL command.
  // Explicitly reveal only on a focus gain, never on ordinary swipes.
  void revealFocused(int index,TextDirection direction,double viewport,List<double> widths,double track){
    if(track<=viewport+.01)return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      final current=layout;
      if(!mounted||!tabFocus[index].hasPrimaryFocus||!scroll.hasClients||
        !scroll.position.hasContentDimensions||current==null||
        current.viewport!=viewport||current.track!=track||current.direction!=direction)return;
      final start=widths.take(index).fold(0.0,(a,b)=>a+b);
      revealBounds(scroll.position,start,widths[index],viewport);
    });
  }

  List<String> get _labels=>[widget.allProjects?'Projects':'Recent','Favourites','Sent'];
  List<String> get _full=>[widget.allProjects?'All projects':'Recent projects','Favourites','Sent photos'];
  static const _keys=['home-recent','home-favourites','home-sent'];

  @override
  Widget build(BuildContext context){
    final style=Theme.of(context).textTheme.labelMedium!.copyWith(
      fontWeight:FontWeight.w600,fontSize:14);
    final scaler=MediaQuery.textScalerOf(context);
    final direction=Directionality.of(context);
    // Desktop Home is a command selector, not a touch-first pill bar.
    // Keep the larger mobile targets and other routes' existing geometry.
    final desktopHome=_desktop&&widget.homePalette;
    final minimum=desktopHome?_WinSpace.commandHeight(context):_target;
    final segmentRadius=desktopHome?_desktopControlRadius:BorderRadius.circular(14);
    return Material(
      key:const ValueKey('home-library-tabs'),
      color:surface,borderRadius:desktopHome?_desktopPanelRadius:BorderRadius.circular(18),clipBehavior:Clip.antiAlias,
      child:Padding(padding:const EdgeInsets.all(4),
        child:LayoutBuilder(builder:(ctx,box){
          final minimumWidths=<double>[];
          var height=minimum;
          for(final label in _labels){
            final measure=TextPainter(text:TextSpan(text:tr(label),style:style),
              textDirection:direction,textScaler:scaler,maxLines:1)..layout();
            minimumWidths.add(math.max(minimum,measure.width+16));
            height=math.max(height,measure.height+(desktopHome?12:20));
            measure.dispose();
          }
          final available=box.maxWidth;
          final total=minimumWidths.fold(0.0,(a,b)=>a+b);
          // Equal segments at normal sizes. With enlarged text use measured,
          // variable widths; scroll horizontally only at extreme accessibility
          // settings instead of shrinking labels or splitting the bar.
          final widths=minimumWidths.every((width)=>width<=available/3)
            ?List<double>.filled(3,available/3)
            :minimumWidths.map((w)=>w+math.max(0.0,available-total)/3).toList();
          final trackWidth=widths.fold(0.0,(a,b)=>a+b);
          final start=widths.take(widget.selected).fold(0.0,(a,b)=>a+b);
          // High-contrast text inverts immediately. Sliding the fill under
          // it would briefly paint black on black (or white on white).
          // Rebase on layout changes too, so a rotation never animates
          // from the previous screen's tab bounds.
          final slide=widget.animate&&!highContrast&&_motionEnabled(context);
          final track=SizedBox(width:trackWidth,height:height,
            child:Stack(fit:StackFit.expand,children:[
              AnimatedPositionedDirectional(
                key:ValueKey((direction,widths[0],widths[1],widths[2],slide?null:widget.selected)),
                duration:slide?_motion(context,180):Duration.zero,
                curve:Curves.easeOutCubic,start:start,width:widths[widget.selected],top:0,bottom:0,
                child:DecoratedBox(decoration:BoxDecoration(
                  color:highContrast?(widget.homePalette?_regularAccentInk:_accentInk):(widget.homePalette?_regularWash:_lilacWash),
                  borderRadius:segmentRadius))),
              Row(children:[
                for(var index=0;index<3;index++) SizedBox(width:widths[index],height:height,
                  child:Semantics(key:ValueKey(_keys[index]),label:tr(_full[index]),
                    button:true,selected:index==widget.selected,enabled:widget.enabled,
                    excludeSemantics:true,onTap:widget.enabled?()=>widget.onSelected(index):null,
                    child:InkWell(
                      borderRadius:segmentRadius,
                      focusNode:desktopHome?tabFocus[index]:null,
                      onFocusChange:desktopHome?(focused){
                        if(focused)revealFocused(index,direction,available,widths,trackWidth);
                      }:null,
                      onTap:widget.enabled?()=>widget.onSelected(index):null,
                      child:Center(child:Text(tr(_labels[index]),maxLines:1,
                        style:style.copyWith(color:index==widget.selected
                          ?highContrast?_onAccent:(widget.homePalette?_regularAccentInk:_accentInk):_secondaryText)))))),
              ]),
            ]));
          Widget selector=track;
          final preserveFocused=desktopHome&&previousSelection==widget.selected;
          previousSelection=widget.selected;
          if(trackWidth>available+.01){
            revealSelection(widget.selected,direction,available,start,widths[widget.selected],trackWidth,
              focusWidths:preserveFocused?widths:null);
            selector=SingleChildScrollView(key:const ValueKey('home-library-tab-scroll'),
              controller:scroll,scrollDirection:Axis.horizontal,child:track);
          }else{
            layout=null;
          }
          return desktopHome?Focus(canRequestFocus:false,skipTraversal:true,
            onKeyEvent:(_,event)=>navigate(event,direction),child:selector):selector;
        })));
  }
}

extension _EditingTools on _StudioState {
  Future<void> local()async{
    if(!ready||!editing||!foreground||openingSelective)return;
    openingSelective=true;
    final ticket=generation,id=project,baseline={...values};
    bool valid()=>mounted&&foreground&&editing&&ready&&ticket==generation&&id==project;
    try{
      final bytes=await snapshot();
      // The initial snapshot may arrive after another tool was opened or
      // Android lost focus. Do not open Selective or show a late error then.
      if(!valid()||ModalRoute.isCurrentOf(context)!=true)return;
      if(bytes==null||bytes.isEmpty){notice(context,tr('Preview unavailable'));return;}
      _SelectiveRevision? current()=>mounted&&editing&&ready&&id==project?
        (generation:generation,settings:{...values}):null;
      final result=await openPage<_SelectiveRevision>(context,_Selective(baseline,bytes,ticket,current),conserveMotion:motionConserve);
      if(result==null||!mounted||!editing||id!=project)return;
      if(!ready||generation!=result.generation){
        notice(context,tr('The photo changed. Choose an option again.'));return;
      }
      remember();values=result.settings;render();
    }finally{openingSelective=false;}
  }
  Future<void> simulation()async{
    if(autoLocked)return;
    final id=project;
    // Auto can finish while this sheet is open. Only return the display
    // settings, never an older copy of the whole image edit.
    final selected=<String,num>{'light':values['light']??0,'distanceSim':values['distanceSim']??0};
    final choice=_desktop?await _motionActionDialog<_Edit>(context,(ctx)=>StatefulBuilder(builder:(ctx,update){
      final theme=Theme.of(ctx),colors=theme.colorScheme;
      Widget group(String key,String title,List<String> options)=>Container(
        key:ValueKey('windows-simulation-$key'),padding:_WinSpace.panelInsets,
        decoration:BoxDecoration(borderRadius:_desktopPanelRadius,
          border:Border.all(color:colors.outline)),
        child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(tr(title),style:theme.textTheme.titleSmall),
          const SizedBox(height:_WinSpace.related),
          Wrap(spacing:_WinSpace.related,runSpacing:_WinSpace.related,children:[
            for(int k=0;k<options.length;k++)ChoiceChip(
              key:ValueKey('windows-simulation-$key-$k'),label:Text(tr(options[k])),
              selected:(selected[key]??0)==k,onSelected:(_)=>update(()=>selected[key]=k)),
          ]),
        ]));
      return DesktopFormDialog(title:tr('Frame simulation'),width:460,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(tr(_frames[hardware]??''),style:theme.textTheme.titleSmall),
          const SizedBox(height:_WinSpace.micro),
          Text(tr('Preview only · Uses camera measurements when available'),
            style:theme.textTheme.bodyMedium?.copyWith(color:highContrast?colors.onSurface:colors.onSurfaceVariant)),
          const SizedBox(height:_WinSpace.group),
          group('light','Lighting',['Daylight','Warm','Cool','Dim']),
          const SizedBox(height:_WinSpace.related),
          group('distanceSim','Viewing distance',['Pixels','60 cm','1 m','2 m']),
        ]),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          OutlinedButton(onPressed:()=>Navigator.pop(ctx,{...selected,'paper':0}),child:Text(tr('Turn off'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,{...selected,'paper':1}),child:Text(tr('Preview on frame'))),
        ]);
      }),conserveMotion:motionConserve)
      :await _adaptiveTool<_Edit>(context:context,showDragHandle:true,useSafeArea:true,
      sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
      builder:(ctx)=>StatefulBuilder(builder:(_,update)=>SingleChildScrollView(
        padding:const EdgeInsets.fromLTRB(18,0,18,30),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(tr('Frame simulation'),style:Theme.of(ctx).textTheme.titleLarge),
          Text(tr(_frames[hardware]??'')),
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
    if(mounted&&editing&&project==id&&choice!=null)change(choice);
  }

  /// Restore an index in the chronological undo/redo sequence without
  /// replaying intermediate renders or inventing another history stack.
  void restoreHistoryStage(int index){
    final all=[...history,{...values},...future.reversed];
    if(index<0||index>=all.length||index==history.length||autoLocked)return;
    final direction=index<history.length?-1:1;
    history..clear()..addAll(all.take(index));
    future..clear()..addAll(all.skip(index+1).toList().reversed);
    values={...all[index]};
    render(direction:direction);
  }

  String describeStage(_Edit a,_Edit b){
    for(final key in ['Profile','Color','Dither','Texture','Filter']){
      if(a[key]!=b[key]){
        final names=catalog[key=='Dither'&&catalog['Profile'][b['Profile']]=='Manga'?'Mono':key] as List;
        return '${sectionName(key)} · ${recipeLabel(key,names[b[key]!.toInt()],catalog,b)}';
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
    if(!foreground||finishingEditor||autoLocked)return;
    final ticket=generation,visit=++historyVisit;
    // The edit may stay unchanged while the user opens a newer History
    // comparison. Only the most recent visit may present a proof or error.
    bool isCurrent()=>mounted&&ticket==generation&&visit==historyVisit&&!autoLocked;
    final all=[...history,{...values},...future.reversed];
    final current=history.length;
    final stages=all.length;
    final detached=checkpoints.where((saved)=>!all.any((edit)=>mapEquals(edit,saved))).toList();
    int bookmark(_Edit edit)=>checkpoints.indexWhere((saved)=>mapEquals(saved,edit));
    final labels=[for(int i=0;i<all.length;i++)'${i+1} · ${i==0?tr("Start"):describeStage(all[i-1],all[i])}'];
    for(final edit in detached){
      all.add(edit);
      labels.add('${tr("Bookmark")} ${bookmark(edit)+1} · ${describeStage(values,edit)}');
    }
    ModalRoute<dynamic>? stagesRoute;
    final choice=await _adaptiveTool<int>(context:context,isScrollControlled:true,useSafeArea:true,
      sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
      showDragHandle:true,builder:(ctx){
        stagesRoute=ModalRoute.of(ctx);
        return _OptionBrowser(tr('History'),labels,current,(i)=>all[i],
          conserveMotion:motionConserve,marked:{for(int i=0;i<all.length;i++)if(bookmark(all[i])>=0)i});
      });
    if(choice==null||choice<0||!isCurrent())return;
    // Do not mount a second moving sheet above the history grid or open
    // an action menu after the user leaves the foreground editor.
    await stagesRoute?.completed;
    if(!isCurrent()||!foreground||!editing||returningHome||openingTransfer||finishingEditor||picking||ModalRoute.isCurrentOf(context)!=true)return;
    final marked=bookmark(all[choice]);
    ModalRoute<dynamic>? actionRoute;
    final action=_desktop?await _motionActionDialog<String>(context,(ctx){
      actionRoute=ModalRoute.of(ctx);
      final theme=Theme.of(ctx),colors=theme.colorScheme;
      Widget command(String id,IconData icon,String label)=>ListTile(
        key:ValueKey('windows-history-action-$id'),
        contentPadding:_WinSpace.rail,minLeadingWidth:_WinSpace.icon,
        horizontalTitleGap:_WinSpace.related,
        leading:_StudioIcon(icon,size:_WinSpace.icon),title:Text(tr(label)),
        onTap:()=>Navigator.pop(ctx,id));
      return DesktopFormDialog(title:tr('History'),width:460,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Container(key:const ValueKey('windows-history-action-stage'),
            padding:_WinSpace.panelInsets,
            decoration:BoxDecoration(border:Border.all(color:colors.outline),
              borderRadius:_desktopPanelRadius),
            child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Text(labels[choice],style:theme.textTheme.titleSmall),
              if(choice==current)...[
                const SizedBox(height:_WinSpace.micro),
                Text(tr('Current'),style:theme.textTheme.bodySmall),
              ],
            ])),
          const SizedBox(height:_WinSpace.related),
          if(choice!=current)...[
            command('restore',Icons.history_outlined,'Restore'),
            command('compare',Icons.compare_outlined,'Compare with current'),
            const Divider(height:1),
          ],
          command('branch',Icons.content_copy_outlined,'Branch into new project'),
          command('bookmark',marked<0?Icons.bookmark_add_outlined:Icons.bookmark_remove_outlined,
            marked<0?'Bookmark':'Remove bookmark'),
        ]),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]);
      },conserveMotion:motionConserve)
      :await _adaptiveTool<String>(context:context,showDragHandle:true,
      sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),builder:(ctx){
      actionRoute=ModalRoute.of(ctx);
      return SafeArea(child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        if(choice!=current)...[
        rowTile(Icons.history_outlined,tr('Restore'),()=>Navigator.pop(ctx,'restore')),
        rowTile(Icons.compare_outlined,tr('Compare with current'),()=>Navigator.pop(ctx,'compare')),
        ],
        rowTile(Icons.content_copy_outlined,tr('Branch into new project'),()=>Navigator.pop(ctx,'branch')),
        rowTile(marked<0?Icons.bookmark_add_outlined:Icons.bookmark_remove_outlined,
          tr(marked<0?'Bookmark':'Remove bookmark'),()=>Navigator.pop(ctx,'bookmark')),
      ])));
    });
    if(!isCurrent()||action==null)return;
    if(action=='bookmark'){
      if(finishingEditor||!editing||returningHome||openingTransfer||picking)return;
      if(marked<0&&checkpoints.length>=12){
        notice(context,tr('Remove a bookmark first. Limit: 12 per project.'));
        return;
      }
      // A pending bookmark changes the saved recipe list, not the image.
      // Keep the same save lock as Branch/Done until native acknowledges it,
      // so a new History visit cannot suppress a failed write's rollback.
      final sourceProject=project;
      final previous=List<_Edit>.of(checkpoints);
      bool valid()=>isCurrent()&&editing&&project==sourceProject;
      setState((){
        finishingEditor=true;savingBookmark=true;
        if(marked<0){checkpoints.add({...all[choice]});}else{checkpoints.removeAt(marked);}
      });
      try{
        if(!await saveProject(flush:true)&&valid()){
          checkpoints..clear()..addAll(previous);
          notice(context,tr('Could not save project. Please try again.'));
        }
      }finally{if(mounted)setState((){savingBookmark=false;finishingEditor=false;});}
      return;
    }
    if(action=='compare'){
      final id=project;
      bool canCompare()=>isCurrent()&&editing&&foreground&&ready&&id==project&&
        !returningHome&&!openingTransfer&&!finishingEditor&&!picking&&ModalRoute.isCurrentOf(context)==true;
      // Native proofs can prepare during the exit, but neither a fast
      // cached proof nor an error should cover the moving action sheet.
      if(!canCompare())return;
      Uint8List? a,b;
      try{
        a=await bridge.invokeMethod<Uint8List>('inkProof',all[choice]);
        // Never pair an old history state with a newer editor generation
        // or interrupt a different tool that the user has since opened.
        if(!canCompare())return;
        if(a!=null&&a.isNotEmpty)b=await snapshot();
      }catch(_){
        await actionRoute?.completed;
        if(canCompare())notice(context,tr('Preview unavailable'));
        return;
      }
      await actionRoute?.completed;
      if(!canCompare())return;
      if(a==null||a.isEmpty||b==null||b.isEmpty){
        notice(context,tr('Preview unavailable'));
        return;
      }
      final result=await openPage<int>(context,_ProofPair(a,b,labels[choice],labels[current],allowSwap:false,conserveMotion:motionConserve),
        conserveMotion:motionConserve);
      if(!canCompare()||result!=0)return;
    }
    void restore(){
      if(choice>=stages){
        remember();values={...all[choice]};render();return;
      }
      history..clear()..addAll(all.take(choice));
      future..clear()..addAll(all.take(stages).skip(choice+1).toList().reversed);
      values={...all[choice]};render();
    }
    if(action=='branch'){
      if(finishingEditor||!editing||returningHome||openingTransfer||picking)return;
      if(analysing){notice(context,tr('Wait for the preview'));return;}
      // The native copy may also prune the library. Use the same saving
      // lock as Done so another branch, Home or tool cannot intervene while
      // its source is being saved and copied.
      final sourceProject=project;
      bool valid()=>isCurrent()&&editing&&project==sourceProject;
      setState(()=>finishingEditor=true);
      try{
        // A branch must start from a persisted source, not a stale project.
        if(!await saveProject(flush:true)){
          if(valid())notice(context,tr('Could not save project. Please try again.'));
          return;
        }
        if(!valid())return;
        final next=DateTime.now().microsecondsSinceEpoch.toString();
        final copied=await bridge.invokeMethod<bool>('copyProject',{'id':sourceProject,'next':next});
        if(!valid())return;
        if(copied!=true){
          notice(context,tr('Could not save project. Please try again.'));
          return;
        }
        project=next;
        restore();
      }catch(e){if(valid())error(e);}
      finally{if(mounted)setState(()=>finishingEditor=false);}
      return;
    }
    restore();
  }
}
