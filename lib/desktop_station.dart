// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

const desktopStationLayouts=<String,DesktopWorkspaceLayout>{
  'Standard':DesktopWorkspaceLayout(navigationWidth:220,inspectorWidth:340),
  'Framing':DesktopWorkspaceLayout(navigationVisible:false,filmstripVisible:false),
  'Colour':DesktopWorkspaceLayout(inspectorWidth:420,filmstripVisible:false),
  'Dithering':DesktopWorkspaceLayout(navigationVisible:false,inspectorWidth:440),
  'Compare':DesktopWorkspaceLayout(navigationVisible:false,inspectorVisible:false,filmstripVisible:false),
  'Batch':DesktopWorkspaceLayout(filmstripHeight:116),
  'Minimal':DesktopWorkspaceLayout(navigationVisible:false,inspectorVisible:false),
};

double desktopPixelZoom(double width,double ratio,int percent)=>
    1200*percent/(100*width*ratio);

Rect desktopNavigatorRect(double zoom,Offset pan)=>Rect.fromCenter(
  center:const Offset(.5,.5)-pan/zoom,width:1/zoom,height:1/zoom);

Set<String> desktopStripSelection(List<String> ids,Set<String> selected,
    String? anchor,String target,{required bool range,required bool additive}){
  final result=additive?selected.intersection(ids.toSet()):<String>{};
  final a=ids.indexOf(anchor??''),b=ids.indexOf(target);
  if(b<0)return result;
  if(range&&a>=0){
    result.addAll(ids.getRange(math.min(a,b),math.max(a,b)+1));
  }else if(!result.add(target)){result.remove(target);}
  return result;
}

extension _Station on _StudioState {
  void stationLayout(String name){
    if(name=='Comfortable controls'){
      setState(()=>stationComfort=!stationComfort);return;
    }
    if(name=='Save layout'){
      setState(()=>stationCustom=desktopLayout);
      saveDesktopLayout();
      return;
    }
    final next=name=='Custom'?stationCustom:desktopStationLayouts[name];
    if(next==null)return;
    final tool=const {'Framing':'Frame','Colour':'Color','Dithering':'Dither'}[name];
    if(tool!=null)desktopSelectSection(tool);
    changeDesktopLayout(next);
    saveDesktopLayout();
  }

  String stationValue(String key,Map edit){
    final value=edit[key];
    if(value==null)return '—';
    if(const ['Profile','Color','Filter','Texture','Dither'].contains(key)){
      final names=catalog[key=='Dither'&&catalog['Profile'][edit['Profile']]=='Manga'?'Mono':key];
      if(names is List&&value is num&&value>=0&&value<names.length){
        return recipeLabel(key,names[value.toInt()],catalog,edit);
      }
    }
    return value.toString();
  }

