// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Presentation-only preferences. No photo state or renderer keys live here.
/// Persisted on Windows separately from the portable workspace archive.
class DesktopWorkspaceLayout {
  final double navigationWidth,inspectorWidth;
  final bool navigationVisible,inspectorVisible,filmstripVisible;
  const DesktopWorkspaceLayout({this.navigationWidth=190,this.inspectorWidth=350,
    this.navigationVisible=true,this.inspectorVisible=true,this.filmstripVisible=true});
  factory DesktopWorkspaceLayout.fromJson(Object? raw){
    if(raw is! Map)return const DesktopWorkspaceLayout();
    double width(String key,double fallback,double min,double max){
      final value=raw[key];
      return value is num&&value.isFinite?value.clamp(min,max).toDouble():fallback;
    }
    bool visible(String key)=>raw[key] is bool?raw[key] as bool:true;
    return DesktopWorkspaceLayout(
      navigationWidth:width('navigationWidth',190,160,260),
      inspectorWidth:width('inspectorWidth',350,320,480),
      navigationVisible:visible('navigationVisible'),inspectorVisible:visible('inspectorVisible'),
      filmstripVisible:visible('filmstripVisible'));
  }
  Map<String,Object> toJson()=>{'navigationWidth':navigationWidth,'inspectorWidth':inspectorWidth,
    'navigationVisible':navigationVisible,'inspectorVisible':inspectorVisible,'filmstripVisible':filmstripVisible};
  DesktopWorkspaceLayout copyWith({double? navigationWidth,double? inspectorWidth,
    bool? navigationVisible,bool? inspectorVisible,bool? filmstripVisible})=>DesktopWorkspaceLayout.fromJson({
      ...toJson(),if(navigationWidth!=null)'navigationWidth':navigationWidth,
      if(inspectorWidth!=null)'inspectorWidth':inspectorWidth,
      if(navigationVisible!=null)'navigationVisible':navigationVisible,
      if(inspectorVisible!=null)'inspectorVisible':inspectorVisible,
      if(filmstripVisible!=null)'filmstripVisible':filmstripVisible,
    });

  /// At smaller logical sizes or large accessibility fonts, retain the
  /// proven compact editor rather than cramming three panels together.
  static bool fits(Size size,double scaledText)=>size.width>=1080&&size.height>=420&&scaledText<=20.8;

  ({double navigation,double inspector,double centre}) geometry(double width){
    const divider=8.0,centreMin=360.0,collapsed=48.0;
    final left=navigationVisible?navigationWidth:collapsed;
    final right=inspectorVisible?inspectorWidth:collapsed;
    final excess=math.max(0.0,left+right+2*divider+centreMin-width);
    final adjustedRight=inspectorVisible?math.max(320.0,right-excess):right;
    final adjustedLeft=navigationVisible?math.max(160.0,left-math.max(0.0,excess-(right-adjustedRight))):left;
    return (navigation:adjustedLeft,inspector:adjustedRight,centre:width-adjustedLeft-adjustedRight-2*divider);
  }
}

