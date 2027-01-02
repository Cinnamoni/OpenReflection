// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

bool _desktopMenuKey(KeyEvent event){
  if(event is! KeyDownEvent)return false;
  final keyboard=HardwareKeyboard.instance;
  return !keyboard.isAltPressed&&!keyboard.isControlPressed&&!keyboard.isMetaPressed&&
    (event.logicalKey==LogicalKeyboardKey.contextMenu||
      event.logicalKey==LogicalKeyboardKey.f10&&keyboard.isShiftPressed);
}

List<PopupMenuEntry<String>> desktopContextItems(Iterable<String> labels){
  const destructive={'Delete','Remove','Remove from library'};
  final ordinary=labels.where((x)=>!destructive.contains(x));
  final last=labels.where(destructive.contains);
  PopupMenuItem<String> item(String title){
    final icon=switch(title){
      'Open'=>Icons.folder_open,'Rename'=>Icons.edit_outlined,'Duplicate'=>Icons.copy,
      'Favourite'=>Icons.favorite_border,'Unfavourite'=>Icons.favorite,
      'Delete'=>Icons.delete_outline,'Select'=>Icons.check_box_outlined,_=>null,
    };
    return PopupMenuItem<String>(value:title,child:Row(mainAxisSize:MainAxisSize.min,children:[
      SizedBox.square(dimension:18,child:icon==null?null:_StudioIcon(icon,size:16)),
      const SizedBox(width:_WinSpace.related),Flexible(child:Text(tr(title))),
    ]));
  }
  return [for(final label in ordinary)item(label),
    if(ordinary.isNotEmpty&&last.isNotEmpty)const PopupMenuDivider(),
    for(final label in last)item(label)];
}

// Child controls keep their own primary gestures, focus and text editing.
Widget _desktopActions(Widget child,Map<String,VoidCallback> actions,{VoidCallback? secondary}){
  if(!_desktop||actions.isEmpty)return child;
  return Builder(builder:(ctx){
    Future<void> open(Offset point)async{
      final previous=FocusManager.instance.primaryFocus;
      final route=ModalRoute.of(ctx);
      final overlay=Overlay.of(ctx).context.findRenderObject() as RenderBox;
      final choice=await showMenu<String>(context:ctx,
        position:RelativeRect.fromSize(overlay.globalToLocal(point)&Size.zero,overlay.size),
        items:desktopContextItems(actions.keys));
      if(!ctx.mounted)return;
      if(choice!=null){actions[choice]?.call();return;}
      if(previous?.context?.mounted==true&&previous!.canRequestFocus&&route?.isCurrent==true&&
          FocusManager.instance.primaryFocus is FocusScopeNode)previous.requestFocus();
    }
    return Focus(skipTraversal:true,canRequestFocus:false,onKeyEvent:(_,event){
      if(!_desktopMenuKey(event))return KeyEventResult.ignored;
      final focus=FocusManager.instance.primaryFocus?.context;
      if(focus?.findAncestorWidgetOfExactType<EditableText>()!=null)return KeyEventResult.ignored;
      final node=FocusManager.instance.primaryFocus;
      if(node==null)return KeyEventResult.ignored;
      unawaited(open(node.rect.center));
      return KeyEventResult.handled;
    },child:GestureDetector(behavior:HitTestBehavior.translucent,
      onSecondaryTapUp:(event){if(secondary!=null){secondary();}else{open(event.globalPosition);}},child:child));
  });
}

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

/// Presentation order only. Registry order and custom shortcuts stay intact.
List<List<DesktopCommand>> desktopTaskGroups(String menu,Iterable<DesktopCommand> source,
    {required bool editor,required bool pro,required bool ready}){
  final visible=source.where((c){
    if(menu!='Recent'&&c.menu!=menu)return false;
    if(menu=='Tools'&&c.id=='tools')return false;
    if(c.id=='sectionOptions'&&(!editor||!pro))return false;
    if(!editor&&const {'dockHistory','splitCompare','loupe','simulationPreview','simulationSettings'}.contains(c.id))return false;
    // Both actions dispatch the same file export on Ready. Keep both
    // keyboard bindings and searchable entries in the underlying registry.
    if(menu=='File'&&!editor&&ready&&c.id=='save')return false;
    return true;
  }).toList();
  final groups=switch(menu){
    'File'=>const [
      ['open','newTab','folder','library'],['collage','batchWorkspace'],
      ['saveProject','save','defaultExport','phoneTap'],['reveal','filePreferences'],
      ['closeTab','home']],
    'Edit'=>const [['undo','redo'],['paste','copy'],['copyAdjustments','pasteAdjustments'],['finish']],
    'View'=>const [
      ['focus','fullscreen','preview','resetZoom','loupe'],
      ['historyPanel','dockHistory'],['originalCompare','compareColour','compareDither','splitCompare'],
      ['simulationPreview','simulationSettings'],['detachPreview','detachOtherDisplay']],
    'Tools'=>const [['auto','sectionOptions','tool-Auto preferences'],
      ['tool-History','tool-Lab','tool-Simulation','tool-Shadow inspection','tool-Report'],
      ['tool-Legacy profiles','tool-Send','tool-Reset'],['colourCalibration','settings']],
    'Help'=>const [['help','diagnostics'],['palette','shortcuts'],['favouriteCommands','customToolbar']],
    _=>const <List<String>>[],
  };
  final remaining={for(final c in visible)c.id:c};
  final result=<List<DesktopCommand>>[];
  for(final ids in groups){
    final group=[for(final id in ids)if(remaining.containsKey(id))remaining.remove(id)!];
    if(group.isNotEmpty)result.add(group);
  }
  if(remaining.isNotEmpty)result.add(remaining.values.toList());
  return result;
}

/// A desktop-local overlay on the single command registry. Bindings use
/// stable, human-readable tokens rather than localized key labels.
class DesktopShortcutBindings {
  static const modifiers=['','Ctrl','Ctrl+Shift','Alt','Alt+Shift'];
  static final keys=<String,LogicalKeyboardKey>{
    'A':LogicalKeyboardKey.keyA,'B':LogicalKeyboardKey.keyB,'C':LogicalKeyboardKey.keyC,'D':LogicalKeyboardKey.keyD,'E':LogicalKeyboardKey.keyE,
    'F':LogicalKeyboardKey.keyF,'G':LogicalKeyboardKey.keyG,'H':LogicalKeyboardKey.keyH,'I':LogicalKeyboardKey.keyI,'J':LogicalKeyboardKey.keyJ,
    'K':LogicalKeyboardKey.keyK,'L':LogicalKeyboardKey.keyL,'M':LogicalKeyboardKey.keyM,'N':LogicalKeyboardKey.keyN,'O':LogicalKeyboardKey.keyO,
    'P':LogicalKeyboardKey.keyP,'Q':LogicalKeyboardKey.keyQ,'R':LogicalKeyboardKey.keyR,'S':LogicalKeyboardKey.keyS,'T':LogicalKeyboardKey.keyT,
    'U':LogicalKeyboardKey.keyU,'V':LogicalKeyboardKey.keyV,'W':LogicalKeyboardKey.keyW,'X':LogicalKeyboardKey.keyX,'Y':LogicalKeyboardKey.keyY,
    'Z':LogicalKeyboardKey.keyZ,
    '0':LogicalKeyboardKey.digit0,'1':LogicalKeyboardKey.digit1,'2':LogicalKeyboardKey.digit2,'3':LogicalKeyboardKey.digit3,'4':LogicalKeyboardKey.digit4,
    '5':LogicalKeyboardKey.digit5,'6':LogicalKeyboardKey.digit6,'7':LogicalKeyboardKey.digit7,'8':LogicalKeyboardKey.digit8,'9':LogicalKeyboardKey.digit9,
    'Enter':LogicalKeyboardKey.enter,'Comma':LogicalKeyboardKey.comma,
    'F1':LogicalKeyboardKey.f1,'F2':LogicalKeyboardKey.f2,'F3':LogicalKeyboardKey.f3,
    'F4':LogicalKeyboardKey.f4,'F5':LogicalKeyboardKey.f5,'F6':LogicalKeyboardKey.f6,
    'F7':LogicalKeyboardKey.f7,'F8':LogicalKeyboardKey.f8,'F9':LogicalKeyboardKey.f9,
    'F10':LogicalKeyboardKey.f10,'F11':LogicalKeyboardKey.f11,'F12':LogicalKeyboardKey.f12,
  };
  static const off='Off';
  static String token(SingleActivator? binding){
    if(binding==null)return off;
    String? key;
    for(final entry in keys.entries){if(entry.value==binding.trigger){key=entry.key;break;}}
    if(key==null)return off;
    return [if(binding.control)'Ctrl',if(binding.alt)'Alt',if(binding.shift)'Shift',key].join('+');
  }
  static bool valid(String value){
    if(value==off)return true;
    final parts=value.split('+'),key=parts.last,modifier=parts.take(parts.length-1).join('+');
    if(!keys.containsKey(key)||!modifiers.contains(modifier))return false;
    // Keep ordinary text/navigation and the OS Close shortcut intact.
    return (modifier.isNotEmpty||key.length>1&&key.startsWith('F'))&&
      !(modifier.startsWith('Alt')&&key=='F4');
  }
  static SingleActivator? activator(String value){
    if(value==off||!valid(value))return null;
    final parts=value.split('+');
    return SingleActivator(keys[parts.last]!,control:parts.contains('Ctrl'),
      shift:parts.contains('Shift'),alt:parts.contains('Alt'));
  }
  static String effective(DesktopCommand command,Map<String,String> overrides)=>
    overrides[command.id]??token(command.shortcut);
  static bool unique(Iterable<DesktopCommand> defaults,Map<String,String> overrides){
    final used=<String>{};
    for(final command in defaults){
      final value=effective(command,overrides);
      if(!valid(value)||(value!=off&&!used.add(value)))return false;
    }
    return true;
  }
  static Map<String,String> restore(Object? value,Iterable<DesktopCommand> defaults){
    if(value is! Map)return {};
    final known=defaults.where((c)=>c.id!='palette').map((c)=>c.id).toSet();
    final restored=<String,String>{};
    for(final entry in value.entries){
      final id=entry.key,binding=entry.value;
      if(id is String&&known.contains(id)&&binding is String&&valid(binding))restored[id]=binding;
    }
    // Existing assignments take precedence over newly introduced defaults.
    // The workstation split Save project and Export PNG and added a Ready
    // send shortcut. A previously valid explicit chord can now overlap one
    // of these defaults; do not throw away the user's entire shortcut file.
    const workstationDefaults={'saveProject','save','phoneTap'};
    for(final command in defaults){
      if((command.id.startsWith('section-')||workstationDefaults.contains(command.id))&&
          !restored.containsKey(command.id)&&command.shortcut!=null&&
          restored.containsValue(token(command.shortcut))){
        restored[command.id]=off;
      }
    }
    // An old/corrupt file must never introduce duplicate active bindings.
    return unique(defaults,restored)?restored:{};
  }
  static List<DesktopCommand> apply(List<DesktopCommand> defaults,Map<String,String> overrides)=>[
    for(final command in defaults)
      if(overrides.containsKey(command.id))DesktopCommand(command.id,command.menu,command.label,
        run:command.run,shortcut:activator(overrides[command.id]!))
      else command,
  ];
}

