// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

// Ordinary preview rendering reports no measured fraction. Reduced motion
// may paint a stationary progress track, but assistive technology must not
// interpret its presentation-only zero as a measured 0% complete.
Widget _windowsRenderProgress(BuildContext context,bool conserve)=>Semantics(
  key:const ValueKey('windows-render-progress'),container:true,liveRegion:true,
  label:tr('Rendering preview'),
  child:ExcludeSemantics(child:LinearProgressIndicator(
    value:_motionEnabled(context)&&!conserve?null:0.0)));

/// Presentation-only preferences. No photo state or renderer keys live here.
/// Persisted on Windows separately from the portable workspace archive.
class DesktopWorkspaceLayout {
  static const snapWidth=900.0,wideWidth=1080.0,snapHeight=440.0,wideHeight=420.0,maxText=20.8;
  static const navMin=160.0,navPreferred=190.0,navMax=260.0;
  static const inspectorMin=320.0,inspectorPreferred=350.0,inspectorMax=480.0;
  final int filmstripHeight;
  final double navigationWidth,inspectorWidth;
  final bool navigationVisible,inspectorVisible,filmstripVisible;
  const DesktopWorkspaceLayout({this.filmstripHeight=92,this.navigationWidth=navPreferred,this.inspectorWidth=inspectorPreferred,
    this.navigationVisible=true,this.inspectorVisible=true,this.filmstripVisible=true});
  factory DesktopWorkspaceLayout.fromJson(Object? raw){
    if(raw is! Map)return const DesktopWorkspaceLayout();
    double width(String key,double fallback,double min,double max){
      final value=raw[key];
      return value is num&&value.isFinite?value.clamp(min,max).toDouble():fallback;
    }
    bool visible(String key)=>raw[key] is bool?raw[key] as bool:true;
    return DesktopWorkspaceLayout(
      filmstripHeight:const [68,92,116].contains(raw['filmstripHeight'])?(raw['filmstripHeight'] as num).toInt():92,
      navigationWidth:width('navigationWidth',navPreferred,navMin,navMax),
      inspectorWidth:width('inspectorWidth',inspectorPreferred,inspectorMin,inspectorMax),
      navigationVisible:visible('navigationVisible'),inspectorVisible:visible('inspectorVisible'),
      filmstripVisible:visible('filmstripVisible'));
  }
  Map<String,Object> toJson()=>{if(filmstripHeight!=92)'filmstripHeight':filmstripHeight,'navigationWidth':navigationWidth,'inspectorWidth':inspectorWidth,
    'navigationVisible':navigationVisible,'inspectorVisible':inspectorVisible,'filmstripVisible':filmstripVisible};
  DesktopWorkspaceLayout copyWith({int? filmstripHeight,double? navigationWidth,double? inspectorWidth,
    bool? navigationVisible,bool? inspectorVisible,bool? filmstripVisible})=>DesktopWorkspaceLayout.fromJson({
      ...toJson(),if(filmstripHeight!=null)'filmstripHeight':filmstripHeight,if(navigationWidth!=null)'navigationWidth':navigationWidth,
      if(inspectorWidth!=null)'inspectorWidth':inspectorWidth,
      if(navigationVisible!=null)'navigationVisible':navigationVisible,
      if(inspectorVisible!=null)'inspectorVisible':inspectorVisible,
      if(filmstripVisible!=null)'filmstripVisible':filmstripVisible,
    });

  /// At smaller logical sizes or large accessibility fonts, retain the
  /// proven compact editor rather than cramming three panels together.
  static bool fits(Size size,double scaledText)=>size.width>=wideWidth&&size.height>=wideHeight&&scaledText<=maxText;
  static bool snapped(Size size,double text)=>size.width>=snapWidth&&size.width<wideWidth&&
    size.height>=snapHeight&&text<=maxText;

  // Keep stored widths in logical units. Move the preferred point smoothly
  // between the same hard limits, and invert that mapping for direct drags.
  static double panelWidth(Size size,bool navigation,double width,{bool inverse=false}){
    final low=navigation?navMin:inspectorMin,high=navigation?navMax:inspectorMax;
    final preferred=navigation?navPreferred:inspectorPreferred;
    final portrait=((size.height-size.width)/480).clamp(0.0,1.0);
    final wide=((size.width-math.max(1920.0,2*size.height))/960).clamp(0.0,1.0);
    final adapted=preferred+wide*(navigation?32:64)-portrait*18;
    final from=inverse?adapted:preferred,to=inverse?preferred:adapted;
    final value=width.clamp(low,high).toDouble();
    if(from==to)return value;
    if(value<=from)return low+(value-low)*(to-low)/(from-low);
    return high-(high-value)*(high-to)/(high-from);
  }