  Future<bool> stationProfile(Map<String,num> next)async{
    if(!_desktop){change(next);return true;}
    final ticket=generation,id=project,base=defaults;
    final changes=[for(final k in values.keys)
      if(k!='Profile'&&next.containsKey(k)&&values[k]!=next[k]&&
        values[k]!=base[k]&&!_framing.contains(k))k];
    if(changes.isNotEmpty){
      const compatible={'Brightness','Contrast','Saturation','Clarity','Exposure'};
      final keep=changes.where(compatible.contains).toList();
      final result=await _motionActionDialog<int>(context,(ctx){
        final theme=Theme.of(ctx),media=MediaQuery.of(ctx);
        final inline=media.size.width>=560&&media.textScaler.scale(16)<=20.8;
        Widget changeRow(String k){
          final label=Text(sectionName(k),style:theme.textTheme.titleSmall);
          final numbers=theme.textTheme.bodyMedium?.copyWith(
            fontFeatures:const [ui.FontFeature.tabularFigures()]);
          Widget value(String title,String text,String id)=>Column(
            crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(tr(title),style:highContrast?theme.textTheme.bodyMedium:
                theme.textTheme.bodySmall?.copyWith(color:theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height:_WinSpace.micro),
              Text(text,key:ValueKey('windows-profile-change-$k-$id'),
                textDirection:num.tryParse(text)!=null?TextDirection.ltr:null,
                style:numbers),
            ]);
          final before=value('Current',stationValue(k,values),'current');
          final after=value('Selected',stationValue(k,next),'selected');
          // DesktopFormDialog uses intrinsic measurement. Its maximum
          // content width is known; do not nest a LayoutBuilder in it.
          final formWidth=math.min(460.0,math.max(0.0,media.size.width-56));
          final pairWidth=inline?(formWidth-_WinSpace.related)*3/5:formWidth;
          final beside=pairWidth>=210&&media.textScaler.scale(14)<=20.8;
          final pair=beside?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Expanded(child:before),const SizedBox(width:_WinSpace.related),
            Expanded(child:after),
          ]):Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            before,const SizedBox(height:_WinSpace.related),after,
          ]);
          return Padding(key:ValueKey('windows-profile-change-$k'),
            padding:const EdgeInsets.symmetric(vertical:_WinSpace.related),
            child:inline?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Expanded(flex:2,child:label),const SizedBox(width:_WinSpace.related),
              Expanded(flex:3,child:pair),
            ]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              label,const SizedBox(height:_WinSpace.related),pair,
            ]));
        }
        return DesktopFormDialog(title:tr('Replace adjustments?'),width:460,
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            for(int i=0;i<changes.length;i++)...[
              if(i>0)const Divider(height:1),changeRow(changes[i]),
            ],
            if(keep.isNotEmpty)...[
              const SizedBox(height:_WinSpace.group),
              Text('${tr("Keep tone adjustments")}: ${keep.map((k)=>sectionName(k)).join(", ")}',
                style:theme.textTheme.bodySmall),
            ],
          ]),
          actions:[
            TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            if(keep.isNotEmpty)OutlinedButton(onPressed:()=>Navigator.pop(ctx,1),child:Text(tr('Keep tone adjustments'))),
            FilledButton(onPressed:()=>Navigator.pop(ctx,2),child:Text(tr('Apply entire profile'))),
          ]);
      },conserveMotion:motionConserve);
      if(result==null||!mounted||!desktopCommandsAvailable||!editing||ticket!=generation||id!=project)return false;
      if(result==1)next={...next,for(final k in keep)k:values[k]!};
    }
    change(next);
    return true;
  }

  Future<void> stationSave()async{
    if(!editing||!desktopCommandsAvailable||dragging)return;
    final id=project,ticket=generation;
    final saved=await saveProject(flush:true);
    if(mounted&&id==project&&ticket==generation)notice(context,tr(saved?'Project saved':'Could not save project. Please try again.'));
  }

  Future<void> stationOutput(bool send)async{
    if(stationReviewing)return;
    stationReviewing=true;
    try{await reviewStationOutput(send);}finally{stationReviewing=false;}
  }

  Future<void> reviewStationOutput(bool send)async{
    if(!ready||!editing||!desktopCommandsAvailable||dragging||snap.isAnimating)return;
    final ticket=generation,id=project;
    bool current()=>mounted&&editing&&project==id&&ticket==generation&&ready&&
      desktopCommandsAvailable&&!dragging&&ModalRoute.isCurrentOf(context)==true;
    Uint8List? bytes;
    try{bytes=await bridge.invokeMethod<Uint8List>('desktopOutputProof');}
    catch(_){if(current())notice(context,tr('Preview unavailable'));return;}
    if(!current())return;
    if(bytes==null||!_comparisonPngIntact(bytes)||ByteData.sublistView(bytes).getUint32(16)!=1200||
        ByteData.sublistView(bytes).getUint32(20)!=1600){
      notice(context,tr('Preview unavailable'));return;
    }
    final source=original;
    final odd=((values['rotation']??0).toInt()~/90).isOdd;
    final w=source==null?0:source[odd?2:1] as int;
    final h=source==null?0:source[odd?1:2] as int;
    final border=2*(values['Border']??0);
    final sx=(1200-border)/math.max(1,w),sy=(1600-border)/math.max(1,h);
    final scale=(values['fill']==1?math.max(sx,sy):math.min(sx,sy))*(values['zoom']??1);
    final ok=await _motionActionDialog<bool>(context,(ctx){
      final theme=Theme.of(ctx),media=MediaQuery.of(ctx);
      final sideBySide=media.size.width>=610&&media.textScaler.scale(16)<=20.8;
      final preview=Image.memory(bytes!,key:const ValueKey('windows-output-preview'),
        width:150,height:200,filterQuality:FilterQuality.none);
      final details=Column(key:const ValueKey('windows-output-details'),
        mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(tr(send?'Send to Skipper via phone NFC':'Export PNG'),style:theme.textTheme.titleSmall),
          const SizedBox(height:_WinSpace.micro),
          Text('1200 × 1600 · PNG · ${tr("Portrait")}'),
          Text('${currentName("Profile")} · ${currentName("Dither")}'),
          const SizedBox(height:_WinSpace.related),
          Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            const _StudioIcon(Icons.check_circle_outline,size:_WinSpace.icon),
            const SizedBox(width:_WinSpace.related),
            Expanded(child:Text(tr('Six-colour raster · Render complete'))),
          ]),
          if(w>0||values['paper']==1)const SizedBox(height:_WinSpace.group),
          if(w>0)Text('${tr("Source")} · $w × $h',style:theme.textTheme.titleSmall),
          if(w>0&&scale>1.001)Text(tr('Source will be enlarged'),style:theme.textTheme.bodySmall),
          if(scale>sx+.001||scale>sy+.001)
            Text('${tr("Check cropped edges")} · ≈ ${(100*(1-math.min(1,sx/scale)*math.min(1,sy/scale))).round()}%',
              style:theme.textTheme.bodySmall),
          if(values['paper']==1)Text(tr('E Ink simulation is preview only'),style:theme.textTheme.bodySmall),
        ]);
      return DesktopFormDialog(title:tr('Review output'),width:510,
        content:sideBySide?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          preview,const SizedBox(width:_WinSpace.group),Expanded(child:details),
        ]):Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Center(child:preview),const SizedBox(height:_WinSpace.panel),details,
        ]),
        actions:[TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr(send?'Send to Skipper':'Export PNG')))]);
    },conserveMotion:motionConserve);
    if(ok!=true||!current())return;
    await finishEditing();
    if(!mounted||editing||!ready||ticket!=generation||id!=project||!desktopCommandsAvailable||
        ModalRoute.isCurrentOf(context)!=true)return;
    desktopCommands().firstWhere((c)=>c.id==(send?'phoneTap':'save')).run?.call();
  }

  Future<void> stationSwitchView(String name)async{
    final request=++stationRequest;
    if(name=='Simulation'){
      setState((){stationView='Rendered';stationRaster=null;});
      if(values['paper']!=1)change({'paper':1});
      return;
    }
    if(name=='Rendered'&&values['paper']!=1){
      setState((){stationView=name;stationRaster=null;});
      return;
    }
    final id=project,ticket=generation;
    final operation=name=='Original'?'desktopOriginalCrop':name=='Adjusted'?'desktopAdjustedCrop':'desktopOutputProof';
    Uint8List? data;
    try{data=await bridge.invokeMethod<Uint8List>(operation);}catch(_){/* handled below */}
    if(!mounted||!editing||id!=project||ticket!=generation||request!=stationRequest||
      !ready||dragging||!desktopCommandsAvailable||framing)return;
    if(data==null||!_comparisonPngIntact(data)){notice(context,tr('Preview unavailable'));return;}
    setState((){stationView=name;stationRaster=data;stationRevision=ticket;});
  }

  void stationToggleSimulation(){
    if(stationLabel=='Simulation'){change({'paper':0});}
    else{stationSwitchView('Simulation');}
  }

  bool get stationInspecting=>stationRaster!=null&&stationRevision==generation&&
      !dragging&&!framing&&reference==null&&ready;
  String get stationLabel=>stationInspecting?stationView:values['paper']==1?'Simulation':'Rendered';

  Widget stationMap()=>ValueListenableBuilder<int>(valueListenable:previewMotion,builder:(ctx,_,__){
    final bytes=stationInspecting?stationRaster:proof;
    if(inspectionZoom<=1||bytes==null||framing)return const SizedBox.shrink();
    final rect=desktopNavigatorRect(inspectionZoom,inspectionPan);
    final enabled=desktopCommandsAvailable&&!dragging;
    final theme=Theme.of(ctx);
    const size=Size(108,144);
    void move(Offset p){
      if(!desktopCommandsAvailable||dragging)return;
      stopInspectionWheel();
      updatePreview(()=>inspectionPan=inspectionClamp(-inspectionPoint(p,size)*inspectionZoom,inspectionZoom));
    }
    return Padding(padding:_WinSpace.panelInsets,child:Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        Text(tr('Navigator'),style:theme.textTheme.titleSmall),
        const SizedBox(height:_WinSpace.related),
        Center(child:Focus(canRequestFocus:enabled,onKeyEvent:(_,event){
          if(!enabled||(event is! KeyDownEvent&&event is! KeyRepeatEvent))return KeyEventResult.ignored;
          final keyboard=HardwareKeyboard.instance;
          if(keyboard.isControlPressed||keyboard.isAltPressed||keyboard.isMetaPressed||
              keyboard.isShiftPressed)return KeyEventResult.ignored;
          final direction=switch(event.logicalKey){
            LogicalKeyboardKey.arrowLeft=>const Offset(-1,0),
            LogicalKeyboardKey.arrowRight=>const Offset(1,0),
            LogicalKeyboardKey.arrowUp=>const Offset(0,-1),
            LogicalKeyboardKey.arrowDown=>const Offset(0,1),
            _=>null,
          };
          if(direction==null)return KeyEventResult.ignored;
          final current=desktopNavigatorRect(inspectionZoom,inspectionPan);
          final centre=current.center+direction*(current.width/4);
          move(Offset(centre.dx*size.width,centre.dy*size.height));
          return KeyEventResult.handled;
        },child:Builder(builder:(mapContext){
          final focus=Focus.of(mapContext);
          return Semantics(label:tr('Navigator'),enabled:enabled,focusable:enabled,
            child:MouseRegion(cursor:enabled?SystemMouseCursors.click:SystemMouseCursors.basic,
              child:SizedBox.fromSize(size:size,child:GestureDetector(
                key:const ValueKey('windows-navigator-map'),behavior:HitTestBehavior.opaque,
                onTapDown:enabled?(d){focus.requestFocus();move(d.localPosition);}:null,
                onPanUpdate:enabled?(d)=>move(d.localPosition):null,
                child:DecoratedBox(position:DecorationPosition.foreground,decoration:BoxDecoration(
                  border:Border.all(color:focus.hasFocus?theme.colorScheme.primary:theme.colorScheme.outlineVariant,
                    width:focus.hasFocus?2:1),borderRadius:_desktopControlRadius),
                  child:Stack(fit:StackFit.expand,children:[
                    Image.memory(bytes,fit:BoxFit.fill,gaplessPlayback:true,cacheWidth:216,excludeFromSemantics:true),
                    Positioned(left:size.width*rect.left,top:size.height*rect.top,
                      width:size.width*rect.width,height:size.height*rect.height,
                      child:DecoratedBox(key:const ValueKey('windows-navigator-region'),
                        decoration:BoxDecoration(border:Border.all(color:Colors.white,width:2),
                          boxShadow:const [BoxShadow(color:Colors.black45,blurRadius:2,blurStyle:BlurStyle.outer)]))),
                  ]))))));
        }))),
      ]));
  });

  void stationToggleDockHistory(){
    if(!desktopCommandsAvailable||!editing||dragging)return;
    stationPreviewStage(null);
    setState((){stationHistory=!stationHistory;desktopHistoryVisible=false;stationCatalog=null;});
    if(stationHistory&&!desktopLayout.inspectorVisible){
      changeDesktopLayout(desktopLayout.copyWith(inspectorVisible:true));saveDesktopLayout();
    }
  }

  Widget stationDiff(bool enabled){
    final base=defaults;
    final keys=values.keys.where((k)=>base.containsKey(k)&&values[k]!=base[k]).toList();
    final theme=Theme.of(context);
    final control=stationComfort?38.0:30.0;
    Widget comparison(String key)=>LayoutBuilder(
      key:ValueKey('windows-modified-value-$key'),builder:(ctx,box){
        final style=theme.textTheme.bodyMedium?.copyWith(
          fontFeatures:const [ui.FontFeature.tabularFigures()]);
        Widget field(String label,String value,String role)=>Column(
          crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
            Text(tr(label),style:highContrast?theme.textTheme.bodyMedium:
              theme.textTheme.bodySmall?.copyWith(color:theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height:_WinSpace.micro),
            Text(value,key:ValueKey('windows-modified-$role-$key'),
              textDirection:num.tryParse(value)!=null?TextDirection.ltr:null,style:style),
          ]);
        final original=field('Default',stationValue(key,base),'default');
        final current=field('Current',stationValue(key,values),'current');
        final beside=box.maxWidth>=200&&MediaQuery.textScalerOf(ctx).scale(14)<=20.8;
        return beside?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Expanded(child:original),const SizedBox(width:_WinSpace.related),Expanded(child:current),
        ]):Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          original,const SizedBox(height:_WinSpace.related),current,
        ]);
      });
    return ExpansionTile(key:PageStorageKey('windows-modified-$stationChanges'),
      initiallyExpanded:stationChanges,dense:true,tilePadding:_WinSpace.inspectorLabel,
      title:Text('${tr("Modified settings")} (${keys.length})',style:theme.textTheme.titleSmall),
      children:[for(final key in keys)
        Padding(key:ValueKey('windows-modified-row-$key'),
          padding:const EdgeInsetsDirectional.only(start:_WinSpace.related+_WinSpace.panel,
            end:_WinSpace.related,top:_WinSpace.micro,bottom:_WinSpace.micro),
          child:Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
              Text(sectionName(key),style:theme.textTheme.titleSmall),
              const SizedBox(height:_WinSpace.micro),
              comparison(key),
            ])),
            const SizedBox(width:_WinSpace.related),
            // Reserve the trailing column even for adjustments that cannot
            // be reset here, so translated values wrap at the same edge.
            SizedBox(width:control,height:control,key:ValueKey('windows-modified-slot-$key'),
              child:sliders.containsKey(key)&&reason(key)==null&&!_framing.contains(key)
                ?IconButton(key:ValueKey('windows-modified-reset-$key'),tooltip:tr('Reset'),
                    padding:EdgeInsets.zero,icon:const _StudioIcon(Icons.restore,size:_WinSpace.icon),
                    onPressed:enabled?()=>change({key:base[key]!}):null):null),
          ]))]);
  }

  Widget stationBrowser(String category,bool locked){
    final names=List.of(options(category)),base={...values},ticket=generation,id=project;
    Map<String,num> candidate(int index)=>category=='Profile'
      ?profileEdit(index,catalog,{...base})
      :{...base,category:index,if(category=='Dither')'PC-98':0};
    return Column(children:[
      Align(alignment:AlignmentDirectional.centerEnd,child:TextButton.icon(
        onPressed:()=>setState(()=>stationCatalog=null),icon:const _StudioIcon(Icons.close),label:Text(tr('Show adjustments')))),
      Expanded(child:AbsorbPointer(absorbing:locked||!ready,child:ExcludeFocus(excluding:locked||!ready,
        child:_OptionBrowser(category,names,base[category]!.toInt(),candidate,catalog:catalog,
          key:ValueKey((category,ticket,id,cataloguePro(category))),shelf:shelf,pro:cataloguePro(category),shared:optionCache,
          recommendation:recommendedOption(category),conserveMotion:motionConserve,
          derivativeBase:catalog['derivativeBase'] as String?,
          dockSelect:(index)async{
            if(!mounted||!editing||!desktopCommandsAvailable||ticket!=generation||id!=project||
                !ready||dragging||index<0||index>=names.length)return;
            if(category=='Profile'){
              if(!await stationProfile(candidate(index)))return;
            }else{change(candidate(index));}
            try{await shelf.used(category,names[index] as String);}catch(_){/* Optional recent list. */}
          })))),
    ]);
  }

  Widget stationDock(Widget inspector,bool locked)=>LayoutBuilder(builder:(ctx,box){
    if(!desktopHistoryVisible&&stationCatalog!=null)return stationBrowser(stationCatalog!,locked);
    if(!stationHistory||desktopHistoryVisible||box.maxHeight<380)return inspector;
    final height=stationHistoryHeight.clamp(120.0,box.maxHeight-200).toDouble();
    return Column(children:[Expanded(child:inspector),
      MouseRegion(cursor:SystemMouseCursors.resizeUpDown,child:GestureDetector(
        behavior:HitTestBehavior.opaque,onVerticalDragUpdate:(d)=>setState((){
          stationHistoryHeight=(height-d.delta.dy).clamp(120.0,box.maxHeight-200).toDouble();
        }),child:const Divider(height:14,thickness:2))),
      SizedBox(height:height,child:SingleChildScrollView(primary:false,child:desktopHistoryPanel(locked))),
    ]);
  });

  List stationRows(){
    final rows=projects.where((row)=>!stationFavourites||tags[row[0]]?['star']==true).toList();
    if(stationSort)rows.sort((a,b)=>_projectTitle(a,tags).compareTo(_projectTitle(b,tags)));
    return rows;
  }

  String stationStageId(Map<String,num> edit)=>'$project/${jsonEncode(edit)}';

  Future<void> stationNameStage(Map<String,num> edit)async{
    final key=stationStageId(edit),id=project;
    final name=await _nameDialog(context,tr('Name this history step (this session)'),
      initial:stationBookmarks[key]??'',desktopLabel:tr('Name'),conserveMotion:motionConserve);
    if(!mounted||name==null||project!=id)return;
    setState((){
      if(name.trim().isEmpty){stationBookmarks.remove(key);}
      else{stationBookmarks[key]=name.trim();}
    });
  }

  Future<void> stationPreviewStage(Map<String,num>? edit)async{
    final request=++stationHover,ticket=generation;
    if(stationHoverBytes!=null)updatePreview(()=>stationHoverBytes=null);
    if(edit==null||framing)return;
    await Future<void>.delayed(const Duration(milliseconds:320));
    bool valid()=>mounted&&request==stationHover&&ticket==generation&&desktopCommandsAvailable&&
        (desktopHistoryVisible||stationHistory)&&editing&&ready&&!dragging;
    if(!valid())return;
    try{
      final data=await bridge.invokeMethod<Uint8List>('optionPreview',{...edit,'previewWidth':300});
      if(valid()&&data!=null&&_comparisonPngIntact(data)){
        updatePreview((){stationHoverBytes=data;stationHoverRevision=ticket;});
      }
    }catch(_){/* An unavailable history preview must leave the approved view intact. */}
  }

  void stationSelect(List<String> ids,String id){
    final keyboard=HardwareKeyboard.instance;
    if(!keyboard.isShiftPressed&&!keyboard.isControlPressed){
      setState((){stationAnchor=id;stationSelection.clear();});
      if(id!=project)resumeProject(id);
      return;
    }
    final selected=desktopStripSelection(ids,stationSelection,stationAnchor??project,id,
      range:keyboard.isShiftPressed,additive:keyboard.isControlPressed);
    setState((){
      stationSelection..clear()..addAll(selected);
      if(!keyboard.isShiftPressed)stationAnchor=id;
    });
  }

  Future<void> stationStripMenu(String id,Offset location)async{
    final overlay=Overlay.of(context).context.findRenderObject() as RenderBox;
    final selected=stationSelection.contains(id)?stationSelection.where((key)=>projects.any((p)=>p[0]==key)).toList():[id];
    final action=await showMenu<String>(context:context,position:RelativeRect.fromRect(
      Rect.fromLTWH(location.dx,location.dy,1,1),Offset.zero&overlay.size),
      items:[
        PopupMenuItem(value:'batch',child:Text('${tr("Prepare favourites")} (${selected.length})')),
        PopupMenuItem(value:'copy',child:Text(tr('Duplicate'))),
        PopupMenuItem(value:'star',child:Text(tr(tags[id]?['star']==true?'Unfavourite':'Favourite'))),
        CheckedPopupMenuItem(value:'names',checked:stationNames,child:Text(tr('Show names'))),
        CheckedPopupMenuItem(value:'favourites',checked:stationFavourites,child:Text(tr('Favourites only'))),
        CheckedPopupMenuItem(value:'sort',checked:stationSort,child:Text(tr('Sort by name'))),
        if(stationSelection.isNotEmpty)PopupMenuItem(value:'clear',child:Text(tr('Clear selection'))),
      ]);
    if(action==null||!mounted||!editing||!desktopCommandsAvailable||!ready||dragging)return;
    if(action=='batch'){await stationBatch(selected);return;}
    if(action=='star'||action=='copy'){
      if(action=='copy'&&id==project&&!await saveProject(flush:true))return;
      if(mounted&&desktopCommandsAvailable)await projectAction(id,action);
      return;
    }
    setState((){
      if(action=='names')stationNames=!stationNames;
      if(action=='favourites'){stationFavourites=!stationFavourites;stationSelection.clear();}
      if(action=='sort')stationSort=!stationSort;
      if(action=='clear')stationSelection.clear();
    });
  }

  // Render separate favourites. Never write recipes into the target projects.
  Future<void> stationBatch(List<String> ids)async{
    final ticket=generation,source=project;
    if(ids.isEmpty)return;
    final recipe=desktopAdjustmentRecipe(values);
    final groups={'Profile and dithering','Tone and colour','Filters'};
    final selected={...groups};
    String group(String k){
      if(const ['Filter','Texture','Texture mix'].contains(k))return 'Filters';
      if(k=='Profile'||commands('Dither').contains(k))return 'Profile and dithering';
      return 'Tone and colour';
    }
    final ok=await _motionActionDialog<bool>(context,(ctx)=>StatefulBuilder(builder:(ctx,update){
      final theme=Theme.of(ctx);
      return DesktopFormDialog(title:'${tr("Prepare favourites")} (${ids.length})',width:420,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(tr('Keep each project’s framing and save new images to Favourites.'),
            style:theme.textTheme.bodyMedium),
          const SizedBox(height:_WinSpace.group),const Divider(height:1),
          const SizedBox(height:_WinSpace.micro),
          for(final g in groups)CheckboxListTile(
            key:ValueKey('windows-favourites-group-$g'),contentPadding:EdgeInsets.zero,
            controlAffinity:ListTileControlAffinity.leading,title:Text(tr(g)),value:selected.contains(g),
            onChanged:(v)=>update((){if(v==true){selected.add(g);}else{selected.remove(g);}})),
        ]),
        actions:[TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(onPressed:selected.isEmpty?null:()=>Navigator.pop(ctx,true),child:Text(tr('Apply')))]);
    }),conserveMotion:motionConserve);
    if(ok!=true||!mounted||ticket!=generation||source!=project||!desktopCommandsAvailable||dragging)return;
    setState(()=>picking=true);
    var saved=0;
    try{
      if(!await saveProject(flush:true)){if(mounted)notice(context,tr('Could not save project. Please try again.'));return;}
      for(final id in ids){
        if(!mounted||!foreground||project!=source||ticket!=generation)break;
        try{
          final raw=await bridge.invokeMethod<String>('libraryEdit',id);
          if(!mounted||raw==null)continue;
          final edit=restoreEdit(jsonDecode(raw) as Map,defaults,catalog);
          final merged={...edit,for(final e in recipe.entries)
            if(selected.contains(group(e.key))&&edit.containsKey(e.key))e.key:e.value};
          final safe=restoreEdit(merged,defaults,catalog);
          final result=await bridge.invokeMethod<bool>('libraryPin',{
            'id':id,'kind':'project','edit':safe,
            'details':jsonEncode({'project':id,'edit':safe,if(tags[id]?['album']!=null)'album':tags[id]['album']}),
          });
          if(result==true)saved++;
        }catch(_){/* Report partial success and leave selection available for retry. */}
      }
      if(mounted)notice(context,'${tr("Favourites")} · $saved / ${ids.length}');
    }finally{
      if(mounted)setState((){picking=false;savedShelfVersion++;if(saved==ids.length)stationSelection.clear();});
    }
  }
}
