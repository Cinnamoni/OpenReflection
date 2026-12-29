// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Commands refer to shared editor callbacks and never own a second edit.
class DesktopCommand {
  final String id,menu,label;
  final SingleActivator? shortcut;
  final VoidCallback? run;
  const DesktopCommand(this.id,this.menu,this.label,{this.shortcut,this.run});
  bool get enabled=>run!=null;
  bool matches(String query)=>query.trim().toLowerCase().split(RegExp(r'\s+')).every(
    (word)=>'${tr(label)} ${tr(menu)}'.toLowerCase().contains(word));
}

/// Desktop-local recent command history. IDs are stable while labels can be
/// localized; disabled commands are never invoked by the history UI.
class DesktopCommandHistory {
  static const limit=8;
  final List<String> _ids=[];
  List<String> get ids=>List.unmodifiable(_ids);
  bool record(String id){
    if(id=='palette'||id.trim().isEmpty||(_ids.isNotEmpty&&_ids.first==id))return false;
    _ids.remove(id);
    _ids.insert(0,id);
    if(_ids.length>limit)_ids.removeRange(limit,_ids.length);
    return true;
  }
  // Merge a late startup read behind commands already invoked this session.
  // Ignore unknown/retired IDs and malformed values, retaining disabled but
  // valid commands for when their context becomes available again.
  void restore(Object? value,Iterable<String> knownIds){
    if(value is! List)return;
    final valid=knownIds.toSet();
    for(final id in value){
      if(_ids.length>=limit)break;
      if(id is String&&id!='palette'&&valid.contains(id)&&!_ids.contains(id))_ids.add(id);
    }
  }
  List<DesktopCommand> available(Iterable<DesktopCommand> commands){
    final byId={for(final command in commands)if(command.enabled)command.id:command};
    return [for(final id in _ids)if(byId.containsKey(id))byId[id]!];
  }
}

/// Inclusive range in the current filtered and sorted Library; never select
/// hidden items or interpret positions as persisted project identifiers.
List<String> desktopSelectionRange(List<String> ids,String? anchor,String target){
  final end=ids.indexOf(target),start=ids.indexOf(anchor??'');
  if(end<0)return const [];
  if(start<0)return [target];
  return ids.sublist(math.min(start,end),math.max(start,end)+1);
}

extension _DesktopCommands on _StudioState{
  bool get desktopCommandsAvailable=>mounted&&foreground&&!picking&&!returningHome&&!finishingEditor&&
    !openingTransfer&&!openingSettings&&!autoLocked&&!homeAwaitingProof&&!launching&&
    ModalRoute.isCurrentOf(context)==true;