/// A bounded list of user-selected command IDs; independent from recent
/// history and shortcut preferences. Resolve afresh against the command
/// registry so a saved favourite cannot bypass the current context.
class DesktopFavouriteCommands {
  static const limit=6;
  static bool eligible(DesktopCommand command)=>command.id!='palette'&&command.id!='favouriteCommands';
  static List<String> restore(Object? value,Iterable<DesktopCommand> commands){
    if(value is! List)return [];
    final known=commands.where(eligible).map((c)=>c.id).toSet();
    final result=<String>[];
    for(final id in value){
      if(result.length>=limit)break;
      if(id is String&&known.contains(id)&&!result.contains(id))result.add(id);
    }
    return result;
  }
  static List<DesktopCommand> resolve(List<String> ids,Iterable<DesktopCommand> commands){
    final byId={for(final c in commands.where(eligible))c.id:c};
    return [for(final id in restore(ids,commands))byId[id]!];
  }
}

/// Presentation preferences for the wide-window quick-access toolbar.
/// Membership stays in Favourite commands and palette order is independent.
class DesktopToolbarPreferences {
  final bool visible;
  final List<String> order;
  const DesktopToolbarPreferences({this.visible=true,this.order=const []});
  factory DesktopToolbarPreferences.restore(Object? value,Iterable<DesktopCommand> commands){
    if(value is! Map)return const DesktopToolbarPreferences();
    return DesktopToolbarPreferences(visible:value['visible'] is bool?value['visible'] as bool:true,
      order:DesktopFavouriteCommands.restore(value['order'],commands));
  }
  List<String> ordered(List<String> favourites)=>[
    ...order.where(favourites.contains),
    ...favourites.where((id)=>!order.contains(id)),
  ];
  DesktopToolbarPreferences prune(List<String> favourites)=>DesktopToolbarPreferences(
    visible:visible,order:order.where(favourites.contains).toList());
  Map<String,Object> toJson()=>{'visible':visible,'order':order};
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

/// An explicit drag handle for a saved PNG. Clicks, touch, pen, secondary
/// buttons and cancelled pointers never initiate an external file transfer.
class DesktopExportDragHandle extends StatefulWidget{
  final bool enabled;
  const DesktopExportDragHandle({super.key,required this.enabled});
  @override State<DesktopExportDragHandle> createState()=>_DesktopExportDragHandleState();
}
class _DesktopExportDragHandleState extends State<DesktopExportDragHandle>{
  int? _pointer;
  Offset? _start;
  String? _armedPath;
  bool _dragging=false;
  void _clear(){_pointer=null;_start=null;_armedPath=null;}
  Future<void> _drag(String path)async{
    _clear();
    setState(()=>_dragging=true);
    try{await WindowsFileActions.dragLastExport(path);}
    catch(_){if(mounted)notice(context,tr('Could not start file drag'),failure:true);}
    finally{if(mounted)setState(()=>_dragging=false);}
  }
  @override Widget build(BuildContext context)=>ValueListenableBuilder<String?>(
    valueListenable:WindowsFileActions.lastExport,builder:(ctx,path,_){
      if(!WindowsFileActions.draggableExport(path))return const SizedBox.shrink();
      final enabled=widget.enabled&&!_dragging;
      final label=tr('Drag last exported PNG');
      final exportPath=path!,name=exportPath.split(RegExp(r'[\\/]')).last;
      return Semantics(label:label,enabled:enabled,
        child:Tooltip(message:'$label\n$name',excludeFromSemantics:true,
          child:MouseRegion(cursor:enabled?SystemMouseCursors.grab:SystemMouseCursors.basic,
            child:Listener(key:const ValueKey('windows-drag-last-export'),behavior:HitTestBehavior.opaque,
              onPointerDown:(event){
                if(enabled&&event.kind==PointerDeviceKind.mouse&&event.buttons==kPrimaryMouseButton&&_pointer==null){
                  _pointer=event.pointer;_start=event.position;_armedPath=exportPath;
                }
              },
              onPointerMove:(event){
                if(_pointer!=event.pointer)return;
                if(!enabled||event.buttons!=kPrimaryMouseButton||_armedPath!=exportPath){_clear();return;}
                if((event.position-_start!).distance>=8)unawaited(_drag(exportPath));
              },
              onPointerUp:(event){if(event.pointer==_pointer)_clear();},
              onPointerCancel:(event){if(event.pointer==_pointer)_clear();},
              child:SizedBox(width:48,height:48,child:Center(
                child:_StudioIcon(Icons.file_upload_outlined,color:enabled?null:Theme.of(ctx).disabledColor)))))));
    });
}

class _DesktopMenus {
  final fileKey=GlobalKey(debugLabel:'Windows File menu');
  final file=MenuController();
  final bar=MenuController();
}

extension _DesktopCommands on _StudioState{
  bool get desktopCommandsAvailable=>mounted&&foreground&&!picking&&!returningHome&&!finishingEditor&&
    !openingTransfer&&!openingSettings&&!autoLocked&&!homeAwaitingProof&&!launching&&
    ModalRoute.isCurrentOf(context)==true;

  List<DesktopCommand> desktopCommands()=>DesktopShortcutBindings.apply(desktopDefaultCommands(),desktopShortcutOverrides);

  // Show only a shortcut that can actually invoke this command now. A
  // late startup preference read must not flash stale default key captions.
  String? desktopShortcutHint(String id,{bool enabled=true}){
    if(!_desktop||!desktopShortcutsRestored||!enabled||!desktopCommandsAvailable)return null;
    for(final command in desktopDefaultCommands()){
      if(command.id!=id)continue;
      final key=DesktopShortcutBindings.effective(command,desktopShortcutOverrides);
      return command.enabled&&key!=DesktopShortcutBindings.off?key:null;
    }
    return null;
  }

  String desktopCommandTooltip(String label,String id,{bool enabled=true}){
    final name=tr(label),key=desktopShortcutHint(id,enabled:enabled);
    return key==null?name:'$name ($key)';
  }

  // Preserve the control's label and widget identity when a shortcut is
  // loaded, reassigned, disabled or temporarily unavailable. The visible
  // button already supplies its accessible name.
  Widget desktopCommandHint(String label,String id,Widget child,{bool enabled=true}){
    if(!_desktop)return child;
    return Tooltip(message:desktopCommandTooltip(label,id,enabled:enabled),
      excludeFromSemantics:true,child:DesktopHoverSurface(enabled:enabled,continuousEdit:dragging,child:child));
  }