  DesktopWorkspaceLayout forViewport(Size size)=>copyWith(
    navigationWidth:panelWidth(size,true,navigationWidth),
    inspectorWidth:panelWidth(size,false,inspectorWidth));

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

/// Short, paint-only feedback for desktop chrome. All callers keep their
/// controls mounted and supply the actual hit geometry independently.
class _DesktopFeedback extends StatefulWidget {
  final bool highlighted,animate,revealOnMount;
  final Widget? child;
  final Widget Function(BuildContext,double,Widget?) builder;
  const _DesktopFeedback({required this.highlighted,required this.animate,
    required this.builder,this.child,this.revealOnMount=false});
  @override State<_DesktopFeedback> createState()=>_DesktopFeedbackState();
}
class _DesktopFeedbackState extends State<_DesktopFeedback> with SingleTickerProviderStateMixin {
  late final _progress=AnimationController(vsync:this,
    value:widget.highlighted?(widget.revealOnMount&&widget.animate ? .55 : 1):0);
  @override void initState(){
    super.initState();
    // A project switch intentionally remounts the project-bound editor.
    // Show the active marker in the first frame and settle its tint, without
    // retaining the old editor, proof, or a second native image.
    if(widget.highlighted&&widget.revealOnMount&&widget.animate){
      _progress.animateTo(1,curve:_Motion.settle,duration:const Duration(milliseconds:_Motion.fast));
    }
  }
  @override void didUpdateWidget(covariant _DesktopFeedback old){
    super.didUpdateWidget(old);
    final target=widget.highlighted?1.0:0.0;
    // An in-flight highlight must settle even if only the policy changed.
    if(!widget.animate){
      if(_progress.isAnimating||_progress.value!=target)_progress.value=target;
    }else if(old.highlighted!=widget.highlighted){
      _progress.animateTo(target,curve:_Motion.settle,duration:Duration(
        milliseconds:math.max(1,(_Motion.fast*(target-_progress.value).abs()).round())));
    }
  }
  @override void dispose(){_progress.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(
    animation:_progress,child:widget.child,
    builder:(ctx,child)=>widget.builder(ctx,_progress.value,child));
}

/// Keep interactive geometry and focus owned by the original control.
class DesktopHoverSurface extends StatefulWidget {
  final Widget child;
  final bool enabled,continuousEdit;
  const DesktopHoverSurface({super.key,required this.child,this.enabled=true,this.continuousEdit=false});
  @override State<DesktopHoverSurface> createState()=>_DesktopHoverSurfaceState();
}
class _DesktopHoverSurfaceState extends State<DesktopHoverSurface>{
  bool hovered=false;
  @override Widget build(BuildContext context){
    final interactive=widget.enabled&&!widget.continuousEdit;
    final colors=Theme.of(context).colorScheme;
    final contrast=MediaQuery.highContrastOf(context)||highContrast;
    return MouseRegion(
      cursor:interactive?SystemMouseCursors.click:MouseCursor.defer,
      onEnter:(_){if(!hovered)setState(()=>hovered=true);},onExit:(_){if(hovered)setState(()=>hovered=false);},
      child:_DesktopFeedback(highlighted:hovered&&interactive,
        animate:interactive&&_decorativeMotionEnabled(context),
        child:widget.child,builder:(ctx,progress,child)=>DecoratedBox(
          key:const ValueKey('windows-command-hover-surface'),
          decoration:BoxDecoration(borderRadius:_desktopControlRadius,
            color:colors.primary.withOpacity(progress*(contrast ? .24 : .09))),
          child:child)));
  }
}

/// Slots deliberately contain the same controls and callbacks used on Android.
class DesktopWorkspaceShell extends StatefulWidget {
  final DesktopWorkspaceLayout layout;
  final Widget navigation,inspector,canvas,filmstrip,status;
  final Widget? inspectorAction;
  final String navigationTitle,inspectorTitle;
  final bool showingHistory;
  final ValueChanged<DesktopWorkspaceLayout> onLayoutChanged;
  final VoidCallback onLayoutSettled;
  final bool continuousEdit;
  const DesktopWorkspaceShell({super.key,required this.layout,required this.navigation,
    this.inspectorAction,this.navigationTitle='Navigation',this.inspectorTitle='Adjustments',this.showingHistory=false,required this.inspector,required this.canvas,required this.filmstrip,required this.status,
    required this.onLayoutChanged,required this.onLayoutSettled,this.continuousEdit=false});
  @override State<DesktopWorkspaceShell> createState()=>_DesktopWorkspaceShellState();
}

class _DesktopWorkspaceShellState extends State<DesktopWorkspaceShell>
    with TickerProviderStateMixin {
  final _hoveredDividers=<bool>{},_focusedDividers=<bool>{};
  late final _navigation=AnimationController(vsync:this,
    value:widget.layout.navigationVisible?1:0);
  late final _inspector=AnimationController(vsync:this,
    value:widget.layout.inspectorVisible?1:0);
  late final _panels=Listenable.merge([_navigation,_inspector]);
  double target(bool visible)=>visible?1:0;
  Duration _duration=Duration.zero;

  @override void didChangeDependencies(){
    super.didChangeDependencies();
    _duration=_motion(context,_Motion.normal);
    // A system/policy change while moving must finish immediately, not wait
    // for an animation that has just become inaccessible.
    if(_duration==Duration.zero&&!widget.continuousEdit){
      _navigation.value=target(widget.layout.navigationVisible);
      _inspector.value=target(widget.layout.inspectorVisible);
    }
  }

  void retarget(AnimationController controller,bool visible){
    if(widget.continuousEdit){controller.stop();return;}
    final end=target(visible);
    if(_duration==Duration.zero){
      controller.value=end;
    }else{
      // Reverse from the actual current fraction, with the same natural
      // easing as the navigation rail. Width changes from a divider or
      // window resize change endpoints directly, never start another tween.
      final ms=visible?_duration.inMilliseconds:_Motion.fast;
      controller.animateTo(end,curve:_Motion.settle,duration:Duration(
        milliseconds:math.max(1,(ms*(end-controller.value).abs()).round())));
    }
  }

  @override void didUpdateWidget(covariant DesktopWorkspaceShell old){
    super.didUpdateWidget(old);
    if(!widget.layout.navigationVisible){_hoveredDividers.remove(true);_focusedDividers.remove(true);}
    if(!widget.layout.inspectorVisible){_hoveredDividers.remove(false);_focusedDividers.remove(false);}
    if(widget.continuousEdit){_navigation.stop();_inspector.stop();}
    if(old.continuousEdit&&!widget.continuousEdit||old.layout.navigationVisible!=widget.layout.navigationVisible)
      retarget(_navigation,widget.layout.navigationVisible);
    if(old.continuousEdit&&!widget.continuousEdit||old.layout.inspectorVisible!=widget.layout.inspectorVisible)
      retarget(_inspector,widget.layout.inspectorVisible);
  }

  @override void dispose(){_navigation.dispose();_inspector.dispose();super.dispose();}

  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(ctx,box){
    final stored=widget.layout;
    final layout=stored.forViewport(box.biggest);
    final rtl=Directionality.of(ctx)==TextDirection.rtl;
    final both=layout.copyWith(navigationVisible:true,inspectorVisible:true).geometry(box.maxWidth);
    final navOnly=layout.copyWith(navigationVisible:true,inspectorVisible:false).geometry(box.maxWidth);
    final inspectorOnly=layout.copyWith(navigationVisible:false,inspectorVisible:true).geometry(box.maxWidth);
    final neither=layout.copyWith(navigationVisible:false,inspectorVisible:false).geometry(box.maxWidth);
    return AnimatedBuilder(animation:_panels,builder:(ctx,_){
    final progress=_navigation.value,adjustmentProgress=_inspector.value;
    // Bilinear interpolation of four bounded layouts keeps the artwork's
    // minimum width even when both panels are moving in opposite directions.
    final fullLeft=ui.lerpDouble(navOnly.navigation,both.navigation,adjustmentProgress)!;
    final fullRight=ui.lerpDouble(inspectorOnly.inspector,both.inspector,progress)!;
    final left=ui.lerpDouble(neither.navigation,fullLeft,progress)!;
    final right=ui.lerpDouble(neither.inspector,fullRight,adjustmentProgress)!;
    final expandedNow=layout.navigationVisible&&progress==1;
    final inspectorExpandedNow=layout.inspectorVisible&&adjustmentProgress==1;
    final stationary=progress==target(layout.navigationVisible)&&
      adjustmentProgress==target(layout.inspectorVisible);
    Widget toggle({required bool leading,required bool visible})=>IconButton(
      key:ValueKey(leading?'windows-toggle-navigation':'windows-toggle-inspector'),
      tooltip:tr(visible?(leading?'Hide navigation':'Hide adjustments'):(leading?'Show navigation':'Show adjustments')),
      icon:_StudioIcon(leading?Icons.view_sidebar_outlined:Icons.tune_rounded,size:_WinSpace.icon),
      onPressed:widget.continuousEdit?null:(){
        widget.onLayoutChanged(leading?stored.copyWith(navigationVisible:!visible):stored.copyWith(inspectorVisible:!visible));
        widget.onLayoutSettled();
      });
    Widget label(String value)=>Padding(padding:const EdgeInsetsDirectional.only(start:12),
      child:Text(tr(value),maxLines:1,style:Theme.of(ctx).textTheme.titleSmall?.copyWith(
        fontSize:15,letterSpacing:.15),overflow:TextOverflow.ellipsis));
    // A fixed hairline separates chrome from the scrollable controls.
    // It consumes no layout space and never fades or moves the artwork.
    final rule=desktopRuleWidth(MediaQuery.devicePixelRatioOf(ctx));
    Widget panelHeader(Widget child)=>Stack(children:[
      child,
      PositionedDirectional(start:0,end:0,bottom:0,child:IgnorePointer(
        child:ColoredBox(color:Theme.of(ctx).dividerColor,child:SizedBox(height:rule)))),
    ]);
    Widget navigation()=>SizedBox(width:left,child:Material(
      key:const ValueKey('windows-navigation-pane'),
      color:Theme.of(ctx).colorScheme.surface,clipBehavior:Clip.hardEdge,
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        panelHeader(Row(children:[
          Expanded(child:ClipRect(child:Opacity(opacity:progress,
            child:ExcludeSemantics(excluding:!expandedNow,child:label(widget.navigationTitle))))),
          toggle(leading:true,visible:layout.navigationVisible),
        ])),
        Expanded(child:Offstage(offstage:progress==0,child:ClipRect(
          // The existing rail keeps its own scroll position and full width;
          // reveal the content rather than wrapping/squeezing it on each frame.
          child:IgnorePointer(ignoring:!expandedNow,child:ExcludeFocus(excluding:!expandedNow,
            child:ExcludeSemantics(excluding:!expandedNow,child:TickerMode(enabled:progress>0,
              child:Opacity(opacity:progress,child:OverflowBox(alignment:AlignmentDirectional.centerStart,
                minWidth:fullLeft,maxWidth:fullLeft,
                child:widget.navigation))))))))),
      ])));
    Widget inspector()=>SizedBox(width:right,child:Material(
      key:const ValueKey('windows-inspector-pane'),
      color:Theme.of(ctx).colorScheme.surface,clipBehavior:Clip.hardEdge,
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        panelHeader(Row(children:[
          Expanded(child:ClipRect(child:Opacity(opacity:adjustmentProgress,
            child:ExcludeSemantics(excluding:!inspectorExpandedNow,child:label(widget.showingHistory?'History':widget.inspectorTitle))))),
          if(inspectorExpandedNow&&widget.inspectorAction!=null)widget.inspectorAction!,
          toggle(leading:false,visible:layout.inspectorVisible),
        ])),
        // Retain the actual scrollable inspector and its controls. Do not
        // squeeze the content into the collapsed rail or recreate it on
        // opening. Disable pointer, keyboard and semantic actions immediately.
        Expanded(child:Offstage(offstage:adjustmentProgress==0,child:ClipRect(
          child:IgnorePointer(ignoring:!inspectorExpandedNow,child:ExcludeFocus(excluding:!inspectorExpandedNow,
            child:ExcludeSemantics(excluding:!inspectorExpandedNow,child:TickerMode(enabled:adjustmentProgress>0,
              child:Opacity(opacity:adjustmentProgress,child:OverflowBox(
                alignment:AlignmentDirectional.centerEnd,minWidth:fullRight,maxWidth:fullRight,
                child:widget.inspector))))))))),
      ])));
    Widget divider(bool leading,bool visible){
      if(!visible)return SizedBox(width:8,child:Center(child:Container(width:rule,color:Theme.of(ctx).dividerColor)));
      final width=leading?left:right;
      DesktopWorkspaceLayout resize(double delta){
        final value=DesktopWorkspaceLayout.panelWidth(box.biggest,leading,width+delta,inverse:true);
        return leading?stored.copyWith(navigationWidth:value):stored.copyWith(inspectorWidth:value);
      }
      double actual(DesktopWorkspaceLayout next){
        final geometry=next.forViewport(box.biggest).geometry(box.maxWidth);
        return leading?geometry.navigation:geometry.inspector;
      }
      final larger=resize(8),smaller=resize(-8);
      final increase=actual(larger)>width+.01,decrease=actual(smaller)<width-.01;
      void settle(DesktopWorkspaceLayout next){widget.onLayoutChanged(next);widget.onLayoutSettled();}
      void resetWidth(){
        const defaults=DesktopWorkspaceLayout();
        if(leading?stored.navigationWidth==defaults.navigationWidth:
            stored.inspectorWidth==defaults.inspectorWidth)return;
        settle(leading?stored.copyWith(navigationWidth:defaults.navigationWidth):
          stored.copyWith(inspectorWidth:defaults.inspectorWidth));
      }
      String text(double value)=>value.round().toString();
      return SizedBox(width:8,child:Semantics(container:true,slider:true,
        label:tr(leading?'Navigation width':'Inspector width'),value:text(width),
        increasedValue:increase?text(actual(larger)):null,decreasedValue:decrease?text(actual(smaller)):null,
        onIncrease:increase?()=>settle(larger):null,onDecrease:decrease?()=>settle(smaller):null,
        child:MouseRegion(cursor:SystemMouseCursors.resizeLeftRight,
          onEnter:(_)=>setState(()=>_hoveredDividers.add(leading)),
          onExit:(_)=>setState(()=>_hoveredDividers.remove(leading)),
          child:Focus(onFocusChange:(value){
            if(!mounted)return;
            setState((){
              if(value){_focusedDividers.add(leading);}else{_focusedDividers.remove(leading);}
            });
          },onKeyEvent:(_,event){
            if(event is! KeyDownEvent&&event is! KeyRepeatEvent)return KeyEventResult.ignored;
            final key=event.logicalKey;
            if(key==LogicalKeyboardKey.home){
              resetWidth();
              return KeyEventResult.handled;
            }
            if(key!=LogicalKeyboardKey.arrowLeft&&key!=LogicalKeyboardKey.arrowRight)return KeyEventResult.ignored;
            final delta=(key==LogicalKeyboardKey.arrowLeft?-8.0:8.0)*(rtl?-1:1);
            widget.onLayoutChanged(resize(leading?delta:-delta));
            widget.onLayoutSettled();
            return KeyEventResult.handled;
          },
          child:GestureDetector(
        key:ValueKey(leading?'windows-navigation-divider':'windows-inspector-divider'),
        behavior:HitTestBehavior.opaque,excludeFromSemantics:true,
        onDoubleTap:resetWidth,
        dragStartBehavior:DragStartBehavior.down,
        onHorizontalDragUpdate:(d){
          final delta=d.delta.dx*(rtl?-1:1);
          // Drag the visible width, not a larger preference clamped by the
          // current window. Resizing never mutates the underlying edit.
          widget.onLayoutChanged(resize(leading?delta:-delta));
        },
        // A tap also cancels the pending drag recognizer. Persist only accepted drags.
        onHorizontalDragEnd:(_)=>widget.onLayoutSettled(),
        child:Center(child:_DesktopFeedback(
          highlighted:_hoveredDividers.contains(leading)||_focusedDividers.contains(leading),
          animate:!widget.continuousEdit&&_decorativeMotionEnabled(ctx),
          builder:(ctx,progress,_)=>Container(
            key:ValueKey('windows-divider-highlight-$leading'),
            width:rule+(3-rule)*progress,
            color:Color.lerp(Theme.of(ctx).dividerColor,Theme.of(ctx).colorScheme.primary,progress)))))))));
    }
    return Row(key:const ValueKey('windows-editor-workspace'),crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      navigation(),
      divider(true,expandedNow&&stationary&&!widget.continuousEdit),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Expanded(child:ClipRect(key:const ValueKey('windows-canvas-pane'),child:widget.canvas)),
        if(layout.filmstripVisible)widget.filmstrip,
        widget.status,
      ])),
      divider(false,inspectorExpandedNow&&stationary&&!widget.continuousEdit),
      inspector(),
    ]);
    });
  });
}