/// Slots deliberately contain the same controls and callbacks used on Android.
class DesktopWorkspaceShell extends StatelessWidget {
  final DesktopWorkspaceLayout layout;
  final Widget navigation,inspector,canvas,filmstrip,status;
  final ValueChanged<DesktopWorkspaceLayout> onLayoutChanged;
  final VoidCallback onLayoutSettled;
  const DesktopWorkspaceShell({super.key,required this.layout,required this.navigation,
    required this.inspector,required this.canvas,required this.filmstrip,required this.status,
    required this.onLayoutChanged,required this.onLayoutSettled});

  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(ctx,box){
    final g=layout.geometry(box.maxWidth);
    final rtl=Directionality.of(ctx)==TextDirection.rtl;
    Widget panel({required bool leading,required double width,required bool visible,required Widget content}){
      final label=tr(leading?'Navigation':'Adjustments');
      final toggle=IconButton(
        key:ValueKey(leading?'windows-toggle-navigation':'windows-toggle-inspector'),
        tooltip:tr(visible?(leading?'Hide navigation':'Hide adjustments'):(leading?'Show navigation':'Show adjustments')),
        icon:_StudioIcon(leading?Icons.view_sidebar_outlined:Icons.tune_rounded),
        onPressed:(){
          onLayoutChanged(leading?layout.copyWith(navigationVisible:!visible):layout.copyWith(inspectorVisible:!visible));
          onLayoutSettled();
        });
      return SizedBox(width:width,child:Material(
        key:ValueKey(leading?'windows-navigation-pane':'windows-inspector-pane'),
        color:Theme.of(ctx).colorScheme.surface,
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          if(visible)Row(children:[
            Expanded(child:Padding(padding:const EdgeInsetsDirectional.only(start:12),
              child:Text(label,style:Theme.of(ctx).textTheme.titleSmall,overflow:TextOverflow.ellipsis))),
            toggle,
          ])else toggle,
          if(visible)Expanded(child:content),
        ])));
    }
    Widget divider(bool leading,bool visible)=>SizedBox(width:8,
      child:visible?MouseRegion(cursor:SystemMouseCursors.resizeLeftRight,child:GestureDetector(
        key:ValueKey(leading?'windows-navigation-divider':'windows-inspector-divider'),
        behavior:HitTestBehavior.opaque,
        onHorizontalDragUpdate:(d){
          final delta=d.delta.dx*(rtl?-1:1);
          // Drag the visible width, not a larger preference clamped by the
          // current window. Resizing never mutates the underlying edit.
          onLayoutChanged(leading?layout.copyWith(navigationWidth:g.navigation+delta):
            layout.copyWith(inspectorWidth:g.inspector-delta));
        },
        onHorizontalDragEnd:(_)=>onLayoutSettled(),onHorizontalDragCancel:onLayoutSettled,
        child:Center(child:Container(width:1,color:Theme.of(ctx).dividerColor)))):
        Center(child:Container(width:1,color:Theme.of(ctx).dividerColor)));
    return Row(key:const ValueKey('windows-editor-workspace'),crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      panel(leading:true,width:g.navigation,visible:layout.navigationVisible,content:navigation),
      divider(true,layout.navigationVisible),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Expanded(child:ClipRect(key:const ValueKey('windows-canvas-pane'),child:canvas)),
        if(layout.filmstripVisible)filmstrip,
        status,
      ])),
      divider(false,layout.inspectorVisible),
      panel(leading:false,width:g.inspector,visible:layout.inspectorVisible,content:inspector),
    ]);
  });
}

extension _DesktopStudioWorkspace on _StudioState{
  Future<void> desktopToggleFullscreen()=>desktopSetFullscreen(!desktopFullscreen);

  Future<void> desktopSetFullscreen(bool desired)async{
    if(!_desktop||!mounted||desktopFullscreenChanging||desired==desktopFullscreen||
      (desired&&(!editing||!desktopCommandsAvailable)))return;
    final previousFocus=desktopFocusMode;
    setState(()=>desktopFullscreenChanging=true);
    try{
      await WindowsWindowMode.setFullscreen(desired);
      if(!mounted)return;
      setState((){
        desktopFullscreen=desired;
        if(desired){
          desktopFocusBeforeFullscreen=previousFocus;
          desktopFocusMode=true;
        }else{
          desktopFocusMode=desktopFocusBeforeFullscreen;
        }
      });
      // Leaving the editor while the platform reply was in flight must
      // not strand the Home or save screen in a borderless window.
      if(desired&&!editing){
        await WindowsWindowMode.setFullscreen(false);
        if(mounted)setState((){
          desktopFullscreen=false;
          desktopFocusMode=desktopFocusBeforeFullscreen;
        });
      }
    }catch(_){
      if(mounted)notice(context,tr('Could not change full-screen editing mode'));
    }finally{
      if(mounted)setState(()=>desktopFullscreenChanging=false);
    }
  }

  Future<void> restoreDesktopLayout()async{
    try{
      final raw=await bridge.invokeMethod<String>('desktopLayout');
      if(mounted&&desktopLayoutRevision==0&&raw!=null){
        final next=DesktopWorkspaceLayout.fromJson(jsonDecode(raw));
        setState(()=>desktopLayout=next);
      }
    }catch(_){/* A missing or corrupted local preference must not block editing. */}
  }
  void changeDesktopLayout(DesktopWorkspaceLayout next){
    setState((){desktopLayout=next;desktopLayoutRevision++;});
  }
  void saveDesktopLayout(){
    // The backend serialises these small writes in order. This file is
    // separate from projects, Android settings, profiles and workspace export.
    unawaited(bridge.invokeMethod<bool>('saveDesktopLayout',jsonEncode(desktopLayout.toJson())).then<void>((_){}).catchError((Object _){}));
  }

  /// Open or replace the independent, read-only window using the exact
  /// current approved proof. Returning to the editor leaves the snapshot
  /// open, and the title makes its frozen status explicit.
  Future<void> desktopDetachPreview({bool anotherDisplay=false})async{
    if(!_desktop||!desktopCommandsAvailable||!ready||comparingReference)return;
    final ticket=generation,id=project;
    bool same()=>mounted&&ready&&generation==ticket&&project==id&&
      ModalRoute.isCurrentOf(context)==true;
    setState(()=>comparingReference=true);
    try{
      final bytes=await _comparisonSnapshot();
      if(!same()||!foreground)return;
      if(bytes==null){notice(context,tr('Preview unavailable'));return;}
      final result=await WindowsPreviewWindow.open(rendered:bytes,anotherDisplay:anotherDisplay);
      if(same()&&anotherDisplay&&!result.onOtherDisplay){
        notice(context,result.displayCount<2?'No other display is connected':'Could not move the preview to another display');
      }
    }catch(_){if(same())notice(context,'Detached preview unavailable');}
    finally{if(mounted)setState(()=>comparingReference=false);}
  }