  List<DesktopCommand> desktopDefaultCommands(){
    final available=desktopCommandsAvailable,hasPhoto=values.isNotEmpty;
    final edit=available&&editing,settled=available&&ready,homeReady=available&&!hasPhoto&&!busy&&!catalog.isEmpty;
    final previewEdit=edit&&settled&&!busy&&!dragging&&!comparingReference;
    final stageAvailable=previewEdit&&hasTexture&&!framing&&reference==null;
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
      DesktopCommand('batchWorkspace','File','Batch processing',run:available&&!busy&&!catalog.isEmpty?desktopBatchWorkspace:null),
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
      DesktopCommand('saveProject','File',editing?'Save project':'Save to file',shortcut:const SingleActivator(LogicalKeyboardKey.keyS,control:true),
        run:edit&&settled?stationSave:settled&&hasPhoto?()=>saveReadyPhoto('export'):null),
      DesktopCommand('save','File','Export PNG',shortcut:const SingleActivator(LogicalKeyboardKey.keyE,control:true,shift:true),
        run:settled&&hasPhoto?()=>editing?stationOutput(false):saveReadyPhoto('export'):null),
      DesktopCommand('phoneTap','File','Send to Skipper via phone NFC',
        shortcut:editing?null:const SingleActivator(LogicalKeyboardKey.enter,control:true),
        run:settled&&hasPhoto?()async{
          if(editing){await stationOutput(true);return;}
          setState(()=>openingTransfer=true);
          try{await showPhoneTap(context,conserveMotion:motionConserve);}finally{if(mounted)setState(()=>openingTransfer=false);}
        }:null),
      DesktopCommand('defaultExport','File','Export to default folder',
        run:settled&&!editing&&hasPhoto&&WindowsFileActions.filePreferences.folder.isNotEmpty?()=>saveReadyPhoto('exportDefault'):null),
      DesktopCommand('filePreferences','File','Export settings',run:available?openDesktopFilePreferences:null),
      DesktopCommand('reveal','File','Reveal last export',run:available&&WindowsFileActions.lastExportPath!=null?()async{
        try{
          if(!await WindowsFileActions.revealLastExport()&&mounted)notice(context,tr('Could not reveal export'),failure:true);
        }catch(_){if(mounted)notice(context,tr('Could not reveal export'),failure:true);}
      }:null),
      DesktopCommand('home','File','Home',run:available&&hasPhoto?home:null),
      DesktopCommand('undo','Edit','Undo',shortcut:const SingleActivator(LogicalKeyboardKey.keyZ,control:true),
        run:edit&&history.isNotEmpty?()=>step(false):null),
      DesktopCommand('redo','Edit','Redo',shortcut:const SingleActivator(LogicalKeyboardKey.keyY,control:true),
        run:edit&&future.isNotEmpty?()=>step(true):null),
      DesktopCommand('finish','Edit','Done',shortcut:editing?const SingleActivator(LogicalKeyboardKey.enter,control:true):null,
        run:edit&&settled?finishEditing:null),
      DesktopCommand('focus','View','Focus view',
        run:edit&&MediaQuery.sizeOf(context).width>=1092?()=>setState(()=>desktopFocusMode=!desktopFocusMode):null),
      DesktopCommand('fullscreen','View',desktopFullscreen?'Exit full-screen editing':'Full-screen editing',
        shortcut:const SingleActivator(LogicalKeyboardKey.f11),
        run:available&&(editing||desktopFullscreen)&&!desktopFullscreenChanging?desktopToggleFullscreen:null),
      DesktopCommand('compareColour','View','Compare colour tables',
        run:canCompareColour?desktopCompareColour:null),
      DesktopCommand('colourCalibration','Tools','Colour calibration workspace',
        run:available&&catalog.isNotEmpty?()=>studio(destination:'camera'):null),
      DesktopCommand('compareDither','View','Compare dithering methods',
        run:canCompareDither?desktopCompareDither:null),
      DesktopCommand('originalCompare','View','Compare original and rendered',
        run:edit&&settled&&hasPhoto&&original!=null&&!comparingReference?desktopCompareOriginal:null),
      DesktopCommand('detachPreview','View','Detach live preview',
        run:settled&&hasPhoto&&!comparingReference?desktopDetachPreview:null),
      DesktopCommand('detachOtherDisplay','View','Detach preview to another display',
        run:settled&&hasPhoto&&!comparingReference?()=>desktopDetachPreview(anotherDisplay:true):null),
      DesktopCommand('preview','View','Full screen preview',run:settled&&hasPhoto?()=>fullPreview(immersive:true):null),
      DesktopCommand('resetZoom','View','Reset inspection zoom',shortcut:const SingleActivator(LogicalKeyboardKey.digit0,control:true),
        run:edit&&!framing?()=>updatePreview(resetInspection):null),
      DesktopCommand('grid','Image','Composition grid',run:edit?toggleCompositionGrid:null),
      for(final key in _sections)DesktopCommand('section-$key','Image',railName(key),
        shortcut:DesktopShortcutBindings.activator('Alt+${_sections.indexOf(key)+1}'),
        run:edit&&!dragging?()=>desktopSelectSection(key):null),
      DesktopCommand('auto','Tools','Auto',shortcut:const SingleActivator(LogicalKeyboardKey.keyA,control:true,shift:true),
        run:edit&&settled&&!savingAutoPreferences?smartAuto:null),
      // Keep existing shortcut and favourite IDs while flattening the menu.
      DesktopCommand('tools','Tools','Tools',run:edit?(){
        if(desktopToolsAnchor.currentContext!=null)desktopToolsMenu.open();
      }:null),
      if(editing&&hasPhoto)for(final action in [...editorToolItems,
          if(options('Profile').any((name)=>_legacyProfiles.contains(name)))'Legacy profiles'])
        DesktopCommand('tool-$action','Tools',action,
          shortcut:action=='History'?const SingleActivator(LogicalKeyboardKey.keyH,control:true):null,
          run:edit&&!dragging&&!toolDisabled(action)?()=>runEditorAction(action,'Tools'):null),
      DesktopCommand('settings','Tools','Settings',shortcut:const SingleActivator(LogicalKeyboardKey.comma,control:true),
        run:available&&!catalog.isEmpty?()=>studio():null),
      DesktopCommand('help','Help','Help',shortcut:const SingleActivator(LogicalKeyboardKey.f1),
        run:available&&!catalog.isEmpty?()=>studio(destination:'help'):null),
      DesktopCommand('diagnostics','Help','Desktop diagnostics',run:available?openDesktopDiagnostics:null),
      DesktopCommand('palette','Help','Search commands',shortcut:const SingleActivator(LogicalKeyboardKey.keyK,control:true),
        run:available?openDesktopCommandPalette:null),
      DesktopCommand('shortcuts','Help','Keyboard shortcuts',run:available&&desktopShortcutsRestored&&!desktopShortcutsSaving?openDesktopShortcuts:null),
      DesktopCommand('favouriteCommands','Help','Favourite commands',
        run:available&&desktopFavouritesRestored&&!desktopFavouritesSaving&&!desktopToolbarSaving?openDesktopFavouriteCommands:null),
      DesktopCommand('customToolbar','Help','Customise toolbar',
        run:available&&desktopToolbarRestored&&desktopFavouritesRestored&&!desktopToolbarSaving&&!desktopFavouritesSaving?openDesktopToolbar:null),
      DesktopCommand('dockHistory','View','Dock history',
        run:edit&&!dragging?stationToggleDockHistory:null),
      DesktopCommand('workspaceComfort','Workspace','Comfortable controls',
        run:edit&&!dragging?()=>stationLayout('Comfortable controls'):null),
      for(final name in desktopStationLayouts.keys)
        DesktopCommand('workspace-$name','Workspace',name,
          run:edit&&!dragging?()=>stationLayout(name):null),
      DesktopCommand('workspaceSave','Workspace','Save layout',
        run:edit&&!dragging?()=>stationLayout('Save layout'):null),
      DesktopCommand('workspaceCustom','Workspace','Custom',
        run:edit&&!dragging&&stationCustom!=null?()=>stationLayout('Custom'):null),
      DesktopCommand('splitCompare','View','Split comparison',
        run:previewEdit?pin:null),
      DesktopCommand('loupe','View','Loupe',
        run:previewEdit?toggleInspectionMode:null),
      DesktopCommand('simulationPreview','View','E Ink simulation',
        run:previewEdit?stationToggleSimulation:null),
      DesktopCommand('simulationSettings','View','Frame simulation',
        run:previewEdit?simulation:null),
      for(final stage in const ['Original','Adjusted','Rendered'])
        DesktopCommand('preview-$stage','Preview',stage,
          run:stageAvailable?()=>stationSwitchView(stage):null),
      DesktopCommand('sectionOptions','Tools','Options',
        run:previewEdit&&proEdit?()=>openDesktopOptions(section):null),
    ];
  }

  Future<void> openDesktopOptions(String group)async{
    if(desktopWorkspaceKey.currentContext!=null){
      desktopSelectSection(group,showOptions:true);
      return;
    }
    await editorOptions(group);
  }

  Future<void> openDesktopDiagnostics()async{
    if(!desktopCommandsAvailable)return;
    setState(()=>openingSettings=true);
    try{
      await showDialog<void>(context:context,builder:(ctx)=>DesktopDiagnosticsDialog(
        log:DesktopWorker.instance.diagnostics));
    }finally{if(mounted)setState(()=>openingSettings=false);}
  }

  Future<void> restoreDesktopFavourites()async{
    Object? saved;
    try{
      final raw=await bridge.invokeMethod<String>('desktopFavouriteCommands');
      if(raw!=null&&raw.length<=1024)saved=jsonDecode(raw);
    }catch(_){/* Local preferences must not prevent editing. */}
    if(mounted)setState((){
      desktopFavouriteIds=DesktopFavouriteCommands.restore(saved,desktopDefaultCommands());
      desktopFavouritesRestored=true;
      if(desktopToolbarRestored)desktopToolbar=desktopToolbar.prune(desktopFavouriteIds);
    });
  }