/// A copied adjustment recipe deliberately excludes framing, simulation and
/// source-local selective masks. The receiving image retains these values.
Map<String,num> desktopAdjustmentRecipe(Map<String,num> edit)=>Map.unmodifiable({
  for(final e in edit.entries)
    if(!_framing.contains(e.key)&&!e.key.startsWith('@'))e.key:e.value,
});

// One bounded entry per editor, tied to exact accepted proof identity.
// Keep the optional asynchronous measurement when reopening the same proof;
// another generation or another PNG cannot inherit timing or quality values.
final _desktopApprovedStatistics=Expando<_DesktopApprovedStatistics>();

class _DesktopApprovedStatistics {
  final int generation;
  final String project;
  final Uint8List png;
  final DesktopRenderTiming? timing;
  _DesktopApprovedStatistics(this.generation,this.project,this.png,this.timing);
  Future<DesktopProofQuality>? _quality;
  bool matches(int ticket,String id,Uint8List bytes)=>
    generation==ticket&&project==id&&identical(png,bytes);
  Future<DesktopProofQuality> analyse(DesktopProofRaster source,DesktopProofRaster rendered)async{
    final pending=_quality??=DesktopProofQuality.analyse(source,rendered);
    try{return await pending;}
    catch(_){if(identical(_quality,pending))_quality=null;rethrow;}
  }
}

extension _DesktopStudioWorkspace on _StudioState{
  void desktopRecordApprovedStatistics(Object? result,int elapsedMicros,int ticket,{required bool displayOnly}){
    final bytes=proof;
    if(bytes==null||bytes.isEmpty||ticket!=generation||project.isEmpty){
      _desktopApprovedStatistics[this]=null;return;
    }
    _desktopApprovedStatistics[this]=_DesktopApprovedStatistics(ticket,project,bytes,
      DesktopRenderTiming.fromResult(result,elapsedMicros,displayOnly:displayOnly));
  }
  _DesktopApprovedStatistics desktopStatisticsFor(int ticket,String id,Uint8List bytes){
    final current=_desktopApprovedStatistics[this];
    if(current!=null&&current.matches(ticket,id,bytes))return current;
    final fresh=_DesktopApprovedStatistics(ticket,id,bytes,null);
    _desktopApprovedStatistics[this]=fresh;
    return fresh;
  }

  void desktopCopyAdjustments(){
    if(!desktopCommandsAvailable||!editing||dragging||snap.isAnimating)return;
    setState(()=>desktopAdjustmentClipboard=desktopAdjustmentRecipe(values));
    notice(context,tr('Adjustments copied'));
  }

  void desktopPasteAdjustments(){
    if(!desktopCommandsAvailable||!editing||dragging||snap.isAnimating||
       desktopAdjustmentClipboard==null)return;
    final recipe=migrateLook(desktopAdjustmentClipboard!,catalog,current:values);
    // The captured recipe is complete for global adjustments, but must
    // never overwrite target framing or image-local selective corrections.
    change({for(final e in recipe.entries)
      if(!_framing.contains(e.key)&&!e.key.startsWith('@'))e.key:e.value});
  }

