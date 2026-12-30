part of 'main.dart';

double railHeight(BuildContext context)=>!_desktop&&!highContrast&&MediaQuery.textScalerOf(context).scale(14)<=14.5?64.0:math.max(highContrast?88.0:80.0,
    48+MediaQuery.textScalerOf(context).scale(14)*2.3);

String settingTip(String key)=>switch(key){
      'Frame'=>'Fit keeps the whole image. Fill crops the edges. Drag to reframe.',
      'Profile'=>'Try Anime Classic for line art or Portrait for people.',
      'Color'=>'Try Skipper Legacy. Compare skin tones and reds before sending.',
      'Dither'=>'Start with Automatic. Zoom in to judge grain in smooth areas.',
      'Table brightness'=>'Adjust midtones for this color table. Use 0% for the original colors. Black and white stay fixed.',
      'Shadow cutoff'=>'Below this brightness, disable edge damping and sharpening. Colour images use serpentine Floyd–Steinberg at the selected strength.',
      'Strength'=>'Lower the strength to reduce visible dots. Check gradients for banding.',
      '1-bit threshold'=>'Choose Photo, Manga or Line art in Dithering Options. Invert 1-bit swaps paper and ink.',
      'Invert 1-bit'=>'Swap paper white and the selected ink without changing the dithering pattern.',
      'Softness'=>'Soften strong edges and reduce halos before dithering.',
      'Ideal softening'=>'Gently blur source colours before dithering for a softer print. Start at 20% and check fine outlines; 0% leaves the original render unchanged.',
      'Smoothing'=>'Smooth flat areas while keeping outlines. Check fine lines as you increase it.',
      'Adaptive sharpening'=>'Increase gradually until outlines look crisp. Check for bright halos.',
      'Brightness'=>'Raise to reveal shadows. Check that highlights retain detail.',
      'Contrast'=>'Increase to separate dark and light tones.',
      'Saturation'=>'Raise for richer colours. Check skin tones and reds.',
      _=>'Tap the number to enter a value. Double-tap it to reset.',
    };

extension _EditorDrawer on _StudioState {
  String get explanation{
    if(tab=='Frame')return tr(values['fill']==1?
      'Fill crops the edges. Drag to reframe or pinch to zoom.':
      'Fit shows the whole image. Drag to position it.');
    if(tab=='Adjust')return tr(settingTip(adjust));
    final name=options(tab)[values[tab]!.toInt()] as String;
    final note=_optionNote(tab,name);
    if(note.isNotEmpty)return note;
    if(tab=='Texture')return tr('Choose a surface pattern. Adjust its intensity with Texture mix.');
    if(tab=='Filter')return tr('Change the overall colour and tone before dithering.');
    return tr(settingTip(tab));
  }

  Widget inlineHint(){
    if(drawerLevel!=2)return const SizedBox.shrink();
    return Padding(
      padding:const EdgeInsets.symmetric(horizontal:_inset,vertical:6),
      child:Align(alignment:Alignment.centerLeft,child:Text(explanation,
        key:const ValueKey('settingHint'),
        style:TextStyle(fontSize:15,height:1.25,color:highContrast?_primaryText:_secondaryText))));
  }

  void snapDrawer(int level){
    if(autoLocked)return;
    final next=level.clamp(0,2).toInt();
    if(next!=drawerLevel&&!MediaQuery.disableAnimationsOf(context))_studioHaptic();
    setState((){drawerLevel=next;drawerDrag=null;});
  }