  Future<void> openDesktopFavouriteCommands()async{
    if(!desktopCommandsAvailable||!desktopFavouritesRestored||desktopFavouritesSaving||desktopToolbarSaving)return;
    final commands=desktopDefaultCommands().where(DesktopFavouriteCommands.eligible).toList();
    final selected=List<String>.of(desktopFavouriteIds);
    ModalRoute<dynamic>? route;
    final applied=await showDialog<List<String>>(context:context,builder:(ctx){
      route=ModalRoute.of(ctx);
      return StatefulBuilder(builder:(ctx,update){
        final theme=Theme.of(ctx),media=MediaQuery.of(ctx);
        final compact=media.size.width>=640&&media.size.height>=600&&media.textScaler.scale(16)<=20.8;
        final header=Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Expanded(child:Text(tr('Choose up to six favourite commands'),style:theme.textTheme.bodyMedium)),
          const SizedBox(width:12),
          Semantics(liveRegion:true,child:Text('${selected.length}/${DesktopFavouriteCommands.limit}',
            key:const ValueKey('windows-favourite-count'),textDirection:TextDirection.ltr,
            style:theme.textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w600,
              fontFeatures:const [ui.FontFeature.tabularFigures()]))),
        ]);
        final rows=<Widget>[
          for(final command in commands)CheckboxListTile(
            key:ValueKey('windows-favourite-choice-${command.id}'),
            contentPadding:const EdgeInsets.symmetric(horizontal:4),dense:compact,
            controlAffinity:ListTileControlAffinity.leading,
            title:Text(tr(command.label),style:const TextStyle(fontWeight:FontWeight.w500)),
            subtitle:Text(tr(command.menu),style:TextStyle(fontSize:theme.textTheme.bodySmall?.fontSize)),
            value:selected.contains(command.id),
            onChanged:selected.contains(command.id)||selected.length<DesktopFavouriteCommands.limit?
              (value)=>update((){
                if(value==true&&!selected.contains(command.id))selected.add(command.id);
                if(value==false)selected.remove(command.id);
              }):null),
        ];
        return AlertDialog(
          title:Text(tr('Favourite commands')),scrollable:!compact,
          titlePadding:const EdgeInsetsDirectional.fromSTEB(20,16,20,0),
          contentPadding:const EdgeInsetsDirectional.fromSTEB(20,8,20,8),
          actionsPadding:const EdgeInsetsDirectional.fromSTEB(16,0,16,12),
          // Retain a compact, scrolling command list at ordinary Windows
          // sizes. At larger text or smaller windows the entire form scrolls
          // so the selection count, labels and all controls remain reachable.
          content:SizedBox(width:460,child:compact?SizedBox(height:360,child:Column(
            crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              header,const SizedBox(height:8),const Divider(height:1),Expanded(child:ListView(children:rows)),
            ])):Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,
              children:[header,const SizedBox(height:8),const Divider(height:1),...rows])),
          actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            FilledButton(key:const ValueKey('windows-favourite-save'),onPressed:()=>Navigator.pop(ctx,List<String>.of(selected)),
              child:Text(tr('Save')))],
        );
      });
    });
    await route?.completed;
    if(applied==null||!mounted||!desktopCommandsAvailable||desktopFavouritesSaving)return;
    setState(()=>desktopFavouritesSaving=true);
    try{
      if(await bridge.invokeMethod<bool>('saveDesktopFavouriteCommands',jsonEncode(applied))!=true)
        throw StateError(tr('Could not save favourite commands'));
      if(mounted){
        final pruned=desktopToolbar.prune(applied);
        final changed=!listEquals(pruned.order,desktopToolbar.order);
        setState((){desktopFavouriteIds=applied;desktopToolbar=pruned;});
        // Removing a favourite also forgets its old toolbar position. The
        // independent palette membership has already been saved successfully.
        if(changed&&desktopToolbarRestored){
          try{await bridge.invokeMethod<bool>('saveDesktopToolbar',jsonEncode(pruned.toJson()));}
          catch(_){/* Startup also prunes against the persisted membership. */}
        }
      }
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>desktopFavouritesSaving=false);}
  }

  Future<void> restoreDesktopToolbar()async{
    Object? saved;
    try{
      final raw=await bridge.invokeMethod<String>('desktopToolbar');
      if(raw!=null&&raw.length<=1024)saved=jsonDecode(raw);
    }catch(_){/* Fall back to the default toolbar without blocking editing. */}
    if(mounted)setState((){
      desktopToolbar=DesktopToolbarPreferences.restore(saved,desktopDefaultCommands());
      if(desktopFavouritesRestored)desktopToolbar=desktopToolbar.prune(desktopFavouriteIds);
      desktopToolbarRestored=true;
    });
  }

  Future<void> openDesktopToolbar()async{
    if(!desktopCommandsAvailable||!desktopToolbarRestored||!desktopFavouritesRestored||
        desktopToolbarSaving||desktopFavouritesSaving)return;
    final commands={for(final c in desktopDefaultCommands())c.id:c};
    var visible=desktopToolbar.visible;
    var order=desktopToolbar.ordered(desktopFavouriteIds);
    ModalRoute<dynamic>? route;
    final applied=await showDialog<DesktopToolbarPreferences>(context:context,builder:(ctx){
      route=ModalRoute.of(ctx);
      return StatefulBuilder(builder:(ctx,update){
        void move(int from,int to)=>update((){
          final id=order.removeAt(from);order.insert(to,id);
        });
        final theme=Theme.of(ctx),colors=theme.colorScheme;
        final columns=MediaQuery.sizeOf(ctx).width>=640&&MediaQuery.textScalerOf(ctx).scale(16)<=20.8;
        Widget orderRow(int i){
          final id=order[i],command=commands[id]!;
          final label=Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            SizedBox(width:26,child:Text('${i+1}',key:ValueKey('windows-toolbar-position-$id'),
              textAlign:TextAlign.center,style:theme.textTheme.bodyMedium?.copyWith(
                color:highContrast?colors.onSurface:colors.onSurfaceVariant,
                fontFeatures:const [ui.FontFeature.tabularFigures()]))),
            const SizedBox(width:8),
            Expanded(child:Column(key:ValueKey('windows-toolbar-label-$id'),crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(tr(command.label),style:theme.textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w600)),
              Text(tr(command.menu),style:theme.textTheme.bodySmall?.copyWith(
                color:highContrast?colors.onSurface:colors.onSurfaceVariant)),
            ])),
          ]);
          final controls=Row(mainAxisSize:MainAxisSize.min,children:[
            IconButton(key:ValueKey('windows-toolbar-up-$id'),
              tooltip:tr('Move up'),onPressed:i==0?null:()=>move(i,i-1),
              icon:const _StudioIcon(Icons.keyboard_arrow_up)),
            IconButton(key:ValueKey('windows-toolbar-down-$id'),
              tooltip:tr('Move down'),onPressed:i+1==order.length?null:()=>move(i,i+1),
              icon:const _StudioIcon(Icons.keyboard_arrow_down)),
          ]);
          return Padding(key:ValueKey('windows-toolbar-order-$id'),
            padding:const EdgeInsets.symmetric(vertical:4),child:columns?Row(children:[
              Expanded(child:label),const SizedBox(width:8),controls,
            ]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              label,Align(alignment:AlignmentDirectional.centerEnd,child:controls),
            ]));
        }
        return AlertDialog(scrollable:true,title:Text(tr('Customise toolbar')),
          titlePadding:const EdgeInsetsDirectional.fromSTEB(20,16,20,0),
          contentPadding:const EdgeInsetsDirectional.fromSTEB(20,8,20,8),
          actionsPadding:const EdgeInsetsDirectional.fromSTEB(16,0,16,12),
          content:SizedBox(width:460,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            SwitchListTile(key:const ValueKey('windows-toolbar-visible'),contentPadding:EdgeInsets.zero,
              title:Text(tr('Show toolbar')),value:visible,onChanged:(value)=>update(()=>visible=value)),
            const SizedBox(height:6),
            Text(tr('Favourites'),style:theme.textTheme.titleSmall),
            const SizedBox(height:6),
            if(order.isEmpty)Text(tr('Choose up to six favourite commands')),
            for(var i=0;i<order.length;i++)...[
              const Divider(height:1),orderRow(i),
            ],
            if(order.isNotEmpty)const Divider(height:1),
            Align(alignment:AlignmentDirectional.centerStart,child:TextButton(onPressed:()=>update((){
              visible=true;order=List<String>.of(desktopFavouriteIds);
            }),child:Text(tr('Reset')))),
          ])),
          actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            FilledButton(key:const ValueKey('windows-toolbar-save'),onPressed:()=>Navigator.pop(ctx,
              DesktopToolbarPreferences(visible:visible,order:List<String>.of(order))),child:Text(tr('Save')))],
        );
      });
    });
    await route?.completed;
    if(applied==null||!mounted||!desktopCommandsAvailable||desktopToolbarSaving||desktopFavouritesSaving)return;
    setState(()=>desktopToolbarSaving=true);
    try{
      if(await bridge.invokeMethod<bool>('saveDesktopToolbar',jsonEncode(applied.toJson()))!=true)
        throw StateError(tr('Could not save toolbar preferences'));
      if(mounted)setState(()=>desktopToolbar=applied);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>desktopToolbarSaving=false);}
  }

  Widget desktopFavouriteStrip(List<DesktopCommand> favourites,DesktopCommand customise){
    final colors=Theme.of(context).colorScheme;
    final style=TextButton.styleFrom(foregroundColor:colors.onSurface,
      minimumSize:const Size(32,32),padding:const EdgeInsets.symmetric(horizontal:10),
      tapTargetSize:MaterialTapTargetSize.shrinkWrap,
      textStyle:Theme.of(context).textTheme.labelMedium?.copyWith(fontSize:13),
      shape:_desktopControlShape);
    return Container(key:const ValueKey('windows-favourite-strip'),height:26,
      decoration:BoxDecoration(color:colors.surface,
        border:Border(bottom:BorderSide(color:colors.outlineVariant))),
      child:Row(children:[
        const SizedBox(width:12),
        _StudioIcon(Icons.star_outline,size:16,color:colors.onSurfaceVariant),
        const SizedBox(width:6),
        Text(tr('Favourites'),style:Theme.of(context).textTheme.labelMedium),
        const VerticalDivider(indent:10,endIndent:10),
        Expanded(child:SingleChildScrollView(scrollDirection:Axis.horizontal,
          child:DesktopStripWheel(child:Row(children:[
            for(final command in favourites)Tooltip(
              message:desktopCommandTooltip(command.label,command.id,enabled:command.enabled),
              excludeFromSemantics:true,child:TextButton(
                key:ValueKey('windows-favourite-command-${command.id}'),style:style,
                onPressed:command.enabled?()=>desktopExecuteCommand(command):null,
                child:Text(tr(command.label)))),
          ])))),
        const VerticalDivider(indent:10,endIndent:10),
        IconButton(key:const ValueKey('windows-toolbar-customise'),
          tooltip:tr(customise.label),icon:const _StudioIcon(Icons.tune,size:18),
          onPressed:customise.enabled?()=>desktopExecuteCommand(customise):null),
      ]));
  }

  Future<void> restoreDesktopShortcuts()async{
    Object? saved;
    try{
      final raw=await bridge.invokeMethod<String>('desktopShortcuts');
      if(raw!=null&&raw.length<=8192)saved=jsonDecode(raw);
    }catch(_){/* Corrupt local preferences fall back to the normal shortcuts. */}
    if(!mounted)return;
    setState((){
      desktopShortcutOverrides=DesktopShortcutBindings.restore(saved,desktopDefaultCommands());
      desktopShortcutsRestored=true;
    });
  }

  Future<void> openDesktopShortcuts()async{
    if(!desktopCommandsAvailable||!desktopShortcutsRestored||desktopShortcutsSaving)return;
    final defaults=desktopDefaultCommands();
    var staged=Map<String,String>.of(desktopShortcutOverrides);
    String selected=defaults.first.id;
    String modifier='',key=DesktopShortcutBindings.off;
    String? error;
    DesktopCommand command()=>defaults.firstWhere((c)=>c.id==selected);
    void sync(){
      final value=DesktopShortcutBindings.effective(command(),staged),parts=value.split('+');
      key=parts.last;modifier=parts.take(parts.length-1).join('+');error=null;
    }
    sync();
    final applied=await _motionActionDialog<Map<String,String>>(context,(ctx){
      return StatefulBuilder(builder:(ctx,update){
        void stage(String nextModifier,String nextKey){
          update((){
            modifier=nextModifier;key=nextKey;
            final value=key==DesktopShortcutBindings.off?key:[if(modifier.isNotEmpty)modifier,key].join('+');
            if(!DesktopShortcutBindings.valid(value)){error=tr('Invalid shortcut');return;}
            final next={...staged,selected:value};
            if(!DesktopShortcutBindings.unique(defaults,next)){error=tr('Shortcut already assigned');return;}
            staged=next;error=null;
          });
        }
        final theme=Theme.of(ctx),media=MediaQuery.of(ctx);
        // Keep both binding fields stacked for narrow or large text.
        final wide=media.size.width>=540&&media.textScaler.scale(16)<=20.8;
        // Keep key chords in physical keyboard order in either reading direction.
        Widget tokenLabel(String token)=>Text(tr(token),textDirection:
          token==DesktopShortcutBindings.off?null:TextDirection.ltr);
        final modifierField=DropdownButtonFormField<String>(key:ValueKey('windows-shortcut-modifier-$selected-$modifier'),
          value:modifier,decoration:InputDecoration(labelText:tr('Modifiers')),isExpanded:true,
          items:[for(final m in DesktopShortcutBindings.modifiers)DropdownMenuItem(value:m,
            child:m.isEmpty?tokenLabel(DesktopShortcutBindings.off):Text(m,textDirection:TextDirection.ltr))],
          onChanged:(m){if(m!=null)stage(m,key);});
        final keyField=DropdownButtonFormField<String>(key:ValueKey('windows-shortcut-key-$selected-$key'),value:key,
          decoration:InputDecoration(labelText:tr('Key')),isExpanded:true,
          items:[for(final k in [DesktopShortcutBindings.off,...DesktopShortcutBindings.keys.keys])
            DropdownMenuItem(value:k,child:tokenLabel(k))],
          onChanged:(k){if(k!=null)stage(modifier,k);});
        return DesktopFormDialog(title:tr('Keyboard shortcuts'),width:460,
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            DropdownButtonFormField<String>(key:const ValueKey('windows-shortcut-command'),value:selected,
              // Dense dropdowns impose a single-line height even when the
              // label and menu can wrap. Magnified command names must grow
              // with their text instead of hiding the end of the name.
              decoration:InputDecoration(labelText:tr('Command')),isExpanded:true,
              isDense:wide,itemHeight:null,
              selectedItemBuilder:(_)=>[for(final c in defaults.where((c)=>c.id!='palette'))
                Align(alignment:AlignmentDirectional.centerStart,child:Tooltip(
                  message:tr(c.label),excludeFromSemantics:true,
                  child:Text(tr(c.label),softWrap:true,
                    overflow:wide?TextOverflow.ellipsis:TextOverflow.clip)))],
              items:[for(final c in defaults.where((c)=>c.id!='palette'))
                DropdownMenuItem(value:c.id,child:ConstrainedBox(
                  constraints:const BoxConstraints(minHeight:kMinInteractiveDimension),
                  child:Padding(padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),
                    child:Align(alignment:AlignmentDirectional.centerStart,
                      child:Text(tr(c.label),softWrap:true)))))],
              onChanged:(id){if(id!=null)update((){selected=id;sync();});}),
            const SizedBox(height:_WinSpace.panel),
            if(wide)Row(children:[Expanded(flex:3,child:modifierField),const SizedBox(width:_WinSpace.related),
              Expanded(flex:2,child:keyField)])
            else ...[modifierField,const SizedBox(height:_WinSpace.related),keyField],
            if(error!=null)Padding(padding:const EdgeInsets.only(top:8),child:Semantics(liveRegion:true,
              child:Text(error!,style:TextStyle(color:theme.colorScheme.error)))),
            const SizedBox(height:12),
            DecoratedBox(decoration:BoxDecoration(color:theme.colorScheme.surfaceContainerLow,
              borderRadius:BorderRadius.circular(6),border:Border.all(color:theme.colorScheme.outlineVariant)),
              child:Padding(padding:const EdgeInsets.all(_WinSpace.related),
                child:DefaultTextStyle(
                  style:(highContrast?theme.textTheme.bodyMedium:theme.textTheme.bodySmall)!.copyWith(
                    fontFeatures:const [ui.FontFeature.tabularFigures()]),
                  child:Wrap(key:const ValueKey('windows-shortcut-default'),
                    spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[
                    Text('${tr('Default')}:'),
                    tokenLabel(DesktopShortcutBindings.token(command().shortcut)),
                  ])))),
            Wrap(spacing:8,children:[
              TextButton(onPressed:()=>update((){
                final next=Map<String,String>.of(staged)..remove(selected);
                if(!DesktopShortcutBindings.unique(defaults,next)){error=tr('Shortcut already assigned');return;}
                staged=next;sync();
              }),child:Text(tr('Reset'))),
              TextButton(onPressed:()=>update((){staged={};sync();}),child:Text(tr('Reset all'))),
            ]),
          ]),
          actions:[TextButton(key:const ValueKey('windows-shortcut-cancel'),
              autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            FilledButton(key:const ValueKey('windows-shortcut-save'),onPressed:error!=null?null:()=>Navigator.pop(ctx,staged),child:Text(tr('Save')))],
        );
      });
    },conserveMotion:motionConserve);
    if(applied==null||!mounted||!desktopCommandsAvailable||desktopShortcutsSaving)return;
    setState(()=>desktopShortcutsSaving=true);
    try{
      if(await bridge.invokeMethod<bool>('saveDesktopShortcuts',jsonEncode(applied))!=true)
        throw StateError(tr('Could not save keyboard shortcuts'));
      if(mounted)setState(()=>desktopShortcutOverrides=applied);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>desktopShortcutsSaving=false);}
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
    if(paths.length>12){
      try{
        final sources=WindowsFileActions.checkedPhotoPaths(paths,max:256);
        await desktopBatchWorkspace(sources:sources);
      }catch(e){if(mounted)notice(context,e);}
      return;
    }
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
          final theme=Theme.of(ctx),colors=theme.colorScheme;
          final caption=theme.textTheme.labelMedium?.copyWith(
            color:highContrast?colors.onSurface:colors.onSurfaceVariant,fontWeight:FontWeight.w600);
          Widget panel(String id,Widget child)=>Container(
            key:ValueKey('windows-export-$id-panel'),padding:const EdgeInsetsDirectional.fromSTEB(12,10,12,10),
            decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
              borderRadius:BorderRadius.circular(6)),child:child);
          return AlertDialog(scrollable:true,title:Text(tr('Export settings')),
            titlePadding:const EdgeInsetsDirectional.fromSTEB(20,16,20,0),
            contentPadding:const EdgeInsetsDirectional.fromSTEB(20,8,20,12),
            actionsPadding:const EdgeInsetsDirectional.fromSTEB(16,0,16,12),
            content:SizedBox(width:460,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,
              mainAxisSize:MainAxisSize.min,children:[
              Text(tr('Default export folder'),style:theme.textTheme.titleSmall),
              const SizedBox(height:6),
              panel('folder',SelectableText(folder.isEmpty?tr('Not selected'):folder,
                key:const ValueKey('windows-export-folder-path'),textDirection:folder.isEmpty?null:TextDirection.ltr,
                style:theme.textTheme.bodyMedium?.copyWith(
                  color:folder.isEmpty&&!highContrast?colors.onSurfaceVariant:colors.onSurface))),
              const SizedBox(height:6),
              Wrap(spacing:8,runSpacing:4,children:[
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
              const SizedBox(height:10),
              const Divider(height:1),
              const SizedBox(height:12),
              TextField(key:const ValueKey('windows-export-template'),controller:template,maxLength:100,
                textDirection:TextDirection.ltr,onChanged:(_)=>update((){}),
                decoration:InputDecoration(labelText:tr('Filename template'),
                  helperText:'[date] · [time]',errorText:valid?null:tr('Invalid filename'))),
              if(valid)panel('preview',Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Text(tr('Preview'),style:caption),
                const SizedBox(height:4),
                SelectableText(DesktopFilePreferences(template:template.text).fileName(DateTime.now()),
                  key:const ValueKey('windows-export-filename-preview'),textDirection:TextDirection.ltr,
                  style:theme.textTheme.bodyMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()])),
              ])),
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
        throw StateError(tr('Could not save export settings'));
      if(mounted)setState(()=>WindowsFileActions.filePreferences=applied);
    }catch(e){if(mounted)notice(context,e);}
    finally{
      template.dispose();
      if(mounted)setState(()=>openingSettings=false);
    }
  }

  Future<void> desktopCopyRenderedImage()async{
    if(!desktopCommandsAvailable||!ready)return;
    final source=project,revision=generation;
    void failed(){
      if(!mounted)return;
      notice(context,tr('Could not copy image'),failure:true,retry:(){
        if(project==source&&revision==generation&&ready&&desktopCommandsAvailable){
          desktopCopyRenderedImage();
        }else{
          notice(context,tr('The photo changed. Choose an option again.'));
        }
      });
    }
    setState(()=>openingTransfer=true);
    try{
      final copied=await bridge.invokeMethod<bool>('copyRenderedImage');
      if(copied!=true){failed();}
      else if(mounted){notice(context,tr('Image copied'));}
    }catch(_){failed();}
    finally{if(mounted)setState(()=>openingTransfer=false);}
  }

  Future<void> desktopFilesDropped(Object? args)async{
    final collage=_activeCollage;
    if(collage!=null){await collage.dropFiles(args);return;}
    if(!desktopCommandsAvailable||busy||catalog.isEmpty)return;
    try{
      final paths=WindowsFileActions.checkedPhotoPaths(args);
      if(paths.length==1){
        await pick(selected:()=>bridge.invokeMethod<bool>('pickPaths',paths));
        return;
      }
      final canBatch=ready&&!editing;
      final ticket=generation,id=project;
      final selection=await _motionActionDialog<String>(context,(ctx)=>DesktopFormDialog(
        title:tr('Choose photos'),width:440,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(trFormat('{count} selected',{'count':paths.length}),
            key:const ValueKey('windows-drop-count'),style:Theme.of(ctx).textTheme.titleSmall),
          const SizedBox(height:_WinSpace.related),
          const Divider(height:1),
          const SizedBox(height:_WinSpace.micro),
          for(int i=0;i<paths.length;i++)Padding(
            padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),
            child:Tooltip(message:paths[i],excludeFromSemantics:true,
              child:SelectableText(paths[i].split(RegExp(r'[\\/]')).last,
                key:ValueKey('windows-drop-file-$i'),textDirection:TextDirection.ltr,
                style:Theme.of(ctx).textTheme.bodyMedium)),
          ),
        ]),
        actions:[
          TextButton(key:const ValueKey('windows-drop-cancel'),autofocus:true,
            onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          if(canBatch)OutlinedButton(key:const ValueKey('windows-drop-batch'),
            onPressed:()=>Navigator.pop(ctx,'batch'),child:Text(tr('Batch export'))),
          FilledButton(key:const ValueKey('windows-drop-collage'),
            onPressed:()=>Navigator.pop(ctx,'collage'),child:Text(tr('Create collage'))),
        ]),conserveMotion:motionConserve);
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

  Widget desktopCommandScope(bool showHome,Widget child){
    if(!_desktop)return child;
    return Focus(autofocus:true,skipTraversal:true,onKeyEvent:(_,event){
      // A text field owns its editing keys, and no shortcut can bypass a
      // modal route, the Auto lock or a pending save/transfer.
      if(event is KeyUpEvent&&event.logicalKey==LogicalKeyboardKey.backslash&&showOriginal){
        endHold();return KeyEventResult.handled;
      }
      if(event is! KeyDownEvent||!desktopCommandsAvailable)
        return KeyEventResult.ignored;
      final keyboard=HardwareKeyboard.instance;
      final key=event.logicalKey;
      final menus=showHome?homeMenus:editorMenus;
      if(editing&&key==LogicalKeyboardKey.escape&&desktopToolsAnchor.currentContext!=null&&desktopToolsMenu.isOpen){
        desktopToolsMenu.close();
        return KeyEventResult.handled;
      }
      if(key==LogicalKeyboardKey.f6&&!keyboard.isControlPressed&&!keyboard.isAltPressed&&
          !keyboard.isMetaPressed&&
          !desktopShortcutOverrides.containsValue(keyboard.isShiftPressed?'Shift+F6':'F6')&&
          (menus.fileKey.currentContext==null||!menus.bar.isOpen)&&
          desktopCycleEditorFocus(keyboard.isShiftPressed)){
        return KeyEventResult.handled;
      }
      if(desktopTextInputFocused())return KeyEventResult.ignored;
      if(editing&&ready&&!dragging&&!keyboard.isControlPressed&&!keyboard.isMetaPressed&&
          !keyboard.isShiftPressed&&!keyboard.isAltPressed&&(menus.fileKey.currentContext==null||!menus.bar.isOpen)){
        if(key==LogicalKeyboardKey.backslash&&hasTexture){
          updatePreview(()=>showOriginal=true);return KeyEventResult.handled;
        }
        if(desktopLayout.filmstripVisible&&desktopCanvasFocus.hasFocus&&
            (key==LogicalKeyboardKey.pageUp||key==LogicalKeyboardKey.pageDown)){
          final ids=stationRows().map((row)=>row[0] as String).toList();
          final pos=ids.indexOf(project),next=pos+(key==LogicalKeyboardKey.pageUp?-1:1);
          if(pos>=0&&next>=0&&next<ids.length)stationSelect(ids,ids[next]);
          return KeyEventResult.handled;
        }
      }
      // A closed Flutter menu cannot take focus until its controller opens it.
      // Leave Escape and arrow navigation to the menu's own focus scope.
      if(key==LogicalKeyboardKey.f10&&!keyboard.isControlPressed&&!keyboard.isShiftPressed&&
          !keyboard.isAltPressed&&!keyboard.isMetaPressed&&menus.fileKey.currentContext!=null&&
          !desktopShortcutOverrides.containsValue('F10')){
        if(menus.bar.isOpen){
          menus.bar.close();
        }else{
          menus.file.open();
        }
        return KeyEventResult.handled;
      }
      if(key==LogicalKeyboardKey.tab&&keyboard.isControlPressed&&
          !keyboard.isAltPressed&&!keyboard.isMetaPressed&&editing&&desktopTabs.length>1){
        final ids=desktopTabs.keys.toList(),index=ids.indexOf(project);
        if(index>=0){
          unawaited(desktopSwitchTab(ids[(index+(keyboard.isShiftPressed?-1:1))%ids.length]));
          return KeyEventResult.handled;
        }
      }
      if(_desktopMenuKey(event)){
        unawaited(desktopPreviewMenu(FocusManager.instance.primaryFocus!.rect.center,workspace:true));
        return KeyEventResult.handled;
      }
      if(key==LogicalKeyboardKey.escape&&editing&&desktopOptionsVisible&&!desktopHistoryVisible&&
          desktopPropertyFocus.context!=null&&desktopLayout.inspectorVisible&&!desktopFocusMode&&!dragging&&
          (menus.fileKey.currentContext==null||!menus.bar.isOpen)){
        setState(()=>desktopOptionsVisible=false);
        return KeyEventResult.handled;
      }
      if(key==LogicalKeyboardKey.escape&&editing&&desktopHistoryVisible&&
          !desktopFocusMode&&desktopLayout.inspectorVisible&&(menus.fileKey.currentContext==null||!menus.bar.isOpen)){
        setState(()=>desktopHistoryVisible=false);
        return KeyEventResult.handled;
      }
      if(event.logicalKey==LogicalKeyboardKey.escape&&desktopFullscreen&&!desktopFullscreenChanging&&(menus.fileKey.currentContext==null||!menus.bar.isOpen)){
        unawaited(desktopSetFullscreen(false));return KeyEventResult.handled;
      }
      if(editing&&!framing&&ready&&!busy&&!dragging&&(menus.fileKey.currentContext==null||!menus.bar.isOpen)&&
          keyboard.isControlPressed&&!keyboard.isAltPressed&&!keyboard.isMetaPressed){
        final plus=key==LogicalKeyboardKey.equal||key.keyLabel=='+'||key==LogicalKeyboardKey.numpadAdd;
        if(plus||key==LogicalKeyboardKey.minus||key==LogicalKeyboardKey.numpadSubtract){
          desktopStepZoom(plus);
          return KeyEventResult.handled;
        }
      }
      for(final command in desktopCommands()){
        if(command.enabled&&command.shortcut?.accepts(event,HardwareKeyboard.instance)==true){
          desktopExecuteCommand(command);return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    },child:FocusTraversalGroup(policy:ReadingOrderTraversalPolicy(),
      child:GestureDetector(behavior:HitTestBehavior.translucent,
        onSecondaryTapUp:(event)=>desktopPreviewMenu(event.globalPosition,workspace:true),child:child)));
  }

  void desktopNavigate(String id){
    if(!desktopCommandsAvailable)return;
    if(id=='editor'){
      if(values.isEmpty){pick();}else if(ready&&!editing)returnToEditor();
      return;
    }
    if(id=='library'){
      libraryManager(restoreDesktopTab:true);
      return;
    }
    desktopExecuteCommand(desktopCommands().firstWhere((c)=>c.id==id));
  }

  static const _destinations=<(String,IconData,String)>[
    ('Home',Icons.home_outlined,'home'),('Library',Icons.photo_library_outlined,'library'),
    ('Editor',Icons.tune,'editor'),('Batch',Icons.collections_outlined,'batchWorkspace'),
    ('Transfer',Icons.send_outlined,'finish'),
  ];

  static const _navDividerWidth=_WinSpace.panel;
  double get desktopHeaderButtonWidth=>_WinSpace.editorButton.width;
  double get desktopNavigationWidth=>(_destinations.length-1)*_WinSpace.editorButton.width+_navDividerWidth;

  // The compact editor header uses one consistent control box and glyph size
  // for Home, Undo and every destination, including the selected Editor.
  Widget desktopEditorHeaderButton({required Key key,required String tooltip,
      required IconData icon,required VoidCallback? onPressed,bool selected=false,Color? color}){
    final colors=Theme.of(context).colorScheme;
    return SizedBox.fromSize(size:_WinSpace.editorButton,
      child:IconButton(key:key,tooltip:tooltip,padding:EdgeInsets.zero,
        style:IconButton.styleFrom(
          shape:_desktopControlShape,
          disabledBackgroundColor:selected?colors.secondaryContainer:null,
          disabledForegroundColor:selected?colors.onSecondaryContainer:null),
        icon:_StudioIcon(icon,size:_WinSpace.editorIcon,color:color),onPressed:onPressed));
  }

  // Home already occupies the first slot in the editor app bar.
  Widget desktopEditorNavigation(List<DesktopCommand> commands){
    final enabled={for(final command in commands)if(command.enabled)command.id};
    return Row(mainAxisSize:MainAxisSize.min,children:[
      for(final (label,icon,id) in _destinations.skip(1))
        Semantics(selected:id=='editor',child:desktopEditorHeaderButton(
          key:ValueKey('windows-nav-$id'),tooltip:tr(label),selected:id=='editor',
          icon:id=='editor'?Icons.edit_outlined:icon,
          onPressed:id!='editor'&&enabled.contains(id)?()=>desktopNavigate(id):null)),
      const VerticalDivider(width:_navDividerWidth,indent:7,endIndent:7),
    ]);
  }

  Widget desktopDestinations(bool showHome,List<DesktopCommand> commands,
      {String? page,ValueChanged<String>? leave}){
    final active=page??(showHome?'Home':editing?'Editor':'Transfer');
    final byId={for(final command in commands)command.id:command};
    return PopupMenuButton<String>(key:const ValueKey('windows-destinations'),
      tooltip:tr('Navigate'),padding:EdgeInsets.zero,
      onSelected:leave??desktopNavigate,
      itemBuilder:(_)=>[for(final destination in _destinations)
        PopupMenuItem(value:destination.$3,enabled:active!=destination.$1&&
          (page!=null?(destination.$3!='finish'||values.isNotEmpty&&ready):
            destination.$3=='editor'?(showHome?byId['open']!.enabled:ready):byId[destination.$3]!.enabled),
          child:Row(children:[_StudioIcon(destination.$2,size:17),const SizedBox(width:10),
            Expanded(child:Text(tr(destination.$1))),if(active==destination.$1)const _StudioIcon(Icons.check,size:16)]))],
      child:Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Row(children:[
        Text(tr(active),style:Theme.of(context).textTheme.labelMedium),const _StudioIcon(Icons.arrow_drop_down,size:16)])));
  }

  // Shared selection state for the menu bar and right-click menu. Null
  // means an ordinary action rather than a checked/toggleable item.
  bool? desktopCommandChecked(String id)=>switch(id){
    'tool-Legacy profiles'=>includeLegacyProfiles,
    'grid'=>showGrid,'fullscreen'=>desktopFullscreen,'focus'=>desktopFocusMode,
    'historyPanel'=>desktopHistoryVisible,'dockHistory'=>stationHistory,
    'workspaceComfort'=>stationComfort,'splitCompare'=>referenceSettings!=null,
    'loupe'=>inspectMode,'simulationPreview'=>stationLabel=='Simulation',
    _=>id.startsWith('section-')?id=='section-$section':
      id.startsWith('preview-')?id=='preview-$stationLabel':null,
  };

  Widget desktopMenuEntry(DesktopCommand command,ButtonStyle style){
    final checked=desktopCommandChecked(command.id);
    final icon=switch(command.id){
      'open'=>Icons.folder_open,'save'=>Icons.save_alt,'phoneTap'=>Icons.nfc,'library'=>Icons.photo_library_outlined,
      'undo'=>Icons.undo,'redo'=>Icons.redo,'copy'=>Icons.copy,'paste'=>Icons.paste,
      'settings'=>Icons.settings_outlined,'help'=>Icons.help_outline,'palette'=>Icons.search,
      'home'=>Icons.home_outlined,'auto'=>Icons.auto_awesome_outlined,
      'sectionOptions'=>Icons.tune,'tool-History'=>Icons.history,'tool-Send'=>Icons.send_outlined,
      'tool-Reset'=>Icons.restart_alt,'tool-Auto preferences'=>Icons.auto_fix_high_outlined,
      'tool-Simulation'=>Icons.preview_outlined,'tool-Report'=>Icons.description_outlined,
      'tool-Lab'=>Icons.science_outlined,'tool-Shadow inspection'=>Icons.tonality,_=>null,
    };
    final reason=switch(command.id){
      'reveal'=>'Export a file first','phoneTap'||'save'=>'Finish editing a photo first',
      'defaultExport'=>'Choose an export folder and finish editing first',
      'undo'=>'No edit to undo','redo'=>'No edit to redo','pasteAdjustments'=>'Copy adjustments first',
      _=>busy?'Wait for the preview':values.isEmpty?'Open a photo first':'Unavailable in this view',
    };
    return MenuItemButton(style:style,shortcut:command.shortcut,
      leadingIcon:SizedBox.square(dimension:18,child:checked==true?const _StudioIcon(Icons.check,size:16):
        icon==null?null:_StudioIcon(icon,size:16)),
      onPressed:command.enabled?()=>desktopExecuteCommand(command):null,
      child:command.enabled?Text(tr(command.label)):Tooltip(message:tr(reason),child:Text(tr(command.label))));
  }

  Widget desktopSearchButton(List<DesktopCommand> commands,{bool showHome=false,bool editor=false}){
    final colors=Theme.of(context).colorScheme;
    if(editor)return desktopEditorHeaderButton(key:const ValueKey('windows-command-search'),
      tooltip:desktopCommandTooltip('Search commands','palette'),icon:Icons.search,
      onPressed:commands.firstWhere((command)=>command.id=='palette').run);
    return IconButton(key:const ValueKey('windows-command-search'),
      tooltip:desktopCommandTooltip('Search commands','palette'),
      // Keep the locked Home surface visually stable during editor teardown.
      color:colors.onSurfaceVariant,
      disabledColor:showHome&&homeReturnPrepared?colors.onSurfaceVariant:null,
      padding:EdgeInsets.zero,icon:const _StudioIcon(Icons.search,size:17),onPressed:commands.firstWhere((command)=>command.id=='palette').run);
  }

  Widget desktopEditorTitle(Widget content,List<DesktopCommand> commands){
    return Row(children:[
      desktopSearchButton(commands,editor:true),
      const SizedBox(width:8),
      Expanded(child:content),
    ]);
  }

  List<Widget> desktopMenuGroups(String menu,Iterable<DesktopCommand> commands,ButtonStyle style,
      {required bool editor,required bool ready}){
    final groups=desktopTaskGroups(menu,commands,editor:editor,pro:proEdit,ready:ready);
    return [
      for(int i=0;i<groups.length;i++)...[
        if(i>0)const Divider(height:5),
        for(final command in groups[i])desktopMenuEntry(command,style),
      ],
    ];
  }

  Widget desktopMenuLayer(bool showHome,Widget child){
    if(!_desktop||(desktopFullscreen&&desktopFocusMode&&editing))return child;
    return LayoutBuilder(builder:(ctx,box){
      // Snapped Ready windows reserve their short layout for the proof and
      // its Edit/Export actions. Home and the editor have a compact menu.
      final compactMenu=showHome||editing;
      if(box.maxWidth<(compactMenu?760:1080)||MediaQuery.textScalerOf(ctx).scale(16)>20.8)return child;
      final colors=Theme.of(ctx).colorScheme;
      final compact=_desktopVisual.density=='Compact';
      final height=compact?24.0:26.0;
      final type=Theme.of(ctx).textTheme.bodyMedium!.copyWith(fontSize:13);
      final button=TextButton.styleFrom(minimumSize:Size(0,height),
        tapTargetSize:MaterialTapTargetSize.shrinkWrap,textStyle:type,
        padding:const EdgeInsets.symmetric(horizontal:10),
        shape:_desktopControlShape);
      final commands=desktopCommands();
      final menus=showHome?homeMenus:editorMenus;
      final recent=desktopRecentCommands.available(commands);
      final favourites=DesktopFavouriteCommands.resolve(desktopToolbar.ordered(desktopFavouriteIds),commands);
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        DecoratedBox(decoration:BoxDecoration(color:colors.surface,
          border:Border(bottom:BorderSide(color:colors.outlineVariant))),
          child:SizedBox(key:const ValueKey('windows-menu-row'),height:height,child:Row(children:[
            Expanded(child:MenuBar(controller:menus.bar,
              key:const ValueKey('windows-command-menu'),style:const MenuStyle(
                padding:WidgetStatePropertyAll(EdgeInsets.zero),
                elevation:WidgetStatePropertyAll(0)),children:[
                // Keep menu targets stationary as the recent list changes.
                for(final menu in ['File','Edit','View','Image','Tools','Help','Recent'])
                  if(menu!='Recent'||recent.isNotEmpty)
                    SubmenuButton(key:menu=='File'?menus.fileKey:null,style:button,
                      controller:menu=='File'?menus.file:null,
                      menuStyle:const MenuStyle(padding:WidgetStatePropertyAll(EdgeInsets.all(4))),
                      menuChildren:[
                        ...desktopMenuGroups(menu,menu=='Recent'?recent:commands,
                          menu=='Tools'?button.copyWith(minimumSize:const WidgetStatePropertyAll(Size(0,32))):button,
                          editor:!showHome&&editing,ready:!showHome&&!editing&&ready),
                        if(menu=='View'&&!showHome&&editing)...[
                          const Divider(height:5),
                          SubmenuButton(key:const ValueKey('windows-preview-stage-menu'),
                            style:button,menuChildren:[
                              for(final command in commands.where((c)=>c.menu=='Preview'))
                                desktopMenuEntry(command,button),
                            ],child:Text(tr('Preview'))),
                          SubmenuButton(key:const ValueKey('windows-workspace-presets'),
                            style:button,menuChildren:[
                              for(final command in commands.where((c)=>c.menu=='Workspace'))
                                if(command.id!='workspaceCustom'||stationCustom!=null)
                                  desktopMenuEntry(command,button),
                            ],child:Text(tr('Workspace'))),
                        ],
                      ],child:Text(tr(menu))),
              ])),
            const SizedBox(width:6),
            if((showHome||!editing)&&box.maxWidth>=960)desktopDestinations(showHome,commands),
            if(box.maxWidth>=1080&&desktopToolbarRestored&&desktopToolbar.visible&&
                favourites.isNotEmpty&&box.maxHeight>=680)
              SizedBox(width:box.maxWidth*.36,child:desktopFavouriteStrip(
                favourites,commands.firstWhere((command)=>command.id=='customToolbar'))),
            if(showHome||!editing)desktopSearchButton(commands,showHome:showHome),
          ]))),
        Expanded(child:child),
      ]);
    });
  }

  Future<void> desktopPreviewMenu(Offset position,{bool workspace=false})async{
    if(!desktopCommandsAvailable)return;
    const previewIds=['fullscreen','preview','originalCompare','detachPreview','detachOtherDisplay',
      'resetZoom','grid','splitCompare','loupe','simulationPreview','simulationSettings',
      'preview-Original','preview-Adjusted','preview-Rendered','section-Frame','sectionOptions','palette'];
    final ids=!workspace?previewIds:
      editing?['undo','redo','copyAdjustments','pasteAdjustments','tools','finish',...previewIds]:
      values.isEmpty?['open','folder','paste','collage','batchWorkspace','library','settings','help']:
      ['save','defaultExport','reveal','copy','preview','detachPreview','library','home'];
    final commands=desktopCommands().where((c)=>ids.contains(c.id)&&
      (c.id!='sectionOptions'||proEdit)&&(!workspace||c.enabled)).toList();
    if(commands.isEmpty)return;
    final selection=await showMenu<String>(context:context,
      position:RelativeRect.fromSize(position&Size.zero,MediaQuery.sizeOf(context)),
      items:[for(final command in commands)
        if(desktopCommandChecked(command.id) case final bool checked)
          CheckedPopupMenuItem<String>(value:command.id,checked:checked,
            enabled:command.enabled,child:Text(tr(command.label)))
        else PopupMenuItem<String>(value:command.id,
          enabled:command.enabled,child:Text(tr(command.label)))]);
    if(selection==null||!mounted||!desktopCommandsAvailable)return;
    for(final command in desktopCommands()){
      if(command.id==selection){desktopExecuteCommand(command);return;}
    }
  }

  Future<void> openDesktopCommandPalette()async{
    if(!desktopCommandsAvailable)return;
    final previous=FocusManager.instance.primaryFocus;
    final commands=desktopCommands().where((c)=>c.id!='palette').toList();
    ModalRoute<dynamic>? route;
    final selected=await showDialog<String>(context:context,builder:(ctx){
      route=ModalRoute.of(ctx);
      return DesktopCommandPalette(commands:commands,favourites:desktopFavouriteIds,
        recent:desktopRecentCommands.ids);
    });
    await route?.completed;
    if(!mounted||!desktopCommandsAvailable)return;
    if(selected==null){
      if(previous?.context?.mounted==true&&previous!.canRequestFocus&&
          ModalRoute.isCurrentOf(context)==true)previous.requestFocus();
      return;
    }
    for(final command in desktopCommands()){
      if(command.id==selected){desktopExecuteCommand(command);return;}
    }
  }
}