  Widget desktopHistoryPanel(bool locked){
    final all=[...history,values,...future.reversed];
    final current=history.length;
    final usable=!locked&&!dragging&&!snap.isAnimating;
    String hint(bool forward){
      final target=current+(forward?1:-1);
      final valid=usable&&target>=0&&target<all.length;
      final command=desktopCommandTooltip(forward?'Redo':'Undo',forward?'redo':'undo',enabled:valid);
      return valid?'$command\n${describeStage(values,all[target])}':command;
    }
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[
        IconButton(key:const ValueKey('windows-history-undo'),tooltip:hint(false),onPressed:usable&&current>0?()=>step(false):null,
          icon:const _StudioIcon(Icons.undo)),
        IconButton(key:const ValueKey('windows-history-redo'),tooltip:hint(true),onPressed:usable&&current<all.length-1?()=>step(true):null,
          icon:const _StudioIcon(Icons.redo)),
        // Reserve the same command slots before and after Undo. The available
        // history range must not move the tools or the adjacent commands.
        IconButton(key:const ValueKey('windows-history-latest'),tooltip:tr('Latest'),
          icon:const _StudioIcon(Icons.last_page),
          onPressed:usable&&future.isNotEmpty?()=>restoreHistoryStage(all.length-1):null),
        const Spacer(),
        Flexible(child:TextButton(key:const ValueKey('windows-history-tools'),
          onPressed:usable&&ready?timeline:null,child:Text(tr('History tools')))),
      ]),
      const Divider(height:_WinSpace.related),
      for(var index=0;index<all.length;index++)
        MouseRegion(onEnter:usable&&index!=current?(_)=>stationPreviewStage(all[index]):null,
          onExit:(_)=>stationPreviewStage(null),
          child:ListTile(key:ValueKey('windows-history-stage-$index'),
          selected:index==current,
          leading:_StudioIcon(index==current?Icons.check_circle_outline:
            index>current?Icons.redo:Icons.history_outlined,size:_WinSpace.icon),
          title:Text(stationBookmarks[stationStageId(all[index])]??
            (index==0?tr('Start'):describeStage(all[index-1],all[index]))),
          onLongPress:usable?()=>stationNameStage(all[index]):null,
          subtitle:index==current?Text(tr('Current')):null,
          trailing:Row(mainAxisSize:MainAxisSize.min,children:[
            if(checkpoints.any((saved)=>mapEquals(saved,all[index])))
              const _StudioIcon(Icons.bookmark_outline,size:_WinSpace.icon),
            IconButton(key:ValueKey('windows-history-name-$index'),
              tooltip:tr('Name this history step (this session)'),
              icon:const _StudioIcon(Icons.edit_outlined,size:_WinSpace.icon),
              onPressed:usable?()=>stationNameStage(all[index]):null),
          ]),
          enabled:usable,onTap:usable&&index!=current?()=>restoreHistoryStage(index):null)),
    ]);
  }

  // One native working image at a time: each open tab is a saved project,
  // so switching uses the same flush, load, migration and renderer path as
  // the Library. Inactive tabs retain no extra full-resolution pixel buffers.
  String desktopTabTitle(String id){
    for(final row in projects){
      if(row[0]==id)return _projectTitle(row as List,tags);
    }
    return '${tr("Photo")} ${desktopTabs[id]}';
  }

  Future<void> desktopSwitchTab(String id)async{
    if(!desktopCommandsAvailable||!editing||!ready||dragging||
        snap.isAnimating||id==project||!desktopTabs.containsKey(id))return;
    await resumeProject(id);
  }

  Future<void> desktopCloseTab(String id)async{
    if(!desktopCommandsAvailable||!editing||!ready||dragging||snap.isAnimating||
       !desktopTabs.containsKey(id))return;
    if(id!=project){setState(()=>desktopTabs.remove(id));return;}
    final ids=desktopTabs.keys.toList(),index=ids.indexOf(id);
    if(ids.length==1)await home();
    else await desktopSwitchTab(ids[index==0?1:index-1]);
    // A cancelled or failed save/reopen must keep its original tab.
    if(mounted&&project!=id&&(project.isNotEmpty||ids.length==1))setState(()=>desktopTabs.remove(id));
  }

  Widget desktopSaveIndicator({bool compact=false})=>ValueListenableBuilder<(String,String)>(
    valueListenable:desktopSaveNotice,builder:(ctx,notice,_){
      // Save state changes must not shift the title or the canvas status.
      final size=compact?14.0:17.0;
      if(notice.$1!=project||notice.$2.isEmpty)return SizedBox(width:size+6,height:size);
      final label=tr(dragging||busy?'Unsaved changes':notice.$2);
      final icon=dragging||busy?Icons.edit_outlined:switch(notice.$2){
        'Saved'=>Icons.check,'Saving…'=>Icons.schedule,'Save failed'=>Icons.error_outline,
        _=>Icons.edit_outlined,
      };
      final duration=_motion(ctx,_Motion.instant);
      final glyph=KeyedSubtree(key:ValueKey(icon),child:_StudioIcon(icon,size:size,
        color:icon==Icons.error_outline?Theme.of(ctx).colorScheme.error:null));
      return Tooltip(message:label,child:SizedBox(width:size+6,height:size,
        child:Center(child:duration==Duration.zero?glyph:AnimatedSwitcher(
          duration:duration,switchInCurve:_Motion.settle,child:glyph))));
    });

  Widget desktopSingleDocument(BuildContext ctx){
    final usable=desktopCommandsAvailable&&editing&&ready&&!dragging&&!snap.isAnimating;
    final title=desktopTabTitle(project);
    return Row(mainAxisSize:MainAxisSize.min,children:[
      desktopSaveIndicator(compact:true),
      Semantics(key:ValueKey('windows-edit-tab-$project'),selected:true,
        child:GestureDetector(onTertiaryTapUp:usable?(_)=>desktopCloseTab(project):null,
          child:SizedBox(width:MediaQuery.sizeOf(ctx).width>=1080?140:80,
            child:Tooltip(message:title,excludeFromSemantics:true,
              child:Text(title,maxLines:1,overflow:TextOverflow.ellipsis,
                style:Theme.of(ctx).textTheme.bodySmall))))),
      desktopEditorHeaderButton(key:ValueKey('windows-close-tab-$project'),
        tooltip:desktopCommandTooltip('Close tab','closeTab',enabled:usable),
        icon:Icons.close,
        onPressed:usable?()=>desktopCloseTab(project):null),
    ]);
  }

  Widget desktopNewTabButton(){
    final usable=desktopCommandsAvailable&&editing&&ready&&!dragging&&!snap.isAnimating;
    return desktopEditorHeaderButton(key:const ValueKey('windows-new-tab'),tooltip:desktopCommandTooltip('Open photo in new tab','newTab',enabled:usable),
        icon:Icons.add,onPressed:usable?()=>pick():null);
  }

  Widget desktopTabStrip(){
    final usable=desktopCommandsAvailable&&editing&&ready&&!dragging&&!snap.isAnimating;
    return SizedBox(key:const ValueKey('windows-document-row'),
      height:MediaQuery.textScalerOf(context).scale(16)<=20.8?28:40,child:Row(children:[
      // Keep + beside the final tab. The strip scrolls only when it runs out of space.
      Flexible(child:SizedBox(width:desktopTabs.length*_DesktopProjectTabsState.extent,
        child:DesktopProjectTabs(ids:desktopTabs.keys.toList(),active:project,
        activeIndicator:desktopSaveIndicator(compact:true),title:desktopTabTitle,select:usable?desktopSwitchTab:null,close:usable?desktopCloseTab:null,
        closeLabel:desktopCommandTooltip('Close tab','closeTab',enabled:usable),continuousEdit:dragging,
        revealSelectionOnMount:desktopTabs.length>1))),
      desktopNewTabButton(),
    ]));
  }

  // Framing always has a fixed 3:4 output. Resize the source around the
  // opposite frame corner, using the existing zoom and pan recipe fields.
  List<Widget> desktopCropHandles(Size size){
    return [
      for(final corner in const [Offset(-1,-1),Offset(1,-1),Offset(-1,1),Offset(1,1)])
        Positioned(
          left:corner.dx<0?0:null,right:corner.dx>0?0:null,
          top:corner.dy<0?0:null,bottom:corner.dy>0?0:null,
          child:MouseRegion(
            cursor:corner.dx==corner.dy?SystemMouseCursors.resizeUpLeftDownRight:
              SystemMouseCursors.resizeUpRightDownLeft,
            child:GestureDetector(
              key:ValueKey('windows-crop-handle-${corner.dx.toInt()}-${corner.dy.toInt()}'),
              supportedDevices:const {PointerDeviceKind.mouse},
              behavior:HitTestBehavior.opaque,
              onPanStart:(_){
                if(!desktopCommandsAvailable||!framing||dragging||!hasTexture)return;
                beginDrag(true);
                scaleGestureFraming=true;scaleGestureGeneration=generation;
                desktopCropDrag=(generation:generation,corner:corner,
                  origin:Offset(values['x']!.toDouble(),values['y']!.toDouble()),
                  zoom:values['zoom']!.toDouble(),factor:1200/size.width,delta:Offset.zero);
              },
              onPanUpdate:(event){
                final drag=desktopCropDrag;
                if(drag==null||drag.generation!=generation||drag.corner!=corner||!framing||
                   !desktopCommandsAvailable)return;
                final delta=drag.delta+event.delta*drag.factor;
                desktopCropDrag=(generation:drag.generation,corner:corner,
                  origin:drag.origin,zoom:drag.zoom,factor:drag.factor,delta:delta);
                final frame=Offset(1200*corner.dx,1600*corner.dy);
                final ratio=1+(delta.dx*frame.dx+delta.dy*frame.dy)/frame.distanceSquared;
                final zoom=(drag.zoom*ratio).clamp(.3,6.0).toDouble();
                final fixed=-frame/2;
                final offset=fixed+(drag.origin-fixed)*(zoom/drag.zoom);
                updatePreview(()=>values.addAll({'zoom':zoom,'x':offset.dx.clamp(-1200,1200),
                  'y':offset.dy.clamp(-1600,1600)}));
              },
              onPanEnd:(_)=>desktopEndCropHandle(corner),
              onPanCancel:()=>desktopEndCropHandle(corner),
              child:Semantics(label:tr('Resize crop'),child:Container(width:28,height:28,
                alignment:Alignment.center,
                child:Container(width:12,height:12,decoration:BoxDecoration(
                  color:Colors.white,border:Border.all(color:Colors.black87,width:1.5),
                  borderRadius:BorderRadius.circular(2),boxShadow:const [BoxShadow(color:Colors.black45,blurRadius:3)]))))),
          )),
    ];
  }

  void desktopEndCropHandle(Offset corner){
    final drag=desktopCropDrag;
    if(drag==null||drag.corner!=corner)return;
    desktopCropDrag=null;scaleGestureFraming=null;scaleGestureGeneration=null;
    if(drag.generation==generation&&dragging)unawaited(releaseFrame());
  }

  void desktopToggleHistory(){
    if(!desktopCommandsAvailable||!editing)return;
    // The compact editor already exposes the complete History workflow.
    if(desktopFocusMode||!DesktopWorkspaceLayout.fits(MediaQuery.sizeOf(context),
        MediaQuery.textScalerOf(context).scale(16))){timeline();return;}
    stationPreviewStage(null);
    setState(()=>desktopHistoryVisible=!desktopHistoryVisible);
    if(desktopHistoryVisible&&!desktopLayout.inspectorVisible){
      changeDesktopLayout(desktopLayout.copyWith(inspectorVisible:true));saveDesktopLayout();
    }
  }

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
        final decoded=jsonDecode(raw);
        if(decoded is Map&&decoded['custom'] is Map)stationCustom=DesktopWorkspaceLayout.fromJson(decoded['custom']);
        final next=DesktopWorkspaceLayout.fromJson(decoded);
        setState((){
          desktopLayout=next;
          if(decoded is Map&&decoded['groups'] is Map){
            for(final entry in (decoded['groups'] as Map).entries){
              if(entry.key is String&&entry.value is bool)desktopGroups[entry.key]=entry.value;
            }
          }
        });
      }
    }catch(_){/* A missing or corrupted local preference must not block editing. */}
  }
  void changeDesktopLayout(DesktopWorkspaceLayout next){
    setState((){desktopLayout=next;desktopLayoutRevision++;});
  }
  void saveDesktopLayout(){
    // The backend serialises these small writes in order. This file is
    // separate from projects, Android settings, profiles and workspace export.
    unawaited(bridge.invokeMethod<bool>('saveDesktopLayout',jsonEncode({...desktopLayout.toJson(),if(desktopGroups.isNotEmpty)'groups':desktopGroups,if(stationCustom!=null)'custom':stationCustom!.toJson()})).then<void>((_){}).catchError((Object _){}));
  }

  void desktopStopLivePreview(){
    final token=desktopLivePreviewToken;
    desktopLivePreviewToken=null;desktopLivePreviewProject=null;
    if(token!=null)unawaited(WindowsPreviewWindow.closeLive(token).catchError((Object _){}));
  }

  /// Called only after a final render or display-only refresh was accepted.
  /// Never transmit drafts; generation and session checks prevent a delayed
  /// encoder result from overwriting a newer proof or another image.
  Future<void> desktopRefreshLivePreview()async{
    final token=desktopLivePreviewToken,id=project,ticket=generation;
    // Auto can hold a presentation lock after its winner is approved.
    // The native viewer still receives that final proof, not Auto drafts.
    if(token==null||desktopLivePreviewProject!=id||!proofReady)return;
    bool current()=>mounted&&proofReady&&project==id&&generation==ticket&&desktopLivePreviewToken==token;
    try{
      final bytes=proof??await bridge.invokeMethod<Uint8List>('snapshot');
      if(!current()||bytes==null||!_comparisonPngIntact(bytes))return;
      final updated=await WindowsPreviewWindow.update(token,bytes);
      if(!updated&&current()){
        desktopLivePreviewToken=null;desktopLivePreviewProject=null;
      }
    }catch(_){/* Retain the last approved proof on a transient failure. */}
  }

  /// Open a live, read-only view of the current project. Compare-route
  /// detachment is still explicitly a frozen original/rendered snapshot.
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
      final session='$id/${DateTime.now().microsecondsSinceEpoch}';
      final result=await WindowsPreviewWindow.open(translate:currentLanguage.code=='en'?null:tr,rendered:bytes,anotherDisplay:anotherDisplay,liveToken:session);
      if(!same()){
        await WindowsPreviewWindow.closeLive(session);
        return;
      }
      desktopLivePreviewToken=session;desktopLivePreviewProject=id;
      if(anotherDisplay&&!result.onOtherDisplay){
        notice(context,tr(result.displayCount<2?'No other display is connected':'Could not move the preview to another display'));
      }
    }catch(_){if(same())notice(context,tr('Detached preview unavailable'));}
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
      Uint8List? indices;
      try{indices=desktopValidatedPigmentIndices(await bridge.invokeMethod<Object>('desktopPigmentIndices'));}
      catch(_){/* Never infer physical ink indices from the simulated RGB proof. */}
      if(!current())return;
      await openPage<void>(context,_DesktopOriginalCompare(source!,rendered!,pigments,indices,
        desktopStatisticsFor(ticket,id,rendered!)),
        waitForExit:true,conserveMotion:motionConserve);
    }catch(_){
      if(current())notice(context,tr('Preview unavailable'));
    }finally{if(mounted)setState(()=>comparingReference=false);}
  }

  Widget adaptiveEditorCanvas()=>!_desktop?editorCanvas():Column(children:[
    if(!desktopFocusMode&&desktopTabs.isNotEmpty&&
        (desktopTabs.length>1||MediaQuery.sizeOf(context).width<760||
          MediaQuery.textScalerOf(context).scale(16)>20.8))desktopTabStrip(),
    Expanded(child:LayoutBuilder(builder:(ctx,box){
      final intermediate=DesktopWorkspaceLayout.snapped(box.biggest,MediaQuery.textScalerOf(ctx).scale(16));
      if(intermediate)return KeyedSubtree(key:desktopWorkspaceKey,child:desktopEditorCanvas(intermediate:true));
      if(!(desktopFullscreen&&desktopFocusMode)&&
        !DesktopWorkspaceLayout.fits(box.biggest,MediaQuery.textScalerOf(ctx).scale(16))){
        return editorCanvas();
      }
      return KeyedSubtree(key:desktopWorkspaceKey,child:desktopEditorCanvas());
    })),
  ]);

  // Magnification is relative to the fitted proof. Listen only here so
  // panning and wheel zoom never rebuild the surrounding workspace.
  void desktopSelectSection(String key,{bool showOptions=false}){
    if(!desktopCommandsAvailable||dragging)return;
    if(!desktopLayout.inspectorVisible){
      changeDesktopLayout(desktopLayout.copyWith(inspectorVisible:true));
      saveDesktopLayout();
    }
    setState((){
      desktopFocusMode=false;
      stationCatalog=null;stationChanges=false;
      desktopHistoryVisible=false;
      desktopOptionsVisible=showOptions;
    });
    stationPreviewStage(null);
    if(!showOptions||section!=key)selectSection(key);
  }

  List<double> get desktopZoomStops=>const [1,1.5,2,3,4,6,8,10];

  void desktopStepZoom(bool up){
    final steps=up?desktopZoomStops:desktopZoomStops.reversed;
    for(final step in steps){
      if(up?step>inspectionZoom+.001:step<inspectionZoom-.001){
        desktopSetZoom(step);
        return;
      }
    }
  }

  void desktopSetZoom(double next){
    if(next==1){updatePreview(resetInspection);return;}
    updatePreview((){
      stopInspectionWheel();
      // Preserve the source point under the viewport centre.
      inspectionPan=inspectionClamp(inspectionPan*(next/inspectionZoom),next);
      inspectionZoom=next;
    });
  }

  Widget desktopZoomMenu(bool enabled)=>ValueListenableBuilder<int>(
    valueListenable:previewMotion,builder:(ctx,_,__){
      final stops=desktopZoomStops;
      final ticket=generation,id=project;
      String label(double value){
        final hundredths=(value*100).round();
        final places=hundredths%100==0?0:hundredths%10==0?1:2;
        return '${value.toStringAsFixed(places)}×';
      }
      Widget numericLabel(String value,{String? detail})=>Wrap(
        spacing:_WinSpace.micro,runSpacing:_WinSpace.micro,
        crossAxisAlignment:WrapCrossAlignment.center,children:[
          Text(value,key:ValueKey('windows-zoom-value-$value'),
            textDirection:TextDirection.ltr,
            style:const TextStyle(fontFeatures:[ui.FontFeature.tabularFigures()])),
          if(detail!=null)Text(detail),
        ]);
      return PopupMenuButton<double>(
        key:const ValueKey('windows-canvas-zoom'),tooltip:tr('Zoom relative to fit'),
        enabled:enabled,position:PopupMenuPosition.over,
        onSelected:(next){
          if(!mounted||generation!=ticket||id!=project||!desktopCommandsAvailable||
              !editing||framing||dragging||!ready)return;
          desktopSetZoom(next);
        },
        itemBuilder:(_){
          final size=stationProofKey.currentContext?.size;
          final ratio=MediaQuery.devicePixelRatioOf(ctx);
          return [
            if(size!=null&&size.width>0)
              for(final percent in [50,100,200,400,800])
                CheckedPopupMenuItem<double>(value:desktopPixelZoom(size.width,ratio,percent),
                  enabled:desktopPixelZoom(size.width,ratio,percent)<=10&&desktopPixelZoom(size.width,ratio,percent)>=1,
                  checked:false,child:numericLabel('$percent%',
                    detail:percent==100?tr('Actual pixels'):null)),
            if(size!=null&&size.width>0)const PopupMenuDivider(height:_WinSpace.related),
            for(final stop in stops)CheckedPopupMenuItem<double>(
              key:ValueKey('windows-zoom-$stop'),value:stop,checked:(inspectionZoom-stop).abs()<.005,
              child:stop==1?Text(tr('Fit to window')):numericLabel(label(stop),detail:tr('Fit')))];},
        child:Container(width:82,height:_WinSpace.statusButton,alignment:Alignment.center,
          decoration:BoxDecoration(border:Border.all(color:Theme.of(ctx).colorScheme.outlineVariant),
            borderRadius:_desktopControlRadius),
          child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
            Flexible(child:FittedBox(fit:BoxFit.scaleDown,child:Text(label(inspectionZoom),textDirection:TextDirection.ltr,
              style:Theme.of(ctx).textTheme.labelMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()])))),
            const _StudioIcon(Icons.arrow_drop_down,size:16),
          ])));
    });

  bool desktopCycleEditorFocus(bool reverse){
    if(!editing||dragging||desktopFocusMode)return false;
    final panes=[desktopToolFocus,desktopCanvasFocus,desktopPropertyFocus]
        .where((node)=>node.context!=null&&node.canRequestFocus&&node.traversalDescendants.isNotEmpty).toList();
    if(panes.isEmpty)return false;
    final current=panes.indexWhere((node)=>node.hasFocus);
    final next=panes[(current<0?(reverse?panes.length-1:0):
      (current+(reverse?-1:1)+panes.length)%panes.length)];
    final last=next.focusedChild;
    if(last!=null&&last.canRequestFocus){last.requestFocus();}
    else{next.traversalDescendants.first.requestFocus();}
    return true;
  }

  // Share the same label/value split even when no catalogue button is available.
  Widget desktopChoiceRow(String label,Widget value,{Widget? action})=>Builder(builder:(ctx){
    final side=_WinSpace.commandHeight(ctx);
    return Padding(padding:_WinSpace.inspectorLabel.add(const EdgeInsets.symmetric(vertical:_WinSpace.micro)),
      child:Row(children:[
        Expanded(flex:2,child:Text(label,style:Theme.of(ctx).textTheme.labelMedium)),
        const SizedBox(width:_gap),
        Expanded(flex:3,child:ConstrainedBox(constraints:BoxConstraints(minHeight:side),child:value)),
        const SizedBox(width:_gap),
        SizedBox(width:side,child:action),
      ]));
  });

  Widget desktopOptionSelector(String key,bool enabled,{bool showBrowser=true}){
    final label=sectionName(key),name=currentName(key);
    return desktopChoiceRow(key=='Profile'?tr('Current'):label,Tooltip(message:'$label · $name',child:OutlinedButton(
        key:ValueKey('windows-editor-choice-$key'),
        style:OutlinedButton.styleFrom(padding:_WinSpace.rail),
        onPressed:enabled?()=>browse(category:key):null,
        child:Row(children:[
          Expanded(child:Text(name,softWrap:true)),
          const _StudioIcon(Icons.expand_more,size:16),
        ]))),
      action:!showBrowser?null:IconButton(key:ValueKey('windows-browse-$key'),
        tooltip:'${tr("Browse in panel")} · $label',icon:const _StudioIcon(Icons.grid_view,size:_WinSpace.icon),
        onPressed:enabled?()=>setState(()=>stationCatalog=key):null));
  }

  void rememberDesktopGroup(String id,bool expanded){
    setState((){
      desktopGroups[id]=expanded;
      desktopLayoutRevision++;
    });
    saveDesktopLayout();
  }

  Widget desktopGroup(String id,String label,List<Widget> children,{bool open=false})=>
    ExpansionTile(key:PageStorageKey('windows-group-$id'),dense:true,
      tilePadding:_WinSpace.inspectorLabel,title:Text(tr(label),style:Theme.of(context).textTheme.titleSmall),
      initiallyExpanded:desktopGroups[id]??open,
      expansionAnimationStyle:AnimationStyle(duration:motionConserve||highContrast?Duration.zero:_motion(context,_Motion.normal),curve:_Motion.settle),
      onExpansionChanged:(value)=>rememberDesktopGroup(id,value),children:children);

  Widget desktopSectionControls(BuildContext ctx,bool enabled,{bool inOptions=false}){
    final group=section;
    final keys=commands(group);
    const extra={'Exposure','S-curve','Lab range','Text protection'};
    Widget unavailable(String key)=>ListTile(dense:true,contentPadding:_WinSpace.inspectorLabel,enabled:false,
      title:Text(sectionName(key)),subtitle:Text(tr(reason(key)!)));
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(group=='Frame')...[
        SizedBox(height:36,child:IconButtonTheme(data:IconButtonThemeData(style:IconButton.styleFrom(
          minimumSize:const Size.square(30),padding:EdgeInsets.zero,tapTargetSize:MaterialTapTargetSize.shrinkWrap,
          iconSize:18)),child:tools())),
        for(final key in keys)
          if(key!='Lanczos3'&&sliders.containsKey(key)&&reason(key)==null)precision(key,desktopInline:true),
        CheckboxListTile(key:const ValueKey('windows-frame-lanczos'),
          title:Text(tr('Lanczos3')),value:values['Lanczos3']==1,
          controlAffinity:ListTileControlAffinity.trailing,dense:true,
          contentPadding:_WinSpace.inspectorLabel,
          onChanged:enabled?(v)=>change({'Lanczos3':v==true?1:0}):null),
        TextButton(onPressed:enabled&&modified(group)?()=>resetSection(group):null,
          child:Text(tr('Reset section'))),
      ]else...[
        for(final key in keys.where((key)=>const ['Filter','Texture','Color','Dither'].contains(key)))
          desktopOptionSelector(key,enabled),
        for(final key in keys.where((key)=>!extra.contains(key)))
          if(sliders.containsKey(key)&&reason(key)!=null)unavailable(key)
          else if(sliders.containsKey(key)&&reason(key)==null&&
              !(group=='Dither'&&const ['Edge damping','Sharpening'].contains(key)))
            precision(key,desktopInline:true,finish:group=='Dither'&&key=='Strength'),
        if(group=='Dither'&&keys.contains('Edge damping'))
          desktopChoiceRow(sectionName('Edge damping'),
            DropdownButton<int>(isExpanded:true,key:const ValueKey('windows-editor-edge-damping'),
              value:values['Edge damping']!.toInt(),isDense:true,
              items:[for(final v in [-1,0,1])DropdownMenuItem(value:v,
                child:Text(tr(v==-1?'Auto':v==0?'Off':'On')))],
              onChanged:enabled&&!fixedOfficial?(v){
                if(v!=null)change({'Edge damping':v,
                  if(v==1&&(values['Edges']??-1)<=0)'Edges':70});
              }:null)),
        if(group=='Dither')for(final key in const ['Sharpening'])
          if(keys.contains(key))CheckboxListTile(key:ValueKey('windows-editor-switch-$key'),
            title:Text(sectionName(key)),value:finishSwitch(key),dense:true,
            controlAffinity:ListTileControlAffinity.trailing,
            contentPadding:_WinSpace.inspectorLabel,
            onChanged:enabled&&!fixedOfficial?(v)=>change({key:v==true?1:0,
              if(v==true&&key=='Sharpening'&&values['Sharpness']==0&&values['Adaptive sharpening']==0)
                'Adaptive sharpening':5,
              if(v==true&&key=='Edge damping'&&(values['Edges']??-1)<=0)'Edges':70}):null),
        if(group=='Adjust')desktopGroup('Advanced','Advanced adjustments',[
          for(final key in keys.where(extra.contains))
            if(sliders.containsKey(key)&&reason(key)!=null)unavailable(key)
            else if(sliders.containsKey(key))precision(key,desktopInline:true),
        ]),
        if(group=='Adjust')desktopCommandHint('Selective','selective',TextButton.icon(
          key:const ValueKey('windows-pro-selective'),onPressed:enabled&&ready?local:null,
          icon:const _StudioIcon(Icons.adjust,size:16),label:Text(tr('Selective'))),enabled:enabled),
        if(group=='Color')TextButton.icon(key:const ValueKey('windows-pro-mixer'),
          onPressed:enabled&&ready?mixer:null,icon:const _StudioIcon(Icons.color_lens_outlined,size:16),label:Text(tr('Mixer'))),
        // Let longer translated captions wrap onto separate rows rather
        // than squeezing the Options icon into an impossibly narrow button.
        Wrap(alignment:WrapAlignment.spaceBetween,spacing:_gap,runSpacing:_gap,children:[
          if(!inOptions)TextButton.icon(onPressed:enabled?()=>editorMenu(group):null,
            icon:const _StudioIcon(Icons.tune,size:16),label:Text(tr('Options'))),
          TextButton(onPressed:enabled&&modified(group)?()=>resetSection(group):null,child:Text(tr('Reset section'))),
        ]),
      ],
    ]);
  }

  Widget desktopEditorCanvas({bool intermediate=false})=>AutoProgressMotion(active:analysing,run:autoRun,
    fraction:autoWidth==0||progress==0?null:math.min(.99,progress),conserve:motionConserve,
    expectedInterval:autoExpectedInterval,stage:autoWidth,
    builder:(ctx,motion){
      final locked=autoLocked||picking||returningHome||finishingEditor||openingTransfer;
      final protect=analysing||autoVisualFinishing;
      final canOpen=ready&&!locked&&!busy;
      // Auto and the renderer keep their authoritative progress and
      // cancellation logic. Only their placement is different on desktop.
      final canvas=Column(children:[
        if(stationLabel=='Simulation'&&!protect)
          Material(key:const ValueKey('windows-simulation-status'),
            color:Theme.of(ctx).colorScheme.surface,
            child:Padding(padding:const EdgeInsetsDirectional.only(start:_WinSpace.related),
              child:Row(children:[
                Expanded(child:Padding(
                  padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),
                  child:Wrap(spacing:_WinSpace.related,runSpacing:_WinSpace.micro,
                    crossAxisAlignment:WrapCrossAlignment.center,children:[
                      Text(tr('E Ink simulation'),key:const ValueKey('windows-simulation-status-title'),
                        style:Theme.of(ctx).textTheme.titleSmall),
                      Text(tr('Preview only'),key:const ValueKey('windows-simulation-status-preview'),
                        style:Theme.of(ctx).textTheme.bodySmall),
                      Text([
                        tr(['Daylight','Warm','Cool','Dim'][(values['light']??0).clamp(0,3).toInt()]),
                        tr(['Pixels','60 cm','1 m','2 m'][(values['distanceSim']??0).clamp(0,3).toInt()]),
                      ].join(' · '),key:const ValueKey('windows-simulation-status-detail'),
                        style:Theme.of(ctx).textTheme.bodySmall),
                    ]))),
                const SizedBox(width:_WinSpace.micro),
                IconButton(key:const ValueKey('windows-simulation-close'),
                  tooltip:tr('Turn off E Ink simulation'),icon:const _StudioIcon(Icons.close,size:18),
                  style:IconButton.styleFrom(fixedSize:const Size.square(_WinSpace.statusButton),
                    minimumSize:const Size.square(_WinSpace.statusButton),padding:EdgeInsets.zero,
                    tapTargetSize:MaterialTapTargetSize.shrinkWrap),
                  onPressed:canOpen&&!dragging?()=>change({'paper':0}):null),
              ]))),
        Expanded(child:ClipRect(key:const ValueKey('auto-preview-pane'),
          child:ColoredBox(key:const ValueKey('windows-neutral-canvas'),
            color:desktopCanvasColor(Theme.of(ctx),contrast:highContrast),
            child:_OperationRoom(active:protect,animate:motion.animate,
            child:ExcludeFocus(excluding:locked,child:IgnorePointer(ignoring:locked,
              child:preview(frameLight:protect?NeonFrame(
                key:ValueKey('auto-frame-effect-$autoRun'),style:NeonFrameStyle.analysis,
                complete:autoVisualFinishing&&!busy,
                animate:foreground&&_operationArtworkEnabled(ctx)&&TickerMode.of(ctx),
                lightweight:motionConserve,onFinish:(){
                  if(mounted&&autoVisualFinishing)setState(()=>autoVisualFinishing=false);
                }):null))))))),
        if(failed)TextButton(onPressed:retryEditorPreview,child:Text(tr('Retry preview'))),
        if(analysing)autoStatus(motion)
        else if(autoResults!=null)autoBanner(autoResults!,motion),
        SizedBox(height:6,child:analysing?motion.bar(key:const ValueKey('auto-progress'),
          label:tr('Auto progress'),value:autoWidth==0?tr('Analysing colours'):'$autoProgressPercent%'):
          busy||picking?_windowsRenderProgress(ctx,motionConserve):null),
      ]);
      final activeSection=section;
      final inspectorDensity=stationComfort?VisualDensity.standard:VisualDensity.compact;
      Widget navigation=ListTileTheme(
        shape:_desktopControlShape,
        child:ListView(key:const PageStorageKey("windows-editor-navigation"),primary:false,padding:_WinSpace.rail,children:[

        for(final key in _sections)desktopCommandHint(railName(key),'section-$key',ListTile(
          key:ValueKey('windows-section-$key'),leading:_StudioIcon(categories[key],size:_WinSpace.icon),
          title:Text(railName(key),maxLines:2,overflow:TextOverflow.ellipsis),
          selected:section==key,selectedTileColor:_lilacWash,
          trailing:SizedBox(width:16,child:modified(key)?Tooltip(message:tr('Modified settings'),child:Builder(builder:(_){
            final initial=defaults;
            final count=commands(key).where((k)=>values.containsKey(k)&&values[k]!=initial[k]).length;
            return count==0?_ChangeDot(active:false):Text('$count',style:const TextStyle(fontWeight:FontWeight.bold));
          })):null),
          dense:!stationComfort,visualDensity:inspectorDensity,
          contentPadding:_WinSpace.rail,
          minLeadingWidth:_WinSpace.icon,horizontalTitleGap:_gap,
          enabled:!locked&&!dragging,onTap:locked||dragging?null:()=>desktopSelectSection(key)),enabled:!locked),
        const Divider(),
        for(final item in <(String,String,IconData,bool,VoidCallback)>[
          ('compareColour','Compare colour tables',Icons.palette_outlined,canCompareColour,desktopCompareColour),
          ('compareDither','Compare dithering methods',Icons.grain,canCompareDither,desktopCompareDither),
          ('detachPreview','Detach live preview',Icons.open_in_new,canOpen&&!comparingReference,()=>desktopDetachPreview()),
        ])desktopCommandHint(item.$2,item.$1,ListTile(
          key:ValueKey('windows-side-${item.$1}'),dense:!stationComfort,visualDensity:inspectorDensity,
          contentPadding:_WinSpace.rail,minLeadingWidth:_WinSpace.icon,horizontalTitleGap:_gap,
          leading:_StudioIcon(item.$3,size:_WinSpace.icon),
          title:Text(tr(switch(item.$1){
            'compareColour'=>'Compare colours','compareDither'=>'Compare dithers',_=>'Detach preview',
          }),maxLines:2,overflow:TextOverflow.ellipsis),
          enabled:item.$4&&!locked&&!dragging,onTap:item.$4&&!locked&&!dragging?item.$5:null),
          enabled:item.$4&&!locked&&!dragging),
        const Divider(height:12),
          ListTile(key:const ValueKey('windows-pro-lab'),dense:!stationComfort,visualDensity:inspectorDensity,
            contentPadding:_WinSpace.rail,minLeadingWidth:_WinSpace.icon,horizontalTitleGap:_gap,
            leading:const _StudioIcon(Icons.science_outlined,size:_WinSpace.icon),title:Text(tr('Lab')),
            onTap:canOpen&&!dragging?laboratory:null),

      ]));
      final historyAction=IconButton(key:const ValueKey('windows-history-toggle'),
        tooltip:desktopCommandTooltip(desktopHistoryVisible?'Show adjustments':'Adjustment history',
          'historyPanel',enabled:!locked),
        icon:_StudioIcon(desktopHistoryVisible?Icons.tune:Icons.history,size:_WinSpace.icon),
        onPressed:locked?null:desktopToggleHistory);
      final optionsOpen=desktopOptionsVisible&&!desktopHistoryVisible&&!stationChanges;
      Widget inspector=ExcludeFocus(excluding:locked,child:AbsorbPointer(absorbing:locked,
        // Each view retains its scroll offset. Switching to history from the
        // bottom of the inspector must not open halfway down the timeline.
        child:optionsOpen?_EditorOptionsPanel(key:ValueKey((project,section)),owner:this,
          initial:section,docked:true):_EditorTrayReveal(tab:desktopHistoryVisible?'history':'adjustments',
          revealKey:const ValueKey('windows-adjustment-history-reveal'),
          animate:!locked&&!dragging&&!motionConserve&&!highContrast,
          child:Column(children:[
            if(!desktopHistoryVisible&&!stationChanges)...[
              Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:drawerHeader(allowFold:false)),
              const Divider(height:1),
            ],
            Expanded(child:KeyedSubtree(
              key:PageStorageKey(desktopHistoryVisible?'timeline/$project':
                stationChanges?'changes/$project':'inspector/$project'),
              child:ListView(key:PageStorageKey(desktopHistoryVisible?'windows-history-list':'windows-adjustment-list'),
            primary:false,padding:const EdgeInsets.fromLTRB(8,4,8,12),children:[
              if(desktopHistoryVisible)desktopHistoryPanel(locked) else ...[
                if(stationChanges)stationDiff(!locked&&!dragging) else ...[
                desktopGroup('Profile','Profile',[
                  desktopOptionSelector('Profile',canOpen&&!dragging),
                  if(options('Profile').any((name)=>_legacyProfiles.contains(name)))
                    CheckboxListTile(key:const ValueKey('windows-legacy-profiles'),
                      title:Text(tr('Legacy profiles')),dense:true,contentPadding:_WinSpace.inspectorLabel,
                      value:includeLegacyProfiles,onChanged:canOpen&&!dragging?
                        (value)=>rememberDesktopGroup('Legacy',value==true):null),
                ],open:true),
                if(section!='Color'&&section!='Dither')
                  desktopGroup('Rendering','Colour and dithering',[
                    for(final key in ['Color','Dither'])desktopOptionSelector(key,canOpen&&!dragging),
                  ]),
                _EditorTrayReveal(tab:section,
                  revealKey:const ValueKey('windows-adjustment-section-reveal'),
                  animate:!locked&&!dragging&&!motionConserve&&!highContrast,
                  child:ExpansionTile(key:PageStorageKey('windows-adjustments-$section'),
                    expansionAnimationStyle:AnimationStyle(
                      duration:dragging||motionConserve?Duration.zero:_motion(ctx,_Motion.normal),
                      curve:_Motion.settle),
                    initiallyExpanded:desktopGroups[section]??true,maintainState:true,dense:true,
                    onExpansionChanged:(value)=>rememberDesktopGroup(activeSection,value),
                    tilePadding:_WinSpace.inspectorLabel,
                    collapsedBackgroundColor:Theme.of(ctx).colorScheme.surfaceContainerLow,
                    title:Text(railName(section),style:Theme.of(ctx).textTheme.titleSmall),children:[
                      desktopSectionControls(ctx,!locked&&!dragging),
                      Padding(padding:const EdgeInsets.all(_gap),child:Text(explanation,style:Theme.of(ctx).textTheme.bodySmall)),
                    ])),
                stationMap(),
                stationDiff(!locked&&!dragging),
                ExpansionTile(key:const PageStorageKey('windows-paper-simulation'),
                  initiallyExpanded:desktopGroups['Simulation']??false,
                  onExpansionChanged:(value)=>rememberDesktopGroup('Simulation',value),
                  title:Text(tr('Frame simulation'),style:Theme.of(ctx).textTheme.titleSmall),tilePadding:_WinSpace.inspectorLabel,
                  dense:true,backgroundColor:Theme.of(ctx).colorScheme.surfaceContainerLow,
                  children:[
                    SwitchListTile(key:const ValueKey('windows-paper-enabled'),
                      contentPadding:_WinSpace.inspectorLabel,dense:true,title:Text(tr('E Ink preview')),
                      value:values['paper']==1,onChanged:canOpen?(on)=>change({'paper':on?1:0}):null),
                    Padding(padding:_WinSpace.inspectorLabel.add(const EdgeInsets.only(bottom:_WinSpace.panel)),
                      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                        Text(tr('Preview only · Uses camera measurements when available'),
                          style:Theme.of(ctx).textTheme.bodySmall?.copyWith(
                            color:highContrast?Theme.of(ctx).colorScheme.onSurface:
                              Theme.of(ctx).colorScheme.onSurfaceVariant)),
                        const SizedBox(height:_WinSpace.panel),
                        for(final key in ['light','distanceSim'])...[
                          Text(tr(key=='light'?'Lighting':'Viewing distance'),
                            key:ValueKey('windows-paper-heading-$key'),style:Theme.of(ctx).textTheme.titleSmall),
                          const SizedBox(height:_WinSpace.related),
                          Wrap(key:ValueKey('windows-paper-options-$key'),
                            spacing:_WinSpace.related,runSpacing:_WinSpace.related,children:[
                              for(int k=0;k<4;k++)ChoiceChip(
                                key:ValueKey('windows-paper-$key-$k'),
                                label:Text(tr((key=='light'?['Daylight','Warm','Cool','Dim']:['Pixels','60 cm','1 m','2 m'])[k])),
                                selected:values[key]==k,onSelected:canOpen?(_)=>change({key:k,'paper':1}):null),
                            ]),
                          if(key=='light')const SizedBox(height:_WinSpace.panel),
                        ],
                      ])),
                  ]),
                const SizedBox(height:8),
                ],
              ],
            ]))),
          ]))));
      final stripHeight=desktopLayout.filmstripHeight.toDouble();
      final stripRows=stationRows();
      final ids=[for(final row in stripRows)row[0] as String];
      final filmstrip=stationFavourites&&stripRows.isEmpty
        // Keep the selected strip height when a filter has no matches. This
        // preserves the canvas and avoids presenting an unexplained command.
        ?SizedBox(key:const ValueKey('windows-filmstrip-empty'),height:stripHeight,
          child:Padding(padding:const EdgeInsets.symmetric(horizontal:_WinSpace.related,vertical:_WinSpace.micro),
            child:Center(child:SingleChildScrollView(primary:false,child:Wrap(
              alignment:WrapAlignment.center,crossAxisAlignment:WrapCrossAlignment.center,
              spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[
                Semantics(liveRegion:true,child:Text(tr('No favourites yet'),
                  style:Theme.of(ctx).textTheme.bodyMedium)),
                TextButton(key:const ValueKey('windows-filmstrip-show-all'),
                  onPressed:()=>setState(()=>stationFavourites=false),child:Text(tr('Show all projects'))),
              ])))))
        :projects.isEmpty?const SizedBox.shrink():SizedBox(height:stripHeight,
        child:ListView.builder(
          key:const ValueKey('windows-editor-filmstrip'),primary:false,scrollDirection:Axis.horizontal,
          padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),itemExtent:stripHeight*.75-1,itemCount:stripRows.length,
          findChildIndexCallback:(key){
            final index=key is ValueKey<String>?stripRows.indexWhere((row)=>row[0]==key.value):-1;
            return index<0?null:index;
          },
          itemBuilder:(context,i){
            final row=stripRows[i] as List,id=row[0] as String;
            final selected=id==project||stationSelection.contains(id),name=_projectTitle(row,tags);
            return DesktopStripWheel(key:ValueKey(id),child:Tooltip(message:name,child:Padding(padding:const EdgeInsetsDirectional.only(end:6),
              child:Semantics(selected:selected,label:name,button:true,
                child:_DesktopFeedback(highlighted:selected,revealOnMount:projects.length>1,
                  animate:!dragging&&!motionConserve&&_decorativeMotionEnabled(context),
                  child:InkWell(onTap:canOpen&&!dragging?()=>stationSelect(ids,id):null,
                    onSecondaryTapDown:canOpen&&!dragging?(d)=>stationStripMenu(id,d.globalPosition):null,
                    child:SizedBox(width:stripHeight*.75-7,child:Padding(padding:const EdgeInsets.all(3),
                      child:Column(children:[
                        Expanded(child:Stack(fit:StackFit.expand,children:[
                          projectPreviews.image(row,120,enabled:true),
                          if(stationExports.contains(id))
                            Align(alignment:AlignmentDirectional.bottomStart,child:Tooltip(message:tr('Exported this session'),
                              child:const DesktopArtworkBadge(Icons.file_download_done))),
                          if(stationSelection.contains(id)||tags[id]?['star']==true)
                            Align(alignment:AlignmentDirectional.topEnd,child:DesktopArtworkBadge(
                              stationSelection.contains(id)?Icons.check_circle:Icons.favorite)),
                        ])),
                        if(stationNames)Text(name,key:ValueKey('windows-filmstrip-name-$id'),
                          style:Theme.of(context).textTheme.bodySmall,maxLines:1,overflow:TextOverflow.ellipsis),
                      ])))),
                  builder:(ctx,progress,child)=>Material(
                    key:ValueKey('windows-filmstrip-card-$id'),
                    animationDuration:Duration.zero,color:Color.lerp(surface,_lilacWash,progress),
                    shape:RoundedRectangleBorder(borderRadius:_desktopControlRadius,
                      side:BorderSide(color:Color.lerp(_hairline,_accentInk,progress)!,width:1+progress)),
                    clipBehavior:Clip.antiAlias,child:child))))));
          }));
      final statusMetadata='1200 × 1600 · ${currentName("Profile")} · ${tr(stationLabel)}';
      final previewState=tr(ready?'Preview ready':failed?'Preview unavailable':'Rendering preview');
      final statusText='$previewState · $statusMetadata';
      Widget statusReadout()=>LayoutBuilder(builder:(context,box){
        final theme=Theme.of(context),style=theme.textTheme.bodySmall?.copyWith(fontSize:13);
        final stateStyle=style?.copyWith(fontWeight:FontWeight.w600);
        // Reserve the widest possible state at this text scale. A render
        // transition must not push the metadata or neighboring controls.
        double width(String label){
          final painter=TextPainter(text:TextSpan(text:tr(label),style:stateStyle),
            textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context),
            maxLines:1)..layout();
          final result=painter.width.ceilToDouble();painter.dispose();return result;
        }
        final stateWidth=['Preview ready','Preview unavailable','Rendering preview']
          .map(width).reduce(math.max);
        final state=Text(previewState,key:const ValueKey('windows-canvas-preview-status'),
          style:stateStyle,maxLines:1,overflow:TextOverflow.ellipsis);
        final metadata=Text(statusMetadata,key:const ValueKey('windows-canvas-status-metadata'),
          style:style,maxLines:1,overflow:TextOverflow.ellipsis);
        return Semantics(label:statusText,excludeSemantics:true,child:Tooltip(
          message:statusText,excludeFromSemantics:true,
          child:box.maxWidth>=stateWidth+_WinSpace.related+100
            ?Row(children:[SizedBox(width:stateWidth,child:state),
              const SizedBox(width:_WinSpace.related),Expanded(child:metadata)])
            :state));
      });
      final status=Material(color:surface,child:Stack(children:[
        IconButtonTheme(data:IconButtonThemeData(style:IconButton.styleFrom(
          minimumSize:const Size.square(_WinSpace.statusButton),padding:const EdgeInsets.all(6),iconSize:_WinSpace.editorIcon,
          tapTargetSize:MaterialTapTargetSize.shrinkWrap,
          shape:_desktopControlShape)),
          child:Padding(padding:const EdgeInsets.symmetric(horizontal:4,vertical:3),child:Row(children:[
        if(!desktopFocusMode)...[
        IconButton(key:const ValueKey('windows-filmstrip-toggle'),
          tooltip:tr(desktopLayout.filmstripVisible?'Hide filmstrip':'Show filmstrip'),
          icon:const _StudioIcon(Icons.photo_library_outlined),onPressed:(){
            changeDesktopLayout(desktopLayout.copyWith(filmstripVisible:!desktopLayout.filmstripVisible));
            saveDesktopLayout();
          }),
        if(stationFavourites)IconButton(tooltip:tr('Show all projects'),icon:const _StudioIcon(Icons.filter_alt_off),
          onPressed:()=>setState(()=>stationFavourites=false)),
        if(stationSelection.isNotEmpty)IconButton(tooltip:'${tr("Prepare favourites")} (${stationSelection.length})',onPressed:canOpen&&!dragging
            ?()=>stationBatch(ids.where(stationSelection.contains).toList()):null,
            icon:Text('${stationSelection.length} ✓')),
        if(desktopLayout.filmstripVisible)PopupMenuButton<int>(
          key:const ValueKey('windows-filmstrip-size'),tooltip:tr('Filmstrip size'),
          icon:const _StudioIcon(Icons.arrow_drop_down,size:16),padding:EdgeInsets.zero,
          onSelected:(height){
            changeDesktopLayout(desktopLayout.copyWith(filmstripHeight:height));
            saveDesktopLayout();
          },itemBuilder:(_)=>[for(final height in const [68,92,116])
            CheckedPopupMenuItem(value:height,checked:height==desktopLayout.filmstripHeight,
              child:Text(tr(height==68?'Small':height==92?'Medium':'Large')))]),
        ],
        if(!framing&&!protect)...[
          IconButton(key:const ValueKey('windows-zoom-out'),tooltip:'${tr("Zoom out")} (Ctrl+−)',
            icon:const _StudioIcon(Icons.remove),onPressed:canOpen&&!dragging?()=>desktopStepZoom(false):null),
          desktopZoomMenu(canOpen&&!dragging),
          IconButton(key:const ValueKey('windows-zoom-in'),tooltip:'${tr("Zoom in")} (Ctrl++)',
            icon:const _StudioIcon(Icons.add),onPressed:canOpen&&!dragging?()=>desktopStepZoom(true):null),
        ],
        const SizedBox(width:_gap),
        desktopSaveIndicator(),
        Expanded(child:statusReadout()),
        IconButton(key:const ValueKey('windows-focus-toggle'),
          tooltip:desktopCommandTooltip(desktopFocusMode?'Exit focus view':'Focus view','focus',enabled:!locked),
          icon:_StudioIcon(desktopFocusMode?Icons.close_fullscreen:Icons.center_focus_strong),
          onPressed:locked?null:()=>setState(()=>desktopFocusMode=!desktopFocusMode)),
        if(!desktopFullscreen)IconButton(key:const ValueKey('windows-native-fullscreen-toggle'),
          tooltip:desktopCommandTooltip('Full-screen editing','fullscreen',enabled:!locked&&!desktopFullscreenChanging),icon:const _StudioIcon(Icons.fullscreen),
          onPressed:locked||desktopFullscreenChanging?null:desktopToggleFullscreen),
        IconButton(key:const ValueKey('windows-full-preview'),tooltip:desktopCommandTooltip('Full screen preview','preview',enabled:canOpen),
          icon:const _StudioIcon(Icons.open_in_full),onPressed:canOpen?()=>fullPreview(immersive:true):null),
      ]))),PositionedDirectional(start:0,end:0,top:0,child:IgnorePointer(
        child:ColoredBox(color:Theme.of(ctx).dividerColor,child:SizedBox(height:desktopRuleWidth(MediaQuery.devicePixelRatioOf(ctx)))))),
      ]));
      if(desktopFocusMode)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,
        children:[Expanded(child:canvas),status]);
      final theme=Theme.of(ctx);
      final layout=intermediate?desktopLayout.copyWith(navigationVisible:desktopSnapNavigation):desktopLayout;
      return DesktopWorkspaceShell(layout:layout,navigationTitle:'Tools',
        inspectorTitle:optionsOpen?'Options':'Editor',
        navigation:FocusScope(node:desktopToolFocus,child:navigation),
        inspector:FocusScope(node:desktopPropertyFocus,child:Theme(
          data:theme.copyWith(visualDensity:inspectorDensity,
            iconButtonTheme:IconButtonThemeData(style:theme.iconButtonTheme.style?.copyWith(
              visualDensity:inspectorDensity))),
          child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            // Keep the offstage panel's viewport stable while the rail closes.
            if(desktopAutoDocked)desktopPinnedAuto(locked||dragging),
            Expanded(child:stationDock(inspector,locked||dragging)),
          ]))),
        inspectorAction:Row(mainAxisSize:MainAxisSize.min,children:[
          if(optionsOpen)IconButton(key:const ValueKey('windows-close-options'),
            tooltip:tr('Show adjustments'),icon:const _StudioIcon(Icons.close,size:_WinSpace.icon),
            onPressed:locked||dragging?null:()=>setState(()=>desktopOptionsVisible=false))
          else if(!desktopHistoryVisible)IconButton(key:const ValueKey('windows-modified-only'),tooltip:tr(stationChanges?'Show adjustments':'Show modified only'),
            isSelected:stationChanges,icon:const _StudioIcon(Icons.filter_list,size:_WinSpace.icon),
            onPressed:locked||dragging?null:()=>setState((){stationChanges=!stationChanges;stationCatalog=null;})),
          historyAction]),showingHistory:desktopHistoryVisible,
        canvas:FocusScope(node:desktopCanvasFocus,child:canvas),
        filmstrip:filmstrip,status:status,continuousEdit:dragging,onLayoutChanged:(next){
          if(intermediate){
            desktopSnapNavigation=next.navigationVisible;
            next=next.copyWith(navigationVisible:desktopLayout.navigationVisible);
          }
          changeDesktopLayout(next);
        },
        onLayoutSettled:saveDesktopLayout);
    });
}