  /// The Windows host supplies the approved crop before colour processing.
  /// Inspection never modifies the recipe or requests a new dither render.
  Future<void> desktopCompareOriginal()async{
    if(!_desktop||!desktopCommandsAvailable||!editing||!ready||original==null||comparingReference)return;
    final ticket=generation,id=project;
    bool current()=>mounted&&foreground&&ready&&generation==ticket&&project==id&&
      editing&&ModalRoute.isCurrentOf(context)==true;
    setState(()=>comparingReference=true);
    try{
      final source=await bridge.invokeMethod<Uint8List>('desktopOriginalCrop');
      if(!current())return;
      final rendered=await _comparisonSnapshot();
      if(!current())return;
      bool fullFrame(Uint8List? bytes){
        if(bytes==null||!_comparisonPngIntact(bytes))return false;
        final header=ByteData.sublistView(bytes);
        return header.getUint32(16)==1200&&header.getUint32(20)==1600;
      }
      if(!fullFrame(source)||!fullFrame(rendered)){
        notice(context,tr('Preview unavailable'));return;
      }
      List<int>? pigments;
      try{pigments=desktopValidatedPigmentCounts(await bridge.invokeMethod<Object>('desktopPigmentCounts'));}
      catch(_){/* RGB inspection remains available without pigment metadata. */}
      if(!current())return;
      await openPage<void>(context,_DesktopOriginalCompare(source!,rendered!,pigments),
        waitForExit:true,conserveMotion:motionConserve);
    }catch(_){
      if(current())notice(context,tr('Preview unavailable'));
    }finally{if(mounted)setState(()=>comparingReference=false);}
  }

  Widget adaptiveEditorCanvas()=>!_desktop?editorCanvas():LayoutBuilder(builder:(ctx,box){
    if(!(desktopFullscreen&&desktopFocusMode)&&
      !DesktopWorkspaceLayout.fits(box.biggest,MediaQuery.textScalerOf(ctx).scale(16))){
      return editorCanvas();
    }
    return desktopEditorCanvas();
  });