/// Session-local support view. Copy is explicit and includes only safe events.
class DesktopDiagnosticsDialog extends StatelessWidget{
  final DesktopDiagnosticLog log;
  const DesktopDiagnosticsDialog({super.key,required this.log});
  @override Widget build(BuildContext context)=>ValueListenableBuilder<List<DesktopDiagnosticEvent>>(
    valueListenable:log,builder:(ctx,events,_){
      final media=MediaQuery.of(ctx);
      final compact=media.size.height<420+math.max(0.0,media.textScaler.scale(24)-24)*3;
      Future<void> copy()async{
        try{await Clipboard.setData(ClipboardData(text:log.report));}
        catch(e){if(context.mounted)notice(context,tr('Could not copy'),failure:true);}
      }
      final theme=Theme.of(ctx);
      final secondary=highContrast?theme.colorScheme.onSurface:theme.colorScheme.onSurfaceVariant;
      final durationStyle=theme.textTheme.bodyMedium?.copyWith(
        color:secondary,fontFeatures:const [ui.FontFeature.tabularFigures()]);
      final list=events.isEmpty?Center(child:Padding(
        padding:const EdgeInsets.all(12),child:Text(tr('No diagnostic events'),
          textAlign:TextAlign.center,style:theme.textTheme.bodyMedium?.copyWith(color:secondary)))):
        ListView.separated(itemCount:events.length,
          separatorBuilder:(_,__)=>const Divider(height:1),
          itemBuilder:(_,i){
            final event=events[i],status=tr(event.succeeded?'OK':'Error');
            final duration='${event.elapsed.inMilliseconds} ms';
            final statusStyle=theme.textTheme.bodyMedium?.copyWith(
              fontWeight:FontWeight.w600,color:highContrast?theme.colorScheme.onSurface:
                event.succeeded?secondary:theme.colorScheme.error);
            return Padding(key:ValueKey('windows-diagnostic-row-$i'),
              padding:EdgeInsetsDirectional.fromSTEB(8,compact?5:8,8,compact?5:8),
              child:LayoutBuilder(builder:(ctx,box){
                final columns=!compact&&box.maxWidth>=340&&media.textScaler.scale(16)<=20.8;
                final name=Text(event.method,style:theme.textTheme.bodyMedium);
                if(!columns)return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  name,const SizedBox(height:3),
                  Text('$duration · $status',style:durationStyle),
                ]);
                return Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Expanded(flex:5,child:name),const SizedBox(width:12),
                  Expanded(flex:2,child:Text(duration,textAlign:TextAlign.end,style:durationStyle)),
                  const SizedBox(width:12),
                  Expanded(flex:2,child:Text(status,textAlign:TextAlign.end,style:statusStyle)),
                ]);
              }));
          });
      if(compact){
        return Dialog(insetPadding:const EdgeInsets.all(8),child:ConstrainedBox(
          constraints:const BoxConstraints(maxWidth:568,maxHeight:440),
          child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
            Row(children:[
              Expanded(child:Text(tr('Desktop diagnostics'),maxLines:1,overflow:TextOverflow.ellipsis,
                style:Theme.of(ctx).textTheme.titleLarge)),
              IconButton(tooltip:tr('Close'),onPressed:()=>Navigator.pop(ctx),
                icon:const _StudioIcon(Icons.close)),
            ]),
            Expanded(child:list),
            Row(children:[
              IconButton(tooltip:tr('Clear'),onPressed:events.isEmpty?null:log.clear,
                icon:const _StudioIcon(Icons.delete_outline)),
              IconButton(tooltip:tr('Copy'),onPressed:events.isEmpty?null:copy,
                icon:const _StudioIcon(Icons.copy)),
            ]),
          ]))));
      }
      return AlertDialog(title:Text(tr('Desktop diagnostics')),
        titlePadding:const EdgeInsetsDirectional.fromSTEB(20,16,20,8),
        contentPadding:const EdgeInsetsDirectional.fromSTEB(12,4,12,4),
        actionsPadding:const EdgeInsetsDirectional.fromSTEB(12,4,16,8),
        content:SizedBox(width:520,height:math.min(400.0,media.size.height*.45),child:list),
        actions:[
          TextButton(onPressed:events.isEmpty?null:log.clear,child:Text(tr('Clear'))),
          TextButton(onPressed:events.isEmpty?null:copy,child:Text(tr('Copy'))),
          TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close'))),
        ]);
    });

}