  Widget drawerHeader({bool allowFold=true})=>LayoutBuilder(builder:(ctx,box){
    final pinLabel=tr(referenceSettings==null?'Pin A':'Clear A');
    final paperLabel=tr('E Ink preview');
    final scaler=MediaQuery.textScalerOf(ctx);
    double measure(String label,TextStyle style){
      final painter=TextPainter(text:TextSpan(text:label,style:style),
        textScaler:scaler,textDirection:Directionality.of(ctx),maxLines:1)..layout();
      final width=painter.width;painter.dispose();return width;
    }
    final pinWidth=measure(pinLabel,const TextStyle(fontSize:16,fontWeight:FontWeight.w600));
    final paperWidth=measure(paperLabel,Theme.of(ctx).textTheme.bodyMedium!);
    // Keep all four controls at their normal touch sizes. At large text
    // sizes a two-line paper caption would exceed the fixed 48px header,
    // so prefer the icon/labelled switch instead of clipping either action.
    final large=scaler.scale(15)>22;
    final sidebar=_desktop&&!allowFold;
    // The preview caption is flexible. Keep Pin A visible when only the caption needs to shrink.
    final compact=pinWidth+(allowFold?205:157)+(large?paperWidth:24)>box.maxWidth;
    final paperSwitch=Tooltip(message:paperLabel,excludeFromSemantics:true,
      child:Semantics(label:paperLabel,child:Switch(
        key:const ValueKey('drawer-paper-preview'),value:values['paper']==1,
        onChanged:(on)=>change({'paper':on?1:0}))));
    return Padding(padding:EdgeInsets.symmetric(vertical:sidebar?4:0),child:Row(
      mainAxisAlignment:sidebar?MainAxisAlignment.spaceBetween:MainAxisAlignment.center,children:[
      if(compact)IconButton(key:const ValueKey('drawer-pin'),tooltip:pinLabel,
        onPressed:ready?pin:null,icon:_StudioIcon(Icons.compare_outlined,color:referenceSettings!=null?_accentInk:null))
      else TextButton.icon(style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:4)),
        onPressed:ready?pin:null,icon:const _StudioIcon(Icons.compare_outlined),label:Text(pinLabel)),
      if(sidebar)
        Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Row(
          mainAxisAlignment:MainAxisAlignment.center,children:[
            if(!compact||!large)...[
              Flexible(child:Text(paperLabel,maxLines:1,overflow:TextOverflow.ellipsis,
                style:Theme.of(ctx).textTheme.bodyMedium)),
              const SizedBox(width:6),
            ],
            paperSwitch,
          ])))
      else if(compact&&large)
        Expanded(child:Center(child:Row(mainAxisSize:MainAxisSize.min,children:[
          if(box.maxWidth>=276)const ExcludeSemantics(child:_StudioIcon(Icons.palette_outlined,size:22)),
          paperSwitch,
        ])))
      else...[
        const SizedBox(width:4),
        Flexible(child:Text(paperLabel,maxLines:2,overflow:TextOverflow.ellipsis)),
        paperSwitch,
      ],
      PopupMenuButton<int>(tooltip:tr('Loupe magnification'),icon:_StudioIcon(Icons.zoom_in_outlined,color:inspectMode?_accentInk:null),
        initialValue:inspectMode?magnification:0,onSelected:(value)=>setState((){
          inspectMode=value!=0;
          if(inspectMode)magnification=value;
        }),
        itemBuilder:(_)=>[
          PopupMenuItem<int>(value:0,child:Text(tr('Hold for original'))),
          for(final n in [2,4,8])PopupMenuItem<int>(value:n,child:Text('$n×')),
        ]),
      if(allowFold)IconButton(tooltip:tr(folded?'Show controls':'Hide controls'),
        onPressed:()=>snapDrawer(folded?1:0),
        icon:_StudioIcon(folded?Icons.keyboard_arrow_up:Icons.keyboard_arrow_down)),
    ]));
  });

  Widget expandedTools()=>Padding(padding:const EdgeInsets.all(_inset),child:Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Wrap(spacing:_gap,runSpacing:_gap,children:[
        if(!_desktop)ActionChip(key:const ValueKey('android-switch-editor-mode'),
          avatar:const _StudioIcon(Icons.swap_horiz),
          label:Text(tr(proEdit?'Switch to Quick Edit':'Switch to Pro Edit')),
          onPressed:ready&&!autoLocked&&!dragging&&!returningHome&&!openingTransfer&&
              !finishingEditor&&!switchingEditorMode?switchEditorMode:null),
        if(!_desktop&&proEdit)...[
          for(final action in <String,Future<void> Function()>{
            'Mixer':mixer,'Selective':local,'Lab':laboratory,
            'Simulation':simulation,'History':timeline,
          }.entries)
            ActionChip(key:ValueKey('pro-tool-${action.key}'),label:Text(tr(action.key)),
              onPressed:ready&&!autoLocked&&reason(action.key)==null?action.value:null),
          ActionChip(key:const ValueKey('pro-dither-preview'),
            label:Text('${tr("Dither")} · ${tr("Try options live")}'),
            onPressed:!ready||autoLocked||dragging||
                desktopDitherComparisonIds(catalog,values).length<2?null:()async{
              rememberAdjustment();
              setState(()=>tab='Dither');
              await browse(audition:true);
            }),
          ActionChip(label:Text(tr('Reset inspection zoom')),
            onPressed:autoLocked||dragging?null:()=>updatePreview((){
              inspectMode=false;
              resetInspection();
            })),
        ],
        for(final key in commands(section))
          if(sliders.containsKey(key)&&reason(key)==null)
            ActionChip(label:Text('${sectionName(key)} · ${values[key]!.round()}'),
              onPressed:()=>setState((){
                sliderSection=section;adjust=key;tab='Adjust';
              })),
        ActionChip(avatar:const _StudioIcon(Icons.restart_alt_outlined),label:Text(tr('Reset section')),
          onPressed:modified(section)?()=>resetSection(section):null),
      ]),
    ]));

  Widget editorCanvas()=>AutoProgressMotion(active:analysing,run:autoRun,
    fraction:autoWidth==0||progress==0?null:math.min(.99,progress),conserve:motionConserve,
    expectedInterval:autoExpectedInterval,stage:autoWidth,
    builder:(ctx,motion)=>LayoutBuilder(builder:(ctx,box){
    final available=box.maxHeight;
    final touchScale=MediaQuery.textScalerOf(ctx).scale(16)/16;
    final side=!_desktop&&available>=260&&touchScale<=1.4&&
        (box.maxWidth>=840||box.maxWidth>=760&&box.maxWidth>available);
    final inspector=side?(box.maxWidth*.42).clamp(352.0,480.0).toDouble():0.0;
    final left=(_androidControlDirection??Directionality.of(ctx))==TextDirection.rtl;
    final status=autoPanelHeight(ctx);
    final header=_desktop?70.0:48.0;
    final shortcuts=!inlineAdjustments&&!_desktop&&section=='Adjust'&&tab=='Adjust';
    final protectPreview=analysing||autoVisualFinishing;
    final hasStatus=analysing||autoResults!=null;
    final body=(hasStatus?status:0.0)+controlHeight(ctx)+railHeight(ctx)+4+(shortcuts?48.0:0.0);
    // During Auto give the frame and the drawer disjoint space, even at
    // the expanded snap or halfway through a drag. Controls still scroll.
    final previewReserve=(available*.38).clamp(108.0,240.0).toDouble();
    final shortTouch=!_desktop&&!side&&available<420;
    final drawerLimit=(protectPreview||shortTouch)&&!side?math.max(header,available-previewReserve):available;
    final compact=side?math.min(available,header+body):math.min(drawerLimit,math.min(header+body,math.max(header,available*.64)));
    final expanded=side?available:math.min(drawerLimit,compact+math.min(200.0,available*.29));
    final stops=[header,compact,expanded];
    final focused=autoLocked;
    final extent=focused?math.min(drawerLimit,math.max(header,status+12)):
        (drawerDrag??stops[drawerLevel]).clamp(header,math.max(header,expanded)).toDouble();
    final moving=drawerDrag!=null;
    final visible=!folded||moving;
    // Outside Auto the extra tools can still slide over the compact preview.
    final inset=protectPreview||focused||shortTouch?extent:math.min(extent,compact);
    // Snap both constraints together when Auto takes focus. After the
    // verified result unlocks, ease the matched preview/drawer bounds
    // alongside the entering results sheet instead of jumping the artwork.
    // The sheet opens immediately; this is presentation-only.
    final travel=moving||(protectPreview&&focused)||!motion.animate?Duration.zero:_motion(ctx,_Motion.normal);
    return Stack(children:[
      AnimatedPositioned(duration:travel,
        curve:_Motion.settle,left:left?inspector:0,right:left?0:inspector,top:0,bottom:side?0:inset,child:Column(children:[
        Expanded(child:ClipRect(key:const ValueKey('auto-preview-pane'),
          // The shared glow can spill outside the artwork, never outside
          // its reserved preview pane or over the expanded editor controls.
          clipBehavior:protectPreview?Clip.hardEdge:Clip.none,
          child:_OperationRoom(active:protectPreview,animate:motion.animate,
          child:ExcludeFocus(excluding:focused,child:IgnorePointer(ignoring:focused,
          child:preview(frameLight:protectPreview?NeonFrame(
            key:ValueKey('auto-frame-effect-$autoRun'),
            style:NeonFrameStyle.analysis,
            complete:autoVisualFinishing&&!busy,
            animate:foreground&&_operationArtworkEnabled(ctx)&&TickerMode.of(ctx),
            lightweight:motionConserve,onFinish:(){
              if(mounted&&autoVisualFinishing)setState(()=>autoVisualFinishing=false);
            }):null)))))),
        if(failed)TextButton(onPressed:retryEditorPreview,child:Text(tr('Retry preview'))),
        SizedBox(height:6,child:analysing?Center(key:ValueKey('auto-progress-$autoRun'),
          child:motion.bar(key:const ValueKey('auto-progress'),label:tr('Auto progress'),
            value:autoWidth==0?tr('Analysing colours'):'$autoProgressPercent%')):
          busy||picking?(_desktop?_windowsRenderProgress(ctx,motionConserve):
            LinearProgressIndicator(value:_motionEnabled(ctx)&&!motionConserve?null:0.0,semanticsLabel:tr('Rendering preview'))):null),
      ])),
      Align(alignment:side?(left?Alignment.bottomLeft:Alignment.bottomRight):Alignment.bottomCenter,child:AnimatedContainer(
        width:side?inspector:box.maxWidth,
        key:const ValueKey('editor-controls-panel'),
        duration:travel,curve:_Motion.settle,
        height:extent,clipBehavior:Clip.antiAlias,
        decoration:BoxDecoration(
          color:highContrast||_oled?surface:surface.withAlpha(246),
          boxShadow:highContrast||_oled?null:const [
            BoxShadow(color:Color(0x20000000),blurRadius:18,offset:Offset(0,4))],
          borderRadius:_panelRadius,
          border:Border.all(strokeAlign:_desktop?BorderSide.strokeAlignInside:BorderSide.strokeAlignOutside,color:highContrast?_primaryText:proEdit?_accentInk.withAlpha(120):_hairline)),
        child:focused?Padding(padding:const EdgeInsets.all(5),child:Center(
          child:analysing?autoStatus(motion):autoBanner(autoResults!,motion))):Column(children:[
          Semantics(container:true,explicitChildNodes:true,label:tr('Editing drawer'),
            value:tr(['Collapsed','Compact','Expanded'][drawerLevel]),
            increasedValue:drawerLevel<2?tr(['Compact','Expanded'][drawerLevel]):null,
            decreasedValue:drawerLevel>0?tr(['Collapsed','Compact'][drawerLevel-1]):null,
            onIncrease:drawerLevel<2?()=>snapDrawer(drawerLevel+1):null,
            onDecrease:drawerLevel>0?()=>snapDrawer(drawerLevel-1):null,
            child:GestureDetector(key:const ValueKey('drawerHandle'),behavior:HitTestBehavior.opaque,
              onVerticalDragStart:(_)=>setState(()=>drawerDrag=extent),
              onVerticalDragUpdate:(d)=>setState((){
                drawerDrag=((drawerDrag??extent)-d.delta.dy).clamp(header,expanded).toDouble();
              }),
              onVerticalDragCancel:()=>snapDrawer(drawerLevel),
              onVerticalDragEnd:(d){
                final delta=(drawerDrag??extent)-stops[drawerLevel];
                final speed=-(d.primaryVelocity??0);
                final direction=speed.abs()>420?speed.sign:delta.abs()>28?delta.sign:0;
                snapDrawer(drawerLevel+direction.toInt());
              },
              child:SizedBox(height:_desktop?header-2:header,child:!_desktop?Stack(
                fit:StackFit.expand,children:[
                  drawerHeader(),
                  Align(alignment:Alignment.topCenter,child:IgnorePointer(child:Container(
                    width:30,height:3,decoration:BoxDecoration(color:_secondaryText,borderRadius:BorderRadius.circular(3))))),
                ]):Column(children:[
                GestureDetector(behavior:HitTestBehavior.opaque,
                  onTap:()=>snapDrawer(drawerLevel==2?1:drawerLevel+1),
                  child:SizedBox(height:20,width:double.infinity,child:Center(child:Container(
                    width:32,height:4,decoration:BoxDecoration(color:highContrast?_primaryText:proEdit?_accentInk:_secondaryText,
                      borderRadius:BorderRadius.circular(4)))))),
                Expanded(child:drawerHeader()),
              ])))),
          Expanded(child:_DrawerContentTransition(
            visible:visible,duration:travel,
            child:visible?SingleChildScrollView(primary:false,child:Column(children:[
              if(analysing)autoStatus(motion)
              else if(autoResults!=null)autoBanner(autoResults!,motion)
              else if(drawerLevel==2)summary(),
              if(shortcuts)adjustmentShortcuts(),
              tray(),
              if(drawerLevel==2||moving&&extent>compact)expandedTools(),
            ])):null,
          )),
        ]))),
    ]);
  }));
}