  List<DesktopCommand> desktopCommands(){
    final available=desktopCommandsAvailable,hasPhoto=values.isNotEmpty;
    final edit=available&&editing,settled=available&&ready,homeReady=available&&!hasPhoto&&!busy&&!catalog.isEmpty;
    return [
      DesktopCommand('open','File','Choose photo',shortcut:const SingleActivator(LogicalKeyboardKey.keyO,control:true),
        run:available&&!busy&&!catalog.isEmpty?()=>pick():null),
      DesktopCommand('newTab','File','Open photo in new tab',
        shortcut:const SingleActivator(LogicalKeyboardKey.keyT,control:true),
        run:edit&&settled&&!dragging&&!snap.isAnimating?()=>pick():null),
      DesktopCommand('closeTab','File','Close tab',
        shortcut:const SingleActivator(LogicalKeyboardKey.keyW,control:true),
        run:edit&&settled&&!dragging&&!snap.isAnimating&&desktopTabs.containsKey(project)?
          ()=>desktopCloseTab(project):null),
      DesktopCommand('folder','File','Import image folder',run:available&&!busy&&!catalog.isEmpty?desktopChooseImageFolder:null),
      DesktopCommand('collage','File','Create collage',run:homeReady?()=>createCollage():null),
      DesktopCommand('paste','Edit','Paste photo',shortcut:const SingleActivator(LogicalKeyboardKey.keyV,control:true),
        run:available&&!busy&&!catalog.isEmpty?()=>pick(selected:()async{
          final imported=await bridge.invokeMethod<bool>('pastePhoto');
          if(imported==false&&mounted)notice(context,tr('No photo on the clipboard'));
          return imported;
        }):null),
      DesktopCommand('copy','Edit','Copy rendered image',shortcut:const SingleActivator(LogicalKeyboardKey.keyC,control:true),
        run:settled&&hasPhoto?desktopCopyRenderedImage:null),
      DesktopCommand('copyAdjustments','Edit','Copy adjustments',
        shortcut:const SingleActivator(LogicalKeyboardKey.keyC,control:true,shift:true),
        run:edit&&!dragging&&!snap.isAnimating?desktopCopyAdjustments:null),
      DesktopCommand('pasteAdjustments','Edit','Paste adjustments',
        shortcut:const SingleActivator(LogicalKeyboardKey.keyV,control:true,shift:true),
        run:edit&&!dragging&&!snap.isAnimating&&desktopAdjustmentClipboard!=null?desktopPasteAdjustments:null),
      DesktopCommand('historyPanel','View','Adjustment history',
        run:edit?desktopToggleHistory:null),
      DesktopCommand('library','File','Library',shortcut:const SingleActivator(LogicalKeyboardKey.keyL,control:true),
        run:available&&!busy?()=>libraryManager():null),
      DesktopCommand('save','File','Export PNG',shortcut:const SingleActivator(LogicalKeyboardKey.keyS,control:true),
        run:settled&&!editing&&hasPhoto?()=>saveReadyPhoto('export'):null),
      DesktopCommand('defaultExport','File','Export to default folder',
        run:settled&&!editing&&hasPhoto&&WindowsFileActions.filePreferences.folder.isNotEmpty?()=>saveReadyPhoto('exportDefault'):null),
      DesktopCommand('filePreferences','File','Export settings',run:available?openDesktopFilePreferences:null),
      DesktopCommand('reveal','File','Reveal last export',run:available&&WindowsFileActions.lastExportPath!=null?()async{
        try{
          if(!await WindowsFileActions.revealLastExport()&&mounted)notice(context,tr('Could not reveal export'));
        }catch(_){if(mounted)notice(context,tr('Could not reveal export'));}
      }:null),
      DesktopCommand('home','File','Home',run:available&&hasPhoto?home:null),
      DesktopCommand('undo','Edit','Undo',shortcut:const SingleActivator(LogicalKeyboardKey.keyZ,control:true),
        run:edit&&history.isNotEmpty?()=>step(false):null),
      DesktopCommand('redo','Edit','Redo',shortcut:const SingleActivator(LogicalKeyboardKey.keyY,control:true),
        run:edit&&future.isNotEmpty?()=>step(true):null),
      DesktopCommand('finish','Edit','Done',shortcut:const SingleActivator(LogicalKeyboardKey.enter,control:true),
        run:edit&&settled?finishEditing:null),
      DesktopCommand('focus','View','Focus view',
        run:edit&&MediaQuery.sizeOf(context).width>=1092?()=>setState(()=>desktopFocusMode=!desktopFocusMode):null),
      DesktopCommand('fullscreen','View',desktopFullscreen?'Exit full-screen editing':'Full-screen editing',
        shortcut:const SingleActivator(LogicalKeyboardKey.f11),
        run:available&&(editing||desktopFullscreen)&&!desktopFullscreenChanging?desktopToggleFullscreen:null),
      DesktopCommand('originalCompare','View','Compare original and rendered',
        run:edit&&settled&&hasPhoto&&original!=null&&!comparingReference?desktopCompareOriginal:null),
      DesktopCommand('detachPreview','View','Detach live preview',
        run:settled&&hasPhoto&&!comparingReference?desktopDetachPreview:null),
      DesktopCommand('detachOtherDisplay','View','Detach preview to another display',
        run:settled&&hasPhoto&&!comparingReference?()=>desktopDetachPreview(anotherDisplay:true):null),
      DesktopCommand('preview','View','Full screen preview',run:settled&&hasPhoto?()=>fullPreview(immersive:true):null),
      DesktopCommand('resetZoom','View','Reset inspection zoom',shortcut:const SingleActivator(LogicalKeyboardKey.digit0,control:true),
        run:edit&&!framing?()=>updatePreview(resetInspection):null),
      DesktopCommand('grid','Image','Composition grid',run:edit?()=>setState(()=>showGrid=!showGrid):null),
      for(final key in _sections)DesktopCommand('section-$key','Image',railName(key),
        run:edit?()=>selectSection(key):null),
      DesktopCommand('auto','Tools','Auto',shortcut:const SingleActivator(LogicalKeyboardKey.keyA,control:true,shift:true),
        run:edit&&settled&&!savingAutoPreferences?smartAuto:null),
      DesktopCommand('tools','Tools','Tools',run:edit?()=>editorMenu('Tools'):null),
      DesktopCommand('settings','Tools','Settings',shortcut:const SingleActivator(LogicalKeyboardKey.comma,control:true),
        run:available&&!catalog.isEmpty?()=>studio():null),
      DesktopCommand('help','Help','Help',shortcut:const SingleActivator(LogicalKeyboardKey.f1),
        run:available&&!catalog.isEmpty?()=>studio(destination:'help'):null),
      DesktopCommand('palette','Help','Search commands',shortcut:const SingleActivator(LogicalKeyboardKey.keyK,control:true),
        run:available?openDesktopCommandPalette:null),
    ];
  }