// Only vertical mouse wheels need translation. Let Flutter handle native
// horizontal signals, Shift+wheel, touch gestures and trackpads.
class DesktopStripWheel extends StatelessWidget {
  final Widget child;
  const DesktopStripWheel({super.key,required this.child});
  @override Widget build(BuildContext context)=>Listener(
    behavior:HitTestBehavior.translucent,
    onPointerSignal:(event){
      if(event is! PointerScrollEvent||event.kind!=PointerDeviceKind.mouse||
          event.scrollDelta.dx!=0||event.scrollDelta.dy==0)return;
      final keys=HardwareKeyboard.instance;
      if(keys.isShiftPressed||keys.isControlPressed||keys.isAltPressed||keys.isMetaPressed)return;
      final position=Scrollable.maybeOf(context,axis:Axis.horizontal)?.position;
      if(position==null||!position.hasContentDimensions)return;
      final delta=event.scrollDelta.dy;
      if(delta>0?position.extentAfter==0:position.extentBefore==0)return;
      GestureBinding.instance.pointerSignalResolver.register(event,(_)=>position.pointerScroll(delta));
    },child:child);
}

class _PaletteEntry {
  final DesktopCommand command;
  final String title,menu,shortcut;
  late final String lower=title.toLowerCase();
  late final String text='$lower $menu $shortcut'.toLowerCase();
  _PaletteEntry(this.command):title=tr(command.label),menu=tr(command.menu),
    shortcut=DesktopShortcutBindings.token(command.shortcut)==DesktopShortcutBindings.off?
      '':DesktopShortcutBindings.token(command.shortcut);
}