/// Keep the outgoing compact or expanded controls attached to the closing
/// card until its bounds settle. A hidden tray stops receiving pointer,
/// keyboard and accessibility actions immediately, even during the fade.
/// Reversing mid-transition uses the same subtree and current opacity.
class _DrawerContentTransition extends StatefulWidget{
  final bool visible;
  final Duration duration;
  final Widget? child;
  const _DrawerContentTransition({required this.visible,required this.duration,required this.child});
  @override State<_DrawerContentTransition> createState()=>_DrawerContentTransitionState();
}
class _DrawerContentTransitionState extends State<_DrawerContentTransition>{
  Widget? retained;
  @override void initState(){super.initState();retained=widget.child;}
  @override void didUpdateWidget(covariant _DrawerContentTransition old){
    super.didUpdateWidget(old);
    if(widget.child!=null)retained=widget.child;
    else if(widget.duration==Duration.zero)retained=null;
  }
  @override Widget build(BuildContext context)=>TweenAnimationBuilder<double>(
    tween:Tween(begin:widget.visible?1.0:0.0,end:widget.visible?1.0:0.0),
    duration:widget.duration,curve:_Motion.settle,child:retained,
    onEnd:(){
      if(!widget.visible&&retained!=null)setState(()=>retained=null);
    },
    builder:(_,opacity,child){
      if(child==null||!widget.visible&&opacity<=0)return const SizedBox.shrink();
      return ExcludeFocus(excluding:!widget.visible,child:ExcludeSemantics(excluding:!widget.visible,
        child:IgnorePointer(ignoring:!widget.visible,child:Opacity(
          key:const ValueKey('drawer-content-opacity'),opacity:opacity,child:child))));
    },
  );
}