  Future<void> restoreDesktopFilePreferences()async{
    try{
      final raw=await bridge.invokeMethod<String>('desktopFiles');
      if(mounted)setState(()=>WindowsFileActions.filePreferences=raw==null?
        const DesktopFilePreferences():DesktopFilePreferences.fromJson(jsonDecode(raw)));
    }catch(_){if(mounted)setState(()=>WindowsFileActions.filePreferences=const DesktopFilePreferences());}
  }

  Future<void> desktopChooseImageFolder()async{
    if(!desktopCommandsAvailable||busy)return;
    List? paths;
    setState(()=>picking=true);
    try{
      paths=await bridge.invokeMethod<List>('chooseImageFolder');
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>picking=false);}
    if(!mounted||paths==null)return;
    if(paths.isEmpty){notice(context,tr('No photos found'));return;}
    await desktopFilesDropped(paths);
  }

  Future<void> openDesktopFilePreferences()async{
    if(!desktopCommandsAvailable)return;
    setState(()=>openingSettings=true);
    var folder=WindowsFileActions.filePreferences.folder;
    final template=TextEditingController(text:WindowsFileActions.filePreferences.template);
    var choosing=false;
    ModalRoute<dynamic>? route;
    try{
      final applied=await showDialog<DesktopFilePreferences>(context:context,builder:(ctx){
        route=ModalRoute.of(ctx);
        return StatefulBuilder(builder:(ctx,update){
          final valid=DesktopFilePreferences.validTemplate(template.text);
          return AlertDialog(scrollable:true,title:Text(tr('Export settings')),
            content:SizedBox(width:440,child:Column(crossAxisAlignment:CrossAxisAlignment.start,
              mainAxisSize:MainAxisSize.min,children:[
              Text(tr('Default export folder'),style:Theme.of(ctx).textTheme.titleSmall),
              const SizedBox(height:8),
              SelectableText(folder.isEmpty?tr('Not selected'):folder),
              Wrap(spacing:8,children:[
                OutlinedButton(onPressed:choosing?null:()async{
                  update(()=>choosing=true);
                  try{
                    final next=await bridge.invokeMethod<String>('chooseFolder');
                    if(ctx.mounted&&next!=null)update(()=>folder=next);
                  }catch(e){if(mounted)notice(context,e);}
                  finally{if(ctx.mounted)update(()=>choosing=false);}
                },child:Text(tr('Choose folder'))),
                TextButton(onPressed:choosing||folder.isEmpty?null:()=>update(()=>folder=''),
                  child:Text(tr('Clear'))),
              ]),
              const SizedBox(height:12),
              TextField(controller:template,maxLength:100,onChanged:(_)=>update((){}),
                decoration:InputDecoration(labelText:tr('Filename template'),
                  helperText:'[date] · [time]',errorText:valid?null:tr('Invalid filename'))),
              if(valid)Text(DesktopFilePreferences(template:template.text).fileName(DateTime.now())),
            ])),
            actions:[
              TextButton(onPressed:choosing?null:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
              FilledButton(onPressed:choosing||!valid?null:()=>Navigator.pop(ctx,
                DesktopFilePreferences(folder:folder,template:template.text)),child:Text(tr('Save'))),
            ]);
        });
      });
      await route?.completed;
      if(applied==null||!mounted)return;
      if(await bridge.invokeMethod<bool>('saveDesktopFiles',jsonEncode(applied.toJson()))!=true)
        throw StateError('Could not save export settings');
      if(mounted)setState(()=>WindowsFileActions.filePreferences=applied);
    }catch(e){if(mounted)notice(context,e);}
    finally{
      template.dispose();
      if(mounted)setState(()=>openingSettings=false);
    }
  }

  Future<void> desktopCopyRenderedImage()async{
    if(!desktopCommandsAvailable||!ready)return;
    setState(()=>openingTransfer=true);
    try{
      final copied=await bridge.invokeMethod<bool>('copyRenderedImage');
      if(mounted)notice(context,tr(copied==true?'Image copied':'Could not copy image'));
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>openingTransfer=false);}
  }

  Future<void> desktopFilesDropped(Object? args)async{
    if(!desktopCommandsAvailable||busy||catalog.isEmpty)return;
    try{
      final paths=WindowsFileActions.checkedPhotoPaths(args);
      if(paths.length==1){
        await pick(selected:()=>bridge.invokeMethod<bool>('pickPaths',paths));
        return;
      }
      final canBatch=ready&&!editing;
      final ticket=generation,id=project;
      ModalRoute<dynamic>? route;
      final selection=await showDialog<String>(context:context,builder:(ctx){
        route=ModalRoute.of(ctx);
        return AlertDialog(title:Text(tr('Choose photos')),
          content:Text('${paths.length} ${tr('Photos')}'),
          actions:[
            TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            if(canBatch)TextButton(onPressed:()=>Navigator.pop(ctx,'batch'),child:Text(tr('Batch export'))),
            FilledButton(onPressed:()=>Navigator.pop(ctx,'collage'),child:Text(tr('Create collage'))),
          ]);
      });
      await route?.completed;
      if(!desktopCommandsAvailable||generation!=ticket||project!=id||busy)return;
      if(selection=='batch'&&canBatch)await saveReadyPhoto('batchZip',desktopInputs:paths);
      if(selection=='collage')await createCollage(desktopInputs:paths);
    }catch(e){if(mounted)notice(context,e);}
  }

  bool desktopTextInputFocused(){
    final focus=FocusManager.instance.primaryFocus?.context;
    return focus?.widget is EditableText||focus?.findAncestorWidgetOfExactType<EditableText>()!=null;
  }

  Future<void> restoreDesktopRecentCommands()async{
    Object? saved;
    try{
      final raw=await bridge.invokeMethod<String>('desktopRecentCommands');
      if(raw!=null&&raw.length<=1024)saved=jsonDecode(raw);
    }catch(_){/* Unreadable local history must not prevent editing. */}
    if(!mounted)return;
    final invoked=desktopRecentCommands.ids.isNotEmpty;
    setState((){
      desktopRecentCommands.restore(saved,desktopCommands().map((c)=>c.id));
      desktopRecentCommandsRestored=true;
    });
    // A command may have run before the startup read finished. Persist the
    // combined history once rather than overwriting unseen older entries.
    if(invoked)saveDesktopRecentCommands();
  }

  void saveDesktopRecentCommands(){
    // The desktop backend serializes these small atomic writes in order.
    // Do not enqueue writes until the initial asynchronous read has settled.
    if(!_desktop||!desktopRecentCommandsRestored)return;
    unawaited(bridge.invokeMethod<bool>('saveDesktopRecentCommands',jsonEncode(desktopRecentCommands.ids))
      .then<void>((_){}).catchError((Object _){}));
  }

  void desktopExecuteCommand(DesktopCommand command){
    if(!_desktop||!desktopCommandsAvailable||!command.enabled)return;
    if(desktopRecentCommands.record(command.id)){
      setState((){});
      saveDesktopRecentCommands();
    }
    command.run!();
  }

  Widget desktopCommandScope(Widget child){
    if(!_desktop)return child;
    return Focus(autofocus:true,skipTraversal:true,onKeyEvent:(_,event){
      // A text field owns its editing keys, and no shortcut can bypass a
      // modal route, the Auto lock or a pending save/transfer.
      if(event is! KeyDownEvent||desktopTextInputFocused()||!desktopCommandsAvailable)
        return KeyEventResult.ignored;
      if(event.logicalKey==LogicalKeyboardKey.escape&&desktopFullscreen&&!desktopFullscreenChanging){
        unawaited(desktopSetFullscreen(false));return KeyEventResult.handled;
      }
      for(final command in desktopCommands()){
        if(command.enabled&&command.shortcut?.accepts(event,HardwareKeyboard.instance)==true){
          desktopExecuteCommand(command);return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    },child:child);
  }

  Widget desktopMenuLayer(Widget child){
    if(!_desktop||(desktopFullscreen&&desktopFocusMode&&editing))return child;
    return LayoutBuilder(builder:(ctx,box){
      if(box.maxWidth<1080||MediaQuery.textScalerOf(ctx).scale(16)>20.8)return child;
      final commands=desktopCommands();
      final recent=desktopRecentCommands.available(commands);
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        MenuBar(key:const ValueKey('windows-command-menu'),style:const MenuStyle(
          elevation:WidgetStatePropertyAll(0)),children:[
          if(recent.isNotEmpty)SubmenuButton(
            menuChildren:[for(final command in recent)MenuItemButton(
              onPressed:()=>desktopExecuteCommand(command),
              child:Text(tr(command.label)))],
            child:Text(tr('Recent'))),
          for(final menu in ['File','Edit','View','Image','Tools','Help'])
            SubmenuButton(menuChildren:[
              for(final command in commands.where((c)=>c.menu==menu))
                MenuItemButton(shortcut:command.shortcut,onPressed:command.enabled?()=>desktopExecuteCommand(command):null,child:Text(tr(command.label))),
            ],child:Text(tr(menu))),
        ]),
        Expanded(child:child),
      ]);
    });
  }

  Future<void> desktopPreviewMenu(Offset position)async{
    if(!desktopCommandsAvailable)return;
    final commands=desktopCommands().where((c)=>['fullscreen','preview','originalCompare','detachPreview','detachOtherDisplay','resetZoom','grid'].contains(c.id)).toList();
    final selection=await showMenu<String>(context:context,
      position:RelativeRect.fromSize(position&Size.zero,MediaQuery.sizeOf(context)),
      items:[for(final command in commands)PopupMenuItem<String>(value:command.id,
        enabled:command.enabled,child:Text(tr(command.label)))]);
    if(selection==null||!mounted||!desktopCommandsAvailable)return;
    for(final command in desktopCommands()){
      if(command.id==selection){desktopExecuteCommand(command);return;}
    }
  }

  Future<void> openDesktopCommandPalette()async{
    if(!desktopCommandsAvailable)return;
    final commands=desktopCommands().where((c)=>c.id!='palette').toList();
    var search='';
    ModalRoute<dynamic>? route;
    final selected=await showDialog<String>(context:context,builder:(ctx){
      route=ModalRoute.of(ctx);
      return StatefulBuilder(builder:(ctx,update)=>AlertDialog(
        title:Text(tr('Search commands')),
        content:SizedBox(width:420,height:360,child:Column(children:[
          TextField(autofocus:true,decoration:InputDecoration(prefixIcon:const _StudioIcon(Icons.search),
            hintText:tr('Search commands')),onChanged:(value)=>update(()=>search=value)),
          Expanded(child:ListView(children:[
            if(search.trim().isEmpty)...[
              for(final command in desktopRecentCommands.available(commands))ListTile(
                key:ValueKey('windows-recent-command-${command.id}'),
                leading:const _StudioIcon(Icons.history,size:18),
                title:Text(tr(command.label)),subtitle:Text(tr('Recent')),
                onTap:()=>Navigator.pop(ctx,command.id)),
            ],
            for(final command in commands.where((c)=>c.matches(search)))ListTile(
              title:Text(tr(command.label)),subtitle:Text(tr(command.menu)),
              enabled:command.enabled,onTap:command.enabled?()=>Navigator.pop(ctx,command.id):null),
          ])),
        ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]));
    });
    await route?.completed;
    if(!desktopCommandsAvailable||selected==null)return;
    for(final command in desktopCommands()){
      if(command.id==selected){desktopExecuteCommand(command);return;}
    }
  }
}