class DesktopCommandPalette extends StatefulWidget {
  final List<DesktopCommand> commands;
  final List<String> favourites,recent;
  const DesktopCommandPalette({super.key,required this.commands,
    required this.favourites,required this.recent});
  @override State<DesktopCommandPalette> createState()=>_DesktopCommandPaletteState();
}

class _DesktopCommandPaletteState extends State<DesktopCommandPalette>{
  final input=TextEditingController(),scroll=ScrollController();
  late final focus=FocusNode(onKeyEvent:handle);
  late final entries={for(final c in widget.commands)c.id:_PaletteEntry(c)};
  late final favourites=widget.favourites.where((id)=>entries[id]?.command.enabled==true).toSet();
  late final recent=widget.recent.where((id)=>entries[id]?.command.enabled==true).toSet();
  late final initial=[for(final id in {...favourites,...recent,...entries.keys})entries[id]!];
  late List<_PaletteEntry> rows=initial;
  int selected=-1;
  bool filtering=false;
  int browseSelection=-1;
  double browseRow=0;
  double extent=76;
  bool closing=false;
  @override void dispose(){focus.dispose();input.dispose();scroll.dispose();super.dispose();}

  void filter(String value){
    final query=value.trim().toLowerCase();
    final words=query.split(RegExp(r'\s+'));
    if(!filtering&&query.isNotEmpty){
      browseSelection=selected;
      browseRow=scroll.hasClients?scroll.offset/extent:0;
    }
    final restoring=filtering&&query.isEmpty;
    filtering=query.isNotEmpty;
    final ranked=[for(int i=0;i<3;i++)<_PaletteEntry>[]];
    if(query.isNotEmpty){
      for(final entry in initial){
        if(!words.every(entry.text.contains))continue;
        final exact=entry.lower==query||entry.shortcut.toLowerCase()==query;
        ranked[exact?0:entry.lower.startsWith(query)?1:2].add(entry);
      }
    }
    setState((){
      rows=query.isEmpty?initial:ranked.expand((group)=>group).toList();
      selected=query.isEmpty?browseSelection:rows.indexWhere((e)=>e.command.enabled);
    });
    if(restoring){
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(!mounted||filtering||!scroll.hasClients)return;
        scroll.jumpTo((browseRow*extent).clamp(0.0,scroll.position.maxScrollExtent).toDouble());
      });
      return;
    }
    if(scroll.hasClients)scroll.jumpTo(0);
    reveal();
  }

  void reveal(){
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||!scroll.hasClients||selected<0)return;
      final p=scroll.position,start=selected*extent;
      final target=start<p.pixels?start:math.max(p.pixels,start+extent-p.viewportDimension);
      if(target!=p.pixels)scroll.jumpTo(target.clamp(0.0,p.maxScrollExtent).toDouble());
    });
  }

  void choose(int index){
    if(closing||index<0||!rows[index].command.enabled||ModalRoute.isCurrentOf(context)!=true)return;
    closing=true;
    Navigator.pop(context,rows[index].command.id);
  }

  KeyEventResult handle(FocusNode node,KeyEvent event){
    final keys=HardwareKeyboard.instance;
    if(event is KeyUpEvent||keys.isControlPressed||keys.isShiftPressed||keys.isAltPressed||
        keys.isMetaPressed||!input.value.composing.isCollapsed)return KeyEventResult.ignored;
    final key=event.logicalKey;
    if(key==LogicalKeyboardKey.enter||key==LogicalKeyboardKey.numpadEnter){
      if(event is KeyDownEvent)choose(selected);
      return KeyEventResult.handled;
    }
    if(key==LogicalKeyboardKey.pageDown||key==LogicalKeyboardKey.pageUp){
      if(rows.isEmpty||!scroll.hasClients)return KeyEventResult.handled;
      final direction=key==LogicalKeyboardKey.pageDown?1:-1;
      final page=math.max(1,(scroll.position.viewportDimension/extent).floor());
      final origin=selected<0?(direction>0?-1:rows.length):selected;
      // Cross a fully disabled page instead of trapping keyboard focus.
      final boundary=(origin+direction*page).clamp(0,rows.length-1).toInt();
      var index=boundary;
      while(index>=0&&index<rows.length&&!rows[index].command.enabled){index+=direction;}
      if(index<0||index>=rows.length){
        index=boundary;
        while(index!=origin&&!rows[index].command.enabled){index-=direction;}
      }
      if(index!=origin){
        setState(()=>selected=index);
        reveal();
      }
      return KeyEventResult.handled;
    }
    final step=key==LogicalKeyboardKey.arrowDown?1:key==LogicalKeyboardKey.arrowUp?-1:0;
    if(step==0)return KeyEventResult.ignored;
    var i=selected<0&&step<0?rows.length:selected;
    for(var count=0;count<rows.length;count++){
      i=(i+step)%rows.length;
      if(rows[i].command.enabled){
        setState(()=>selected=i);
        reveal();
        break;
      }
    }
    return KeyEventResult.handled;
  }

  @override Widget build(BuildContext context){
    final browsing=input.text.trim().isEmpty;
    final theme=Theme.of(context),colors=theme.colorScheme;
    final scaled=MediaQuery.textScalerOf(context).scale(16);
    // Normal desktop text can fit more two-line command rows. Retain the
    // roomy extent for enlarged text and high contrast, and keep fixed
    // extents so keyboard paging/reveal uses the same actual row geometry.
    final previousExtent=extent;
    final enlarged=scaled>20.8;
    // At enlarged text use the full row width for the command, then show
    // the category and key binding below without shrinking the shortcut.
    extent=enlarged?scaled*4+14:highContrast?math.max(62.0,scaled*3+14):
      math.max(54.0,scaled*2.5+14);
    if(previousExtent!=extent&&selected>=0)reveal();
    void clearSearch(){input.clear();filter('');focus.requestFocus();}
    final field=TextField(controller:input,focusNode:focus,autofocus:true,onChanged:filter,
      decoration:InputDecoration(isDense:true,prefixIcon:const _StudioIcon(Icons.search,size:19),
        hintText:tr('Search commands'),suffixIcon:input.text.isEmpty?null:IconButton(
          tooltip:tr('Clear search'),icon:const _StudioIcon(Icons.clear),
          onPressed:clearSearch)));
    final results=Expanded(child:rows.isEmpty?Center(child:Semantics(liveRegion:true,
      child:SingleChildScrollView(primary:false,padding:const EdgeInsets.all(8),
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          Text(tr('No matching options'),textAlign:TextAlign.center,style:theme.textTheme.bodyMedium),
          if(!browsing)TextButton(key:const ValueKey('windows-clear-empty-search'),
            onPressed:clearSearch,child:Text(tr('Clear search'))),
        ])))):
      ListView.builder(key:const ValueKey('windows-palette-results'),controller:scroll,
      itemExtent:extent,itemCount:rows.length,itemBuilder:(ctx,index){
        final entry=rows[index],id=entry.command.id;
        final favourite=browsing&&favourites.contains(id);
        final history=browsing&&!favourite&&recent.contains(id);
        final category=favourite?tr('Favourites'):history?tr('Recent'):entry.menu;
        final key=favourite?'windows-favourite-palette-$id':history?
          'windows-recent-command-$id':'windows-palette-$id';
        final detail=[if(category!=entry.title)category,if(entry.shortcut.isNotEmpty)entry.shortcut].join(' · ');
        return ListTile(key:ValueKey(key),enabled:entry.command.enabled,dense:true,
          contentPadding:EdgeInsets.symmetric(horizontal:highContrast?12:10),
          titleTextStyle:theme.textTheme.bodyMedium?.copyWith(fontWeight:
            selected==index?FontWeight.w600:FontWeight.w500),
          subtitleTextStyle:theme.textTheme.bodySmall,
          selected:selected==index,selectedTileColor:colors.primary.withOpacity(.12),
          shape:_desktopControlShape,
          title:Tooltip(message:entry.title,excludeFromSemantics:true,
            child:Text(entry.title,maxLines:enlarged?2:1,overflow:TextOverflow.ellipsis)),
          subtitle:enlarged?(detail.isEmpty?null:Text(detail,
            maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(
              fontFeatures:[ui.FontFeature.tabularFigures()]))):
            category==entry.title?null:Text(category,maxLines:1,overflow:TextOverflow.ellipsis),
          trailing:enlarged||entry.shortcut.isEmpty?null:Tooltip(message:entry.shortcut,excludeFromSemantics:true,
            child:ConstrainedBox(
              constraints:BoxConstraints(maxWidth:math.min(128.0,MediaQuery.sizeOf(ctx).width*.24)),
              child:FittedBox(fit:BoxFit.scaleDown,child:Container(
                decoration:BoxDecoration(borderRadius:BorderRadius.circular(4),
                  color:highContrast?null:colors.surfaceContainerLow,
                  border:Border.all(color:colors.outlineVariant)),
                padding:const EdgeInsets.symmetric(vertical:2,horizontal:6),
                child:Text(entry.shortcut,style:theme.textTheme.bodySmall?.copyWith(
                  fontFeatures:const [ui.FontFeature.tabularFigures()])))))),
          onTap:entry.command.enabled?()=>choose(index):null);
      }));
    // Keep both search and results usable in snapped or short windows,
    // including large system text. The normal alert's title, padding and
    // actions can otherwise consume the entire height before the list.
    final media=MediaQuery.of(context);
    if(media.size.height<420+math.max(0.0,media.textScaler.scale(24)-24)*3){
      return Dialog(insetPadding:const EdgeInsets.all(8),child:ConstrainedBox(
        constraints:const BoxConstraints(maxWidth:548,maxHeight:420),
        child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
          Row(children:[
            Expanded(child:Text(tr('Search commands'),maxLines:1,overflow:TextOverflow.ellipsis,
              style:Theme.of(context).textTheme.titleLarge)),
            IconButton(tooltip:tr('Cancel'),onPressed:()=>Navigator.pop(context),
              icon:const _StudioIcon(Icons.close)),
          ]),
          field,const SizedBox(height:4),results,
        ]))));
    }
    return AlertDialog(title:Text(tr('Search commands')),
      titlePadding:const EdgeInsets.fromLTRB(20,18,20,8),
      contentPadding:const EdgeInsets.fromLTRB(20,0,20,8),
      actionsPadding:const EdgeInsets.fromLTRB(12,0,16,8),
      content:SizedBox(width:500,height:360,child:Column(children:[field,const SizedBox(height:6),results])),
      actions:[TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr('Cancel')))]);
  }
}