// Only the active section may paint interactive controls. Cross-fading
// entire control trees overlays old Fit/Fill, sliders and option buttons
// on the new row; a quick single-layer reveal keeps input immediate.
class _EditorTrayReveal extends StatefulWidget{
  final String tab;
  final bool animate;
  final Widget child;
  final Key revealKey;
  const _EditorTrayReveal({required this.tab,required this.animate,required this.child,
    this.revealKey=const ValueKey('editor-options-reveal')});
  @override State<_EditorTrayReveal> createState()=>_EditorTrayRevealState();
}
class _EditorTrayRevealState extends State<_EditorTrayReveal> with SingleTickerProviderStateMixin{
  late final controller=AnimationController(vsync:this,value:1,
    duration:const Duration(milliseconds:_Motion.fast));
  bool get moving=>widget.animate&&_motionEnabled(context);
  void settle(){controller.stop();controller.value=1;}
  @override void didChangeDependencies(){super.didChangeDependencies();if(!moving)settle();}
  @override void didUpdateWidget(covariant _EditorTrayReveal old){
    super.didUpdateWidget(old);
    if(!moving)settle();
    else if(old.tab!=widget.tab)controller.forward(from:0);
  }
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:controller,
    child:KeyedSubtree(key:ValueKey(widget.tab),child:widget.child),
    builder:(_,child)=>Opacity(key:widget.revealKey,
      opacity:.72+.28*_Motion.settle.transform(controller.value),child:child));
}