  Widget desktopEditorCanvas()=>AutoProgressMotion(active:analysing,run:autoRun,
    fraction:autoWidth==0||progress==0?null:math.min(.99,progress),conserve:motionConserve,
    expectedInterval:autoExpectedInterval,stage:autoWidth,
    builder:(ctx,motion){
      final locked=autoLocked||picking||returningHome||finishingEditor||openingTransfer;
      final protect=analysing||autoVisualFinishing;
      final canOpen=ready&&!locked&&!busy;
      // Auto and the renderer keep their authoritative progress and
      // cancellation logic. Only their placement is different on desktop.
      final canvas=Column(children:[
        Expanded(child:ClipRect(key:const ValueKey('auto-preview-pane'),
          child:_OperationRoom(active:protect,animate:motion.animate,
            child:ExcludeFocus(excluding:locked,child:IgnorePointer(ignoring:locked,
              child:preview(frameLight:protect?NeonFrame(
                key:ValueKey('auto-frame-effect-$autoRun'),style:NeonFrameStyle.analysis,
                complete:autoVisualFinishing&&!busy,
                animate:foreground&&_operationArtworkEnabled(ctx)&&TickerMode.of(ctx),
                lightweight:motionConserve,onFinish:(){
                  if(mounted&&autoVisualFinishing)setState(()=>autoVisualFinishing=false);
                }):null)))))),
        if(failed)TextButton(onPressed:retryEditorPreview,child:Text(tr('Retry preview'))),
        if(analysing)autoStatus(motion)
        else if(autoResults!=null)autoBanner(autoResults!,motion),
        SizedBox(height:6,child:analysing?motion.bar(key:const ValueKey('auto-progress'),
          label:tr('Auto progress'),value:autoWidth==0?tr('Analysing colours'):'$autoProgressPercent%'):
          busy||picking?LinearProgressIndicator(value:_motionEnabled(ctx)&&!motionConserve?null:0.0,
            semanticsLabel:tr('Rendering preview')):null),
      ]);
      Widget navigation=ListView(primary:false,padding:const EdgeInsets.symmetric(horizontal:6),children:[
        ListTile(leading:const _StudioIcon(Icons.home_outlined),title:Text(tr('Home')),
          enabled:!locked,onTap:!locked?home:null),
        const Divider(),
        for(final key in _sections)ListTile(
          key:ValueKey('windows-section-$key'),leading:_StudioIcon(categories[key]),
          title:Text(railName(key),maxLines:2,overflow:TextOverflow.ellipsis),
          selected:section==key,selectedTileColor:_lilacWash,
          trailing:modified(key)?_ChangeDot(active:false):null,
          enabled:!locked,onTap:locked?null:()=>selectSection(key)),
        const Divider(),
        ListTile(leading:const _StudioIcon(Icons.tune_outlined),title:Text(tr('Tools')),
          onTap:locked?null:()=>editorMenu('Tools')),
        ListTile(leading:const _StudioIcon(Icons.settings_outlined),title:Text(tr('Settings')),
          onTap:locked?null:()=>studio()),
      ]);
      Widget inspector=ExcludeFocus(excluding:locked,child:AbsorbPointer(absorbing:locked,
        child:ListView(primary:false,padding:const EdgeInsets.fromLTRB(8,4,8,12),children:[
          summary(),const SizedBox(height:8),
          drawerHeader(allowFold:false),const Divider(),
          ExpansionTile(key:PageStorageKey('windows-adjustments-$section'),
            initiallyExpanded:true,maintainState:true,tilePadding:EdgeInsets.zero,
            title:Text(railName(section)),children:[
              SizedBox(height:controlHeight(ctx),child:Center(child:optionsBar())),
              Padding(padding:const EdgeInsets.all(6),child:Text(explanation,style:Theme.of(ctx).textTheme.bodySmall)),
              expandedTools(),
            ]),
        ])));
      final filmstrip=projects.isEmpty?const SizedBox.shrink():SizedBox(height:92,
        child:ListView.builder(
          key:const ValueKey('windows-editor-filmstrip'),primary:false,scrollDirection:Axis.horizontal,
          padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),itemCount:projects.length,
          itemBuilder:(context,i){
            final row=projects[i] as List,id=row[0] as String;
            final selected=id==project,name=_projectTitle(row,tags);
            return Tooltip(message:name,child:Padding(padding:const EdgeInsetsDirectional.only(end:6),
              child:Semantics(selected:selected,label:name,button:true,
                child:Material(color:selected?_lilacWash:surface,
                  shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6),
                    side:BorderSide(color:selected?_accentInk:_hairline,width:selected?2:1)),
                  clipBehavior:Clip.antiAlias,
                  child:InkWell(onTap:canOpen&&!selected?()=>resumeProject(id):null,
                    child:SizedBox(width:62,child:Padding(padding:const EdgeInsets.all(3),
                      child:projectPreviews.image(row,120,enabled:true))))))));
          }));
      final status=Material(color:surface,child:Row(children:[
        IconButton(key:const ValueKey('windows-filmstrip-toggle'),
          tooltip:tr(desktopLayout.filmstripVisible?'Hide filmstrip':'Show filmstrip'),
          icon:const _StudioIcon(Icons.photo_library_outlined),onPressed:(){
            changeDesktopLayout(desktopLayout.copyWith(filmstripVisible:!desktopLayout.filmstripVisible));
            saveDesktopLayout();
          }),
        Expanded(child:Text('1200 × 1600 · ${tr(ready?'Preview ready':failed?'Preview unavailable':'Rendering preview')}',
          maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(ctx).textTheme.bodySmall)),
        IconButton(key:const ValueKey('windows-focus-toggle'),
          tooltip:tr(desktopFocusMode?'Exit focus view':'Focus view'),
          icon:_StudioIcon(desktopFocusMode?Icons.close_fullscreen:Icons.center_focus_strong),
          onPressed:locked?null:()=>setState(()=>desktopFocusMode=!desktopFocusMode)),
        if(!desktopFullscreen)IconButton(key:const ValueKey('windows-native-fullscreen-toggle'),
          tooltip:tr('Full-screen editing (F11)'),icon:const _StudioIcon(Icons.fullscreen),
          onPressed:locked||desktopFullscreenChanging?null:desktopToggleFullscreen),
        IconButton(key:const ValueKey('windows-full-preview'),tooltip:tr('Full screen preview'),
          icon:const _StudioIcon(Icons.fullscreen),onPressed:canOpen?()=>fullPreview(immersive:true):null),
      ]));
      if(desktopFocusMode)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,
        children:[Expanded(child:canvas),status]);
      return DesktopWorkspaceShell(layout:desktopLayout,navigation:navigation,inspector:inspector,
        canvas:canvas,filmstrip:filmstrip,status:status,onLayoutChanged:changeDesktopLayout,
        onLayoutSettled:saveDesktopLayout);
    });
}