/// A fixed extent lets us reveal even an unbuilt tab without mounting every
/// project. Keep the user's scroll position through ordinary editor rebuilds.
class DesktopProjectTabs extends StatefulWidget {
  final List<String> ids;
  final String active;
  final String Function(String) title;
  final ValueChanged<String>? select,close;
  final String closeLabel;
  final Widget? activeIndicator;
  final bool continuousEdit,revealSelectionOnMount;
  const DesktopProjectTabs({super.key,this.activeIndicator,required this.ids,required this.active,
    required this.title,required this.select,required this.close,required this.closeLabel,
    this.continuousEdit=false,this.revealSelectionOnMount=false});
  @override State<DesktopProjectTabs> createState()=>_DesktopProjectTabsState();
}

class _DesktopProjectTabsState extends State<DesktopProjectTabs>{
  static const extent=184.0;
  final scroll=ScrollController(keepScrollOffset:false);
  (String,int,double)? previous;
  @override void dispose(){scroll.dispose();super.dispose();}

  void reveal(int index,double width){
    final request=(widget.active,index,width);
    if(request==previous)return;
    previous=request;
    if(index<0)return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||previous!=request||!scroll.hasClients)return;
      final position=scroll.position;
      if(!position.hasContentDimensions)return;
      final start=index*extent,end=start+extent;
      final offset=position.pixels;
      final target=start<offset?start:end>offset+position.viewportDimension?
        end-position.viewportDimension:offset;
      if(target!=offset)scroll.jumpTo(target.clamp(0.0,position.maxScrollExtent).toDouble());
    });
  }

  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,box){
    final overflow=widget.ids.length*extent>box.maxWidth;
    final ids=widget.ids;
    return Row(children:[
      Expanded(child:LayoutBuilder(builder:(context,area){
        reveal(ids.indexOf(widget.active),area.maxWidth);
        final colors=Theme.of(context).colorScheme;
        final contrast=MediaQuery.highContrastOf(context)||highContrast;
        return ListView.builder(controller:scroll,scrollDirection:Axis.horizontal,
          primary:false,itemExtent:extent,itemCount:ids.length,
          findChildIndexCallback:(key){
            final index=key is ValueKey<String>?ids.indexOf(key.value):-1;
            return index<0?null:index;
          },
          itemBuilder:(ctx,index){
            final id=ids[index],active=id==widget.active;
            final title=widget.title(id);
            return Semantics(key:ValueKey(id),selected:active,child:GestureDetector(
              behavior:HitTestBehavior.opaque,excludeFromSemantics:true,
              onTertiaryTapUp:widget.close==null?null:(_)=>widget.close?.call(id),
              child:DesktopStripWheel(child:_DesktopFeedback(
              highlighted:active,revealOnMount:widget.revealSelectionOnMount,
              animate:!widget.continuousEdit&&_decorativeMotionEnabled(ctx),
              child:Row(children:[
                if(active&&widget.activeIndicator!=null)widget.activeIndicator!,
                Expanded(child:Tooltip(message:title,excludeFromSemantics:true,
                  child:TextButton(key:ValueKey('windows-edit-tab-$id'),
                  // The selected tab is not a redundant action, but its
                  // title must remain readable even while a project loads.
                  style:TextButton.styleFrom(
                    padding:const EdgeInsets.symmetric(horizontal:8),
                    foregroundColor:colors.onSurfaceVariant,
                    disabledForegroundColor:active?colors.onSurface:null,
                    shape:const RoundedRectangleBorder(),
                    textStyle:TextStyle(fontSize:13,fontWeight:active?FontWeight.w600:FontWeight.w400)),
                  onPressed:active||widget.select==null?null:()=>widget.select?.call(id),
                  child:Text(title,maxLines:1,overflow:TextOverflow.ellipsis)))),
                SizedBox(width:_WinSpace.editorButton.width,child:IconButton(key:ValueKey('windows-close-tab-$id'),
                  tooltip:active?widget.closeLabel:tr('Close tab'),
                  padding:EdgeInsets.zero,icon:const _StudioIcon(Icons.close,size:18),
                  onPressed:widget.close==null?null:()=>widget.close?.call(id))),
              ]),
              builder:(ctx,progress,child)=>Material(
                key:ValueKey('windows-tab-surface-$id'),
                animationDuration:Duration.zero,
                color:Color.alphaBlend(colors.primary.withOpacity(progress*(contrast ? .24 : .12)),colors.surface),
                child:Stack(fit:StackFit.expand,children:[
                  PositionedDirectional(end:0,top:9,bottom:9,child:VerticalDivider(
                    width:1,color:colors.outlineVariant)),
                  child!,
                  // A persistent accent rule identifies selection without
                  // requiring a stronger fill or an animated layout shift.
                  PositionedDirectional(start:8,end:8,bottom:0,child:IgnorePointer(
                    child:ColoredBox(key:ValueKey('windows-tab-indicator-$id'),
                      color:colors.primary.withOpacity(progress),child:const SizedBox(height:3)))),
                ]))))));
          });
      })),
      if(overflow)PopupMenuButton<String>(key:const ValueKey('windows-tab-list'),
        tooltip:tr('Open tabs'),icon:const _StudioIcon(Icons.arrow_drop_down),
        enabled:widget.select!=null,initialValue:widget.active,
        onSelected:(id){
          if(widget.ids.contains(id)&&id!=widget.active)widget.select?.call(id);
        },
        itemBuilder:(_)=>[for(final id in ids)CheckedPopupMenuItem<String>(
          key:ValueKey('windows-tab-menu-$id'),value:id,checked:id==widget.active,
          child:Text(widget.title(id),maxLines:1,overflow:TextOverflow.ellipsis))]),
    ]);
  });
}

class DesktopArtworkBadge extends StatelessWidget{
  final IconData icon;
  const DesktopArtworkBadge(this.icon,{super.key});
  @override Widget build(BuildContext context)=>DecoratedBox(
    decoration:BoxDecoration(borderRadius:_desktopInsetRadius,
      color:highContrast?Colors.black:Colors.black87),
    child:SizedBox.square(dimension:_WinSpace.icon,child:Center(
      child:Icon(icon,color:Colors.white,size:16))));
}
