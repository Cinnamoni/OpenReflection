part of 'main.dart';

Widget _desktopProofControl(Widget child,{required String label,VoidCallback? flip,
    ValueChanged<double>? move,bool vertical=false,double? position,
    double minimum=.02,double maximum=.98,bool touchAdjustable=false}){
  if(!_desktop){
    if(!touchAdjustable||position==null||move==null)return child;
    String amount(double n)=>'${(n*100).round()}%';
    return Semantics(container:true,slider:true,label:tr(label),value:amount(position),
      increasedValue:position<maximum?amount(math.min(maximum,position+.05)):null,
      decreasedValue:position>minimum?amount(math.max(minimum,position-.05)):null,
      onIncrease:position<maximum?()=>move(.05):null,
      onDecrease:position>minimum?()=>move(-.05):null,child:child);
  }
  final previous=vertical?LogicalKeyboardKey.arrowUp:LogicalKeyboardKey.arrowLeft;
  final next=vertical?LogicalKeyboardKey.arrowDown:LogicalKeyboardKey.arrowRight;
  final adjustable=move!=null&&position!=null;
  String percent(double value)=>'${(value*100).round()}%';
  final canIncrease=adjustable&&position<maximum;
  final canDecrease=adjustable&&position>minimum;
  // A transparent tool route leaves the editor painted. Only its topmost
  // comparison may expose a slider or take keyboard input.
  return Builder(builder:(context){
    if(ModalRoute.isCurrentOf(context)==false){
      return ExcludeFocus(child:ExcludeSemantics(child:IgnorePointer(child:child)));
    }
    return Semantics(label:tr(label),container:adjustable,slider:adjustable?true:null,
    value:adjustable?percent(position):null,
    increasedValue:canIncrease?percent(math.min(maximum,position+.05)):null,
    decreasedValue:canDecrease?percent(math.max(minimum,position-.05)):null,
    onIncrease:canIncrease?()=>move(.05):null,
    onDecrease:canDecrease?()=>move(-.05):null,
    child:MouseRegion(
    cursor:flip!=null?SystemMouseCursors.click:vertical?
      SystemMouseCursors.resizeUpDown:SystemMouseCursors.resizeLeftRight,
    child:Focus(onKeyEvent:(_,event){
      if(event is! KeyDownEvent&&event is! KeyRepeatEvent)return KeyEventResult.ignored;
      final key=event.logicalKey;
      if(flip!=null&&event is KeyDownEvent&&(key==LogicalKeyboardKey.enter||key==LogicalKeyboardKey.space)){
        flip();return KeyEventResult.handled;
      }
      if(move!=null&&(key==previous||key==next)){
        move(key==previous?-.05:.05);return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    },child:Builder(builder:(ctx)=>DecoratedBox(position:DecorationPosition.foreground,
      decoration:BoxDecoration(border:Focus.of(ctx).hasPrimaryFocus?Border.all(color:accent,width:2):null),
      child:adjustable?ExcludeSemantics(child:child):child)))));
  });
}


// Texture slots belong to one route. Existing native implementations and
// failed surface allocation can still return PNG bytes for the same request.
class _ProofFrame {
  final int? texture;
  final Uint8List? bytes;
  const _ProofFrame.bytes(Uint8List this.bytes):texture=null;
  const _ProofFrame.texture(int this.texture):bytes=null;
  static _ProofFrame? parse(Object? result){
    if(result is Uint8List)return result.isEmpty?null:_ProofFrame.bytes(result);
    if(result is Map&&result['texture'] is int)return _ProofFrame.texture(result['texture'] as int);
    return null;
  }
  Widget image({BoxFit fit=BoxFit.fill})=>texture!=null?
    Texture(textureId:texture!,filterQuality:FilterQuality.none):
    Image.memory(bytes!,fit:fit,filterQuality:FilterQuality.none);
}

// The standard Image keeps its stable stream and gapless playback. Only
// the Windows editor decorates its actual decoded RawImage, never a second
// renderer request or a differently keyed Image that flashes during decode.
extension _DesktopBytePreview on _StudioState {
  Widget desktopBytePreview(Uint8List bytes,FilterQuality quality){
    final ticket=generation,id=project;
    bool current()=>mounted&&id==project&&ticket==generation&&identical(bytes,proof);
    Widget surface(RawImage? raw,bool decoded,{bool decodeFailed=false})=>_DesktopDecodedProof(
      raw:raw,decoded:decoded&&current(),approved:current()&&ready,
      revision:ticket,dragging:dragging,quality:quality,
      animate:current()&&editing&&foreground&&!motionConserve&&!highContrast&&
        !dragging&&!autoLocked&&!picking&&!returningHome&&!finishingEditor,
      decodeFailed:decodeFailed,onDecodeFailed:(){
        // A failed draft can still be replaced by the authoritative render.
        // On an approved failure keep the old pixels, but don't advertise
        // them as an exportable current proof. Normal Retry stays available.
        if(current()&&proofReady)setState(()=>failed=true);
      });
    return Image.memory(bytes,key:const ValueKey('editor-byte-proof'),
      fit:BoxFit.fill,gaplessPlayback:true,filterQuality:quality,excludeFromSemantics:true,
      frameBuilder:(_,child,frame,__)=>child is RawImage?surface(child,frame!=null):child,
      errorBuilder:(_,__,___)=>surface(null,false,decodeFailed:true));
  }
}

class _DesktopDecodedProof extends StatefulWidget{
  final RawImage? raw;
  final bool decoded,approved,dragging,animate,decodeFailed;
  final int revision;
  final FilterQuality quality;
  final VoidCallback onDecodeFailed;
  const _DesktopDecodedProof({required this.raw,required this.decoded,required this.approved,
    required this.dragging,required this.animate,required this.decodeFailed,
    required this.revision,required this.quality,required this.onDecodeFailed});
  @override State<_DesktopDecodedProof> createState()=>_DesktopDecodedProofState();
}

class _DesktopDecodedProofState extends State<_DesktopDecodedProof> with SingleTickerProviderStateMixin{
  ui.Image? painted,outgoing;
  int? continuousRevision;
  bool hasApproved=false;
  late final AnimationController opacity;
  @override void initState(){
    super.initState();
    // Even a pending first decode can unmount before ever painting. Create
    // the ticker while this element is active, never lazily during dispose.
    opacity=AnimationController(vsync:this,value:1,
      duration:const Duration(milliseconds:_Motion.fast))..addStatusListener((status){
        if(status==AnimationStatus.completed&&outgoing!=null){
          final old=outgoing;
          setState(()=>outgoing=null);
          retire(old);
        }
      });
  }

  // RawImage is borrowed from Image's stream state. Clone only the two
  // frames we actually paint, and release our handles after the last frame.
  void retire(ui.Image? image){
    if(image!=null)WidgetsBinding.instance.addPostFrameCallback((_)=>image.dispose());
  }
  bool get moving=>widget.animate&&_decorativeMotionEnabled(context);
  void settle(){
    final old=outgoing;
    outgoing=null;
    opacity.stop();
    opacity.value=1;
    retire(old);
  }
  void sync(){
    if(widget.dragging)continuousRevision=widget.revision;
    if(!moving&&outgoing!=null)settle();
    final image=widget.raw?.image;
    // While a replacement decodes Image reports a null frame number
    // with the old gapless child. Keep that actual painted proof intact.
    if(!widget.decoded||image==null)return;
    if(painted?.isCloneOf(image)==true){
      if(widget.approved)hasApproved=true;
      return;
    }
    final old=painted;
    final interrupted=outgoing!=null;
    settle();
    painted=image.clone();
    // First proof, drafts, drag settlement, reduced motion and rapid
    // superseding proofs are exact immediately. Never stack three frames.
    if(old!=null&&hasApproved&&widget.approved&&moving&&!interrupted&&
        widget.revision!=continuousRevision){
      outgoing=old;
      opacity.forward(from:0);
    }else retire(old);
    if(widget.approved)hasApproved=true;
  }
  void reportFailure(){
    if(!widget.decodeFailed)return;
    final revision=widget.revision,callback=widget.onDecodeFailed;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted&&widget.decodeFailed&&widget.revision==revision)callback();
    });
  }
  @override void didChangeDependencies(){super.didChangeDependencies();sync();reportFailure();}
  @override void didUpdateWidget(covariant _DesktopDecodedProof old){
    super.didUpdateWidget(old);
    // render() advances the generation once more when the slider is released.
    // Keep that final proof immediate too, not just the live draft frames.
    if(old.dragging&&!widget.dragging)continuousRevision=widget.revision;
    sync();
    if(!old.decodeFailed||old.revision!=widget.revision)reportFailure();
  }
  @override void dispose(){
    opacity.dispose();
    painted?.dispose();outgoing?.dispose();
    super.dispose();
  }
  Widget pixels(ui.Image image)=>RawImage(image:image,fit:BoxFit.fill,
    filterQuality:widget.quality,invertColors:widget.raw?.invertColors??false);
  @override Widget build(BuildContext context){
    final current=painted,prior=outgoing;
    if(current==null)return widget.decodeFailed?
      Center(child:Text(tr('Preview unavailable'),textAlign:TextAlign.center)):
      const SizedBox.expand();
    return Semantics(image:true,child:Stack(fit:StackFit.expand,children:[
      if(prior!=null)...[
        pixels(prior),
        FadeTransition(opacity:opacity.drive(CurveTween(curve:_Motion.settle)),child:pixels(current)),
      ]else pixels(current),
    ]));
  }
}

class _ProofTextures {
  static int _next=0;
  final String session=(++_next).toString();
  Future<_ProofFrame?> request(String method,String slot,Map<String,Object?> args)async{
    try{
      return _ProofFrame.parse(await bridge.invokeMethod<Object>(method,
        {...args,'proofSession':session,'proofSlot':slot}));
    }catch(_){return null;}
  }
  void close(){
    bridge.invokeMethod<void>('closeProofTextures',session).catchError((_){});
  }
}


// Inspection is presentation-only. A comparison owner may retain it while
// requested proof pixels are unavailable, without displaying a stale pair.
class _ProofViewport{
  bool horizontal=false;
  double split=.5,zoom=1;
  Offset pan=Offset.zero;
}

class _ProofPair extends StatefulWidget{
  final _ProofFrame? a,b;
  final String first,second;
  final bool allowSwap,showLabels,selectionEnabled,conserveMotion,desktopSideBySide;
  final Widget? header;
  final bool headerOwnScroll;
  final Widget? details;
  final ValueChanged<int>? onSelect;
  final _ProofViewport? viewport;
  final VoidCallback? onRetry;
  final List<String>? stableLabels;
  _ProofPair(Uint8List a,Uint8List b,this.first,this.second,{this.allowSwap=true,this.showLabels=true,this.selectionEnabled=true,this.header,this.headerOwnScroll=false,this.details,this.onSelect,this.viewport,this.conserveMotion=false,this.desktopSideBySide=false}):
    a=_ProofFrame.bytes(a),b=_ProofFrame.bytes(b),onRetry=null,stableLabels=null;
  const _ProofPair.frames(this.a,this.b,this.first,this.second,{this.allowSwap=true,this.showLabels=true,this.selectionEnabled=true,this.header,this.headerOwnScroll=false,this.details,this.onSelect,this.viewport,this.onRetry,this.stableLabels,this.conserveMotion=false,this.desktopSideBySide=false});
  @override State<_ProofPair> createState()=>_ProofPairState();
}

class _ProofPairState extends State<_ProofPair> with SingleTickerProviderStateMixin{
  late int presentation=widget.desktopSideBySide?4:0;
  bool back=false;
  ModalRoute<dynamic>? presentationMenuRoute;
  final controlsScroll=ScrollController();
  late final AnimationController settling=AnimationController(vsync:this)..addListener((){
    final t=_Motion.settle.transform(settling.value);
    setState((){
      zoom=resetZoomStart+(1-resetZoomStart)*t;
      pan=Offset.lerp(resetPanStart,Offset.zero,t)!;
      split=resetSplitStart+(.5-resetSplitStart)*t;
    });
  });
  double resetZoomStart=1,resetSplitStart=.5;
  Offset resetPanStart=Offset.zero;
  void stopReset(){if(settling.isAnimating)settling.stop();}
  void resetInspection(){
    stopReset();
    final duration=_visualMotionConserve(context,widget.conserveMotion)?Duration.zero:_motion(context,_Motion.normal);
    if(duration==Duration.zero||(zoom==1&&pan==Offset.zero&&split==.5)){
      setState((){pan=Offset.zero;zoom=1;split=.5;});
      return;
    }
    resetZoomStart=zoom;resetPanStart=pan;resetSplitStart=split;
    settling.duration=duration;
    settling.forward(from:0);
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(settling.isAnimating&&!_decorativeMotionEnabled(context)){
      settling.stop();zoom=1;pan=Offset.zero;split=.5;
    }
  }
  @override void didUpdateWidget(covariant _ProofPair oldWidget){
    super.didUpdateWidget(oldWidget);
    if(settling.isAnimating&&(widget.conserveMotion||!identical(oldWidget.a,widget.a)||!identical(oldWidget.b,widget.b))){
      settling.stop();
      if(widget.conserveMotion){zoom=1;pan=Offset.zero;split=.5;}
    }
  }
  @override void dispose(){settling.dispose();controlsScroll.dispose();super.dispose();}
  late final _ProofViewport inspection=widget.viewport??_ProofViewport();
  bool get horizontal=>inspection.horizontal;
  set horizontal(bool value)=>inspection.horizontal=value;
  double get split=>inspection.split;
  set split(double value)=>inspection.split=value;
  double get zoom=>inspection.zoom;
  set zoom(double value)=>inspection.zoom=value;
  Offset get pan=>inspection.pan;
  set pan(Offset value)=>inspection.pan=value;
  double start=1;
  // Inspection coordinates are relative to the unzoomed proof. A change
  // in viewport size (rotation, split screen, text size) must not retain
  // an absolute offset that can push both proofs outside the new clip.
  Offset anchor=Offset.zero,tap=Offset.zero;
  Widget view(_ProofFrame frame,Size size)=>Transform.translate(
    offset:Offset(pan.dx*size.width,pan.dy*size.height),child:Transform.scale(
      scale:zoom,child:frame.image()));
  Widget caption(String label){
    final text=Text(label,maxLines:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center);
    final labels=widget.stableLabels;
    if(labels==null)return text;
    // A different ranked recipe can have a longer name. Measure the
    // available candidates once per layout so both action rows stay aligned.
    return LayoutBuilder(builder:(context,box){
      final painter=TextPainter(textDirection:Directionality.of(context),
        textScaler:MediaQuery.textScalerOf(context),maxLines:2,ellipsis:'…');
      double height=0;
      for(final name in labels){
        painter.text=TextSpan(text:name,style:DefaultTextStyle.of(context).style);
        painter.layout(maxWidth:box.maxWidth);
        height=math.max(height,painter.height);
      }
      painter.dispose();
      return SizedBox(height:height,child:Center(child:text));
    });
  }
  PopupMenuItem<int> presentationItem(int value,String label)=>PopupMenuItem(value:value,
    child:Builder(builder:(ctx){
      presentationMenuRoute=ModalRoute.of(ctx);
      return Text(label);
    }));
  Future<void> selectPresentation(int mode)async{
    final exit=presentationMenuRoute?.completed;
    presentationMenuRoute=null;
    // Keep the current proof still until the layers menu has departed.
    // The explanatory sheet must not overlap the outgoing popup.
    await exit;
    if(!mounted||ModalRoute.isCurrentOf(context)!=true)return;
    if(mode==3){
      await _adaptiveTool<void>(context:context,useSafeArea:true,
        sheetAnimationStyle:widget.conserveMotion?AnimationStyle.noAnimation:_sheetMotion(context),
        builder:(_)=>_InkStages(widget.conserveMotion));
      return;
    }
    stopReset();
    setState((){presentation=mode;back=false;});
  }
  @override Widget build(BuildContext context){
    // The painted action belongs to this proof, not a callback supplied by
    // a later widget update while the same comparison state is retained.
    final onSelect=widget.onSelect;
    final ready=widget.a!=null&&widget.b!=null;
    return _desktopActions(Scaffold(
    appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr('Compare')),actions:[
      PopupMenuButton<int>(tooltip:tr('Compare'),icon:const _StudioIcon(Icons.layers_outlined),
        initialValue:presentation,
        popUpAnimationStyle:widget.conserveMotion||!_decorativeMotionEnabled(context)?
          AnimationStyle.noAnimation:AnimationStyle(duration:const Duration(milliseconds:_Motion.fast)),
        onSelected:selectPresentation,onCanceled:()=>presentationMenuRoute=null,
        itemBuilder:(_){
          presentationMenuRoute=null;
          return [
            if(widget.desktopSideBySide)presentationItem(4,tr('Side by side')),
            presentationItem(0,'Split view'),
            presentationItem(1,'Flip print'),
            presentationItem(2,'Floating prints'),
            presentationItem(3,'How E Ink works'),
          ];
        }),
      if(presentation==0)IconButton(key:const ValueKey('compare-axis'),tooltip:horizontal?'A | B':'A ↕ B',
        onPressed:!ready?null:(){stopReset();setState((){horizontal=!horizontal;split=.5;});},
        icon:_StudioIcon(horizontal?Icons.vertical_split:Icons.horizontal_split)),
      IconButton(tooltip:tr('Reset zoom'),onPressed:!ready?null:resetInspection,
        icon:const _StudioIcon(Icons.zoom_out_map))]),
    body:SafeArea(child:LayoutBuilder(builder:(context,box)=>Column(children:[
      if(widget.header!=null)ConstrainedBox(
        constraints:BoxConstraints(maxHeight:box.maxHeight*.30),
        child:widget.headerOwnScroll?widget.header!:
          SingleChildScrollView(primary:false,child:widget.header!)),
      if(presentation==4)Expanded(child:Row(key:const ValueKey('windows-auto-side-by-side'),children:[
        for(final (label,proof) in [('A',widget.a),('B',widget.b)])
          Expanded(child:Padding(padding:const EdgeInsets.all(8),child:Column(children:[
            Text(label),
            Expanded(child:Center(child:AspectRatio(aspectRatio:.75,child:LayoutBuilder(builder:(_,box){
              final size=box.biggest;
              if(!ready||proof==null)return Center(child:widget.onRetry!=null?
                _StudioIcon(Icons.broken_image_outlined):const CircularProgressIndicator());
              return ClipRect(child:GestureDetector(
                onScaleStart:(s){stopReset();start=zoom;anchor=(s.localFocalPoint-size.center(Offset.zero))/size.width;},
                onScaleUpdate:(s)=>setState((){zoom=(start*s.scale).clamp(1,10).toDouble();
                  final limit=(zoom-1)/2;
                  pan=Offset((pan.dx+s.focalPointDelta.dx/size.width).clamp(-limit,limit),
                    (pan.dy+s.focalPointDelta.dy/size.height).clamp(-limit,limit));}),
                onDoubleTap:()=>setState((){zoom=zoom>1?1:2;pan=Offset.zero;}),
                child:view(proof,size)));
            })))),
          ]))),
      ]))else Expanded(child:Center(child:AspectRatio(aspectRatio:.75,child:LayoutBuilder(builder:(_,box){
        final size=box.biggest;
        Offset normalized(Offset point)=>Offset(point.dx/size.width-.5,point.dy/size.height-.5);
        Offset bounded(Offset position,double scale){
          final limit=math.max(0.0,scale-1)/2;
          return Offset(position.dx.clamp(-limit,limit),position.dy.clamp(-limit,limit));
        }
        // The proof can already occupy more than 1200 physical pixels on
        // a high-density phone. Match pinch zoom's bounds: 1:1 inspection
        // must never shrink either proof below the fitted preview.
        final native=(1200/(box.maxWidth*MediaQuery.devicePixelRatioOf(context))).clamp(1.0,10.0).toDouble();
        void pixelZoom(){stopReset();setState((){
          final next=(zoom-native).abs()<.01?1.0:native;
          pan=bounded(tap-(tap-pan)*(next/zoom),next);
          zoom=next;
        });}
        // The old proof belongs to its previous recipe and display mode.
        // Keep the same frame, but never paint those stale pixels.
        if(!ready)return DecoratedBox(decoration:BoxDecoration(color:_interactive,
          borderRadius:_cardRadius,border:Border.all(color:_hairline)),
          child:Center(child:widget.onRetry!=null?
            _StudioIcon(Icons.broken_image_outlined,color:_secondaryText,
              semanticLabel:tr('Preview unavailable')):
            const CircularProgressIndicator()));
        if(presentation!=0){
          final motion=!_visualMotionConserve(context,widget.conserveMotion)&&!highContrast&&_decorativeMotionEnabled(context);
          void turn()=>setState(()=>back=!back);
          Widget printFace(bool second)=>Stack(fit:StackFit.expand,children:[
            ClipRect(child:view(second?widget.b!:widget.a!,size)),
            Positioned(top:8,left:8,child:CircleAvatar(radius:15,backgroundColor:Colors.black87,
              child:Text(second?'B':'A',style:const TextStyle(color:accent)))),
          ]);
          return Semantics(button:true,label:back?'B':'A',onTap:turn,
            child:_desktopProofControl(GestureDetector(behavior:HitTestBehavior.opaque,onTap:turn,
              child:TweenAnimationBuilder<double>(key:ValueKey(presentation),
                tween:Tween<double>(begin:0,end:back?1:0),
                duration:motion?const Duration(milliseconds:360):Duration.zero,
                curve:Curves.easeInOutCubic,builder:(_,t,__){
                  final second=t>=.5;
                  if(presentation==1){
                    final angle=(second?t-1:t)*math.pi;
                    return Transform(alignment:Alignment.center,
                      transform:Matrix4.identity()..setEntry(3,2,-.48/math.max(1.0,size.width))
                        ..rotateY(angle),child:printFace(second));
                  }
                  Widget card(bool b){
                    final d=b?1-t:t,side=b?1.0:-1.0;
                    return Transform.translate(offset:Offset(side*size.width*(.14*d+.16*math.sin(t*math.pi)),0),
                      child:Transform.scale(scale:.78-.19*d,child:Transform(alignment:Alignment.center,
                        transform:Matrix4.identity()..setEntry(3,2,-.55/math.max(1.0,size.width))
                          ..rotateY(-side*.48*d)..rotateZ(side*.08*d),
                        child:DecoratedBox(decoration:const BoxDecoration(color:Colors.white,
                          boxShadow:[BoxShadow(color:Colors.black45,blurRadius:13,offset:Offset(0,6))]),
                          child:Padding(padding:const EdgeInsets.all(4),child:printFace(b))))));
                  }
                  return Stack(fit:StackFit.expand,children:[card(!second),card(second)]);
                })),label:'Flip print',flip:turn));
        }
        return ClipRect(child:Stack(fit:StackFit.expand,children:[
          GestureDetector(behavior:HitTestBehavior.opaque,
            onDoubleTapDown:(d)=>tap=normalized(d.localPosition),onDoubleTap:pixelZoom,
            onScaleStart:(s){stopReset();start=zoom;anchor=(normalized(s.localFocalPoint)-pan)/zoom;},
            onScaleUpdate:(s)=>setState((){
              zoom=(start*s.scale).clamp(1,10).toDouble();
              pan=bounded(normalized(s.localFocalPoint)-anchor*zoom,zoom);
            }),
            child:Stack(fit:StackFit.expand,children:[
              view(widget.b!,size),ClipPath(clipper:_Split(split,horizontal:horizontal),child:view(widget.a!,size)),
            ])),
          for(final side in ['A','B'])Positioned(top:horizontal&&side=='B'?null:8,bottom:horizontal&&side=='B'?8:null,
            left:side=='A'||horizontal?8:null,right:side=='B'&&!horizontal?8:null,
            child:IgnorePointer(child:CircleAvatar(radius:15,backgroundColor:Colors.black87,
              child:Text(side,style:const TextStyle(color:accent,fontWeight:FontWeight.bold))))),
          Positioned(left:horizontal?0:split*box.maxWidth-24,right:horizontal?0:null,
            top:horizontal?split*box.maxHeight-24:0,bottom:horizontal?null:0,
            width:horizontal?null:48,height:horizontal?48:null,
            child:_desktopProofControl(GestureDetector(behavior:HitTestBehavior.opaque,
              onVerticalDragStart:horizontal?(_)=>stopReset():null,
              onHorizontalDragStart:horizontal?null:(_)=>stopReset(),
              onVerticalDragUpdate:!horizontal?null:(s)=>setState((){
                split=(split+s.delta.dy/box.maxHeight).clamp(.02,.98);}),
              onHorizontalDragUpdate:horizontal?null:(s)=>setState((){
                split=(split+s.delta.dx/box.maxWidth).clamp(.02,.98);}),
              child:Stack(alignment:Alignment.center,children:[
                Container(width:horizontal?null:2,height:horizontal?2:null,color:Colors.white),
                CircleAvatar(radius:17,backgroundColor:accent,child:_StudioIcon(horizontal?Icons.swap_vert:Icons.swap_horiz,color:Colors.black)),
              ])),label:'Split view',vertical:horizontal,position:split,move:(step){
                stopReset();setState(()=>split=(split+step).clamp(.02,.98));
              })),
        ]));
      })))),
      // Keep the artwork visible when large text or split-screen makes the
      // controls taller than the viewport. Scroll the controls independently
      // and start at the actions, so the user can always finish the comparison.
      ConstrainedBox(constraints:BoxConstraints(maxHeight:box.maxHeight*(widget.header==null ? .65 : .45)),
        child:Scrollbar(controller:controlsScroll,child:SingleChildScrollView(controller:controlsScroll,reverse:true,child:Column(mainAxisSize:MainAxisSize.min,children:[
          Padding(padding:const EdgeInsets.symmetric(vertical:8),
            child:Text(presentation==4?tr('Side by side'):presentation!=0?'Tap to switch between A and B':tr('Drag to compare · Pinch to zoom · Double-tap for 1:1'),textAlign:TextAlign.center,style:TextStyle(color:_secondaryText))),
          if(widget.details!=null)widget.details!,
          Padding(padding:const EdgeInsets.fromLTRB(12,0,12,8),child:IndexedStack(
            alignment:Alignment.center,index:ready?0:1,children:[
              ExcludeFocus(excluding:!ready,child:ExcludeSemantics(excluding:!ready,child:Row(children:[
            for(int i=0;i<2;i++)Expanded(child:Padding(padding:const EdgeInsets.all(4),child:Column(children:[
              if(widget.showLabels)...[caption(i==0?widget.first:widget.second),
              const SizedBox(height:6)],
              SizedBox(width:double.infinity,child:FilledButton.tonal(
                onPressed:!ready||!widget.selectionEnabled?null:()=>onSelect!=null?onSelect(i):Navigator.pop(context,i),child:Text(tr(i==0?'Use A':'Use B')))),
            ]))),
          ]))),
          // Reserve the measured action footprint, without presenting
          // an unverified Use A/B action to touch, keyboard or semantics.
          if(!ready)Center(heightFactor:1,child:widget.onRetry!=null?
            TextButton.icon(onPressed:widget.onRetry,icon:const _StudioIcon(Icons.refresh),
              label:Text(tr('Retry preview'),textAlign:TextAlign.center)):
            Semantics(liveRegion:true,child:Text(tr('Wait for the preview'),
              textAlign:TextAlign.center,style:TextStyle(color:_secondaryText)))),
          ])),
          if(widget.allowSwap)TextButton.icon(onPressed:()=>Navigator.pop(context,2),icon:const _StudioIcon(Icons.swap_horiz),
            label:Text(tr('Swap and edit A'))),
      ])))),
    ])))),{
      if(ready)'Reset zoom':resetInspection,
      if(ready&&presentation==0)'Flip print':(){stopReset();setState((){presentation=1;back=false;});},
      if(ready&&presentation!=0)'Split view':(){stopReset();setState(()=>presentation=0);},
      if(ready&&widget.desktopSideBySide&&presentation!=4)'Side by side':(){
        stopReset();setState(()=>presentation=4);
      },
    });
  }
}

typedef _MixerRevision=({int generation,_Edit settings});

class _Mixer extends StatefulWidget{
  final Map<String,num> initial;
  final int generation;
  final _MixerRevision? Function() current;
  final bool lightweight;
  const _Mixer(this.initial,this.generation,this.current,{required this.lightweight});
  @override State<_Mixer> createState()=>_MixerState();
}

class _MixerState extends State<_Mixer>{
  static const labels=_MixerSwatches.labels;
  late final Map<String,num> edit={...widget.initial};
  late int editorGeneration=widget.generation;
  // Keep the proof recipe isolated, but only return controls the user edited.
  final touched=<String>{};
  final scroll=ScrollController();
  int band=0,revision=0,selectionRevision=0;
  bool warn=false,failed=false,loading=true;
  Timer? timer;
  Uint8List? image;
  @override void initState(){super.initState();refresh();}
  @override void dispose(){
    scroll.dispose();timer?.cancel();
    // The route has already closed; a cleanup error must not escape disposal.
    bridge.invokeMethod<void>('closeOptions').catchError((_){});super.dispose();
  }
  void refresh(){
    timer?.cancel();
    final id=++revision;
    loading=true;failed=false;
    timer=Timer(const Duration(milliseconds:95),()async{
      Uint8List? next;
      try{
        next=await bridge.invokeMethod<Uint8List>('optionPreview',
          {...edit,'previewWidth':600,'gamutWarning':warn,'previewChannel':'mixer'});
      }on PlatformException{next=null;}
      if(!mounted||revision!=id)return;
      final valid=next?.isNotEmpty==true;
      setState((){loading=false;failed=!valid;image=valid?next:null;});
    });
  }
  void revealBand(int next){
    if(!scroll.hasClients||!scroll.position.hasContentDimensions)return;
    final position=scroll.position;
    const width=_MixerSwatches.extent;
    final start=next*width;
    var target=position.pixels;
    // ListView's logical coordinates increase with the hue index in either
    // text direction. Leave already visible bands where the user sees them.
    if(position.viewportDimension<width||start<target)target=start;
    else if(start+width>target+position.viewportDimension)
      target=start+width-position.viewportDimension;
    target=target.clamp(position.minScrollExtent,position.maxScrollExtent).toDouble();
    if((target-position.pixels).abs()<=.01){
      // A later selection can interrupt a previous reveal without allowing
      // the old scroll animation to carry the newly selected swatch away.
      if(position.isScrollingNotifier.value)scroll.jumpTo(target);
      return;
    }
    final duration=_visualMotionConserve(context,widget.lightweight)?Duration.zero:_motion(context,_Motion.normal);
    if(duration==Duration.zero)scroll.jumpTo(target);
    else unawaited(scroll.animateTo(target,duration:duration,curve:_Motion.settle));
  }
  void selectBand(int next){
    selectionRevision++;
    setState(()=>band=next);
    revealBand(next);
  }
  Future<void> sample(Offset pos,Size size)async{
    if(image==null||loading||failed)return;
    final current=widget.current();
    if(current==null){notice(context,tr('Wait for the preview'));return;}
    // The native sampler reads the approved editor crop. If Auto completed
    // behind Mixer, the visible proof may depict the old crop or colours.
    // Rebase only on a sampling request, preserving deliberate mixer edits.
    if(current.generation!=editorGeneration){
      final next={...current.settings,for(final key in touched)key:edit[key]!};
      setState((){
        edit..clear()..addAll(next);
        editorGeneration=current.generation;
        selectionRevision++;
        refresh();
      });
      notice(context,tr('The photo changed. Choose an option again.'));
      return;
    }
    final ticket=++selectionRevision,proofRevision=revision,sampleGeneration=editorGeneration;
    bool valid()=>mounted&&ticket==selectionRevision&&proofRevision==revision&&
      widget.current()?.generation==sampleGeneration;
    try{
      final result=await bridge.invokeMethod<int>('sampleHue',{
        'x':(1200*pos.dx/size.width).floor(),'y':(1600*pos.dy/size.height).floor()});
      if(!valid())return;
      if(result==null||result<0||result>=labels.length){notice(context,'Tap an area with more colour');return;}
      setState(()=>band=result);
      revealBand(result);
    }catch(e){if(valid())notice(context,e);}
  }
  Widget slider(int axis){
    final key='mix${band*3+axis}';
    return _MixerAxis(axis:axis,value:(edit[key]??0).toDouble(),
      onChanged:(v)=>setState((){edit[key]=v.round();touched.add(key);refresh();}));
  }
  Widget bandControls()=>_MixerBandControls(band:band,warn:warn,
    onReset:()=>setState((){
      for(int k=0;k<3;k++){
        final key='mix${3*band+k}';edit[key]=0;touched.add(key);
      }
      refresh();
    }),onWarning:(v)=>setState((){warn=v;refresh();}));
  void apply(){
    // A slider can schedule a new preview before the button rebuilds.
    // Only commit a recipe whose latest proof succeeded, including rapid taps.
    if(loading||failed||image==null)return;
    Navigator.pop(context,{for(final key in touched)key:edit[key]!});
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,
      centerTitle:_desktop?false:null,title:Text(tr('Mixer')),actions:[
      TextButton(onPressed:loading||failed||image==null?null:apply,child:Text(tr('Apply')))]),
    body:SafeArea(child:LayoutBuilder(builder:(context,viewport){
      final theme=Theme.of(context);
      final artwork=Expanded(child:Center(child:AspectRatio(aspectRatio:.75,child:LayoutBuilder(builder:(_,box)=>
        GestureDetector(onTapUp:(s)=>sample(s.localPosition,box.biggest),
          child:failed?TextButton(onPressed:()=>setState(refresh),child:Text(tr('Retry preview'))):
            image==null?const Center(child:CircularProgressIndicator()):
              Image.memory(image!,fit:BoxFit.fill,gaplessPlayback:true))))));
      final progress=SizedBox(height:3,child:loading?const LinearProgressIndicator():null);
      final controls=SingleChildScrollView(
        key:_desktop?const ValueKey('windows-mixer-controls'):null,primary:_desktop?false:null,
        padding:_desktop?_WinSpace.panelInsets:const EdgeInsets.fromLTRB(14,4,14,8),
        child:Column(crossAxisAlignment:_desktop?CrossAxisAlignment.stretch:CrossAxisAlignment.center,children:[
          Text(tr(warn?'Pink stripes show estimated out-of-gamut colours':'Tap the photo to select a colour'),
            textAlign:_desktop?TextAlign.start:TextAlign.center,
            style:_desktop?theme.textTheme.bodySmall?.copyWith(
              color:highContrast?theme.colorScheme.onSurface:theme.colorScheme.onSurfaceVariant):
              TextStyle(fontSize:13,color:_secondaryText)),
          if(_desktop)const SizedBox(height:_WinSpace.related),
          _MixerSwatches(selected:band,controller:scroll,onSelected:selectBand),
          bandControls(),
          if(_desktop)...[
            const Divider(height:1),
            const SizedBox(height:_WinSpace.panel),
            Text(tr('Adjustments'),style:theme.textTheme.titleSmall),
            const SizedBox(height:_WinSpace.related),
          ],
          for(int k=0;k<3;k++)...[
            if(_desktop&&k>0)const SizedBox(height:_WinSpace.related),
            slider(k),
          ],
        ]));
      if(_desktop&&viewport.maxWidth>=720)return Row(children:[
        artwork,
        SizedBox(key:const ValueKey('windows-mixer-dock'),width:math.min(360.0,viewport.maxWidth*.46),
          child:DecoratedBox(decoration:BoxDecoration(color:theme.colorScheme.surface,
            border:BorderDirectional(start:BorderSide(color:theme.colorScheme.outlineVariant))),
            child:Column(children:[progress,Expanded(child:controls)]))),
      ]);
      return Column(children:[
        artwork,progress,
        ConstrainedBox(constraints:BoxConstraints(maxHeight:_desktop?viewport.maxHeight*.55:MediaQuery.sizeOf(context).height*.49),
          child:controls),
      ]);
    })));
}

// Share the actual hue rail with the inactive Help example. Its fixed item
// extent is also the logical coordinate system for minimal reveal scrolling.
class _MixerSwatches extends StatelessWidget{
  static const labels=['Red','Orange','Yellow','Green','Cyan','Blue','Purple','Magenta','Skin'];
  static const colors=[0xffff5559,0xffff963c,0xffffdd55,0xff62cc74,0xff54ddd9,0xff507bff,0xffa374ff,0xfff454ad,0xffe8aa83];
  static const extent=56.0;
  final int selected;
  final ScrollController? controller;
  final ValueChanged<int> onSelected;
  const _MixerSwatches({required this.selected,this.controller,required this.onSelected});
  @override Widget build(BuildContext context)=>SizedBox(height:54,child:ListView.builder(
    controller:controller,primary:false,padding:EdgeInsets.zero,scrollDirection:Axis.horizontal,
    itemExtent:extent,itemCount:labels.length,itemBuilder:(_,i)=>Semantics(selected:i==selected,
      child:IconButton(tooltip:tr(labels[i]),onPressed:()=>onSelected(i),
        icon:CircleAvatar(radius:17,backgroundColor:Color(colors[i]),
          child:i==selected?const _StudioIcon(Icons.check,color:Colors.black):null)))));
}

// These controls are also pictured in the read-only Help example. Keep the
// existing responsive layout and the signed numeric ranges unchanged.
double _mixerLabelWidth(BuildContext context,String text,{TextStyle? style}){
  final painter=TextPainter(text:TextSpan(text:text,
    style:DefaultTextStyle.of(context).style.merge(style)),
    textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context),
    maxLines:1)..layout();
  final width=painter.width;painter.dispose();return width;
}
class _MixerAxis extends StatelessWidget{
  final int axis;
  final double value;
  final ValueChanged<double> onChanged;
  const _MixerAxis({required this.axis,required this.value,required this.onChanged});
  @override Widget build(BuildContext context){
    final name=tr(['Hue','Saturation','Luminance'][axis]);
    final limit=axis==0?60.0:100.0;
    return LayoutBuilder(builder:(_,box){
      final labelWidth=math.max(94.0,_mixerLabelWidth(context,name));
      // Reserve the largest displayed signed number, so dragging cannot
      // switch layout when crossing into another digit or negative value.
      final numberWidth=math.max(40.0,_mixerLabelWidth(context,axis==0?'-60°':'-100'));
      final compact=labelWidth+numberWidth+120>box.maxWidth;
      final label=Text(name);
      final number=Text("${value.round()}${axis==0?'°':''}",textAlign:TextAlign.end);
      if(_desktop){
        final control=Listener(onPointerSignal:(event){
          if(event is PointerScrollEvent)GestureBinding.instance.pointerSignalResolver.register(event,(_){
            final step=HardwareKeyboard.instance.isShiftPressed?10:1;
            onChanged((value-step*event.scrollDelta.dy.sign).clamp(-limit,limit).toDouble());
          });
        },child:Slider(value:value,min:-limit,max:limit,label:name,semanticFormatterCallback:(v)=>'$name ${v.round()}',onChanged:onChanged));
        final field=TextFormField(key:ValueKey((axis,value)),initialValue:value.round().toString(),
          textDirection:TextDirection.ltr,textAlign:TextAlign.end,
          style:Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontFeatures:const [ui.FontFeature.tabularFigures()]),
          textInputAction:TextInputAction.done,
          decoration:InputDecoration(labelText:name,isDense:true),onFieldSubmitted:(s){
            final v=int.tryParse(s);
            if(v!=null)onChanged(v.clamp(-limit,limit).toDouble());
          });
        final stack=box.maxWidth<280||MediaQuery.textScalerOf(context).scale(16)>20.8;
        return stack?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          field,control,
        ]):Row(children:[
          Expanded(child:control),const SizedBox(width:_WinSpace.related),
          SizedBox(width:112,child:field),
        ]);
      }
      // The Android slider is the accessible adjustment, not a separate
      // unlabelled number between two text nodes. Announce the translated
      // axis and its current/next values without changing the visual thumb,
      // callback, range or the desktop control above.
      final control=MergeSemantics(key:ValueKey('android-mixer-axis-$axis'),
        child:Semantics(label:name,child:Slider(value:value,min:-limit,max:limit,
          label:value.round().toString(),
          semanticFormatterCallback:(v)=>"${v.round()}${axis==0?'°':''}",
          onChanged:onChanged)));
      final axisLabel=ExcludeSemantics(child:label);
      final axisNumber=ExcludeSemantics(child:number);
      return compact?Column(children:[
        Row(children:[Expanded(child:axisLabel),axisNumber]),control,
      ]):ConstrainedBox(constraints:const BoxConstraints(minHeight:44),child:Row(children:[
        SizedBox(width:labelWidth,child:axisLabel),Expanded(child:control),
        SizedBox(width:numberWidth,child:axisNumber),
      ]));
    });
  }
}
class _MixerBandControls extends StatelessWidget{
  final int band;
  final bool warn;
  final VoidCallback onReset;
  final ValueChanged<bool> onWarning;
  const _MixerBandControls({required this.band,required this.warn,required this.onReset,required this.onWarning});
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(_,box){
    final gamut=tr('Gamut'),bold=const TextStyle(fontWeight:FontWeight.bold);
    final labels=_MixerSwatches.labels;
    final bandWidth=labels.map((label)=>_mixerLabelWidth(context,tr(label),style:bold)).reduce(math.max);
    final compact=bandWidth+48+_mixerLabelWidth(context,gamut)+64>box.maxWidth;
    final name=Text(tr(labels[band]),style:bold);
    final reset=IconButton(tooltip:tr('Reset colour'),icon:const _StudioIcon(Icons.restart_alt),onPressed:onReset);
    final switchControl=Switch(value:warn,onChanged:onWarning);
    // Keep the Android TalkBack label on the switch itself in both layouts.
    final flag=_desktop?switchControl:MergeSemantics(key:const ValueKey('android-mixer-gamut'),
      child:Semantics(label:gamut,child:switchControl));
    final gamutLabel=_desktop?Text(gamut):ExcludeSemantics(child:Text(gamut));
    return compact?Column(children:[
      Row(children:[Expanded(child:name),reset]),
      Row(children:[Expanded(child:gamutLabel),flag]),
    ]):Row(children:[Expanded(child:name),reset,gamutLabel,flag]);
  });
}

// Illustrative swatches only. No proof textures or render requests are needed.
class _InkStages extends StatelessWidget{
  final bool conserve;
  const _InkStages(this.conserve);
  @override Widget build(BuildContext context)=>SafeArea(child:SingleChildScrollView(
    padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[
      Text('How E Ink works',style:Theme.of(context).textTheme.titleLarge),
      TweenAnimationBuilder<double>(duration:conserve||highContrast?Duration.zero:_motion(context,600),
        tween:Tween<double>(begin:0,end:1),curve:_Motion.settle,
        builder:(_,t,__)=>CustomPaint(size:const Size(260,200),painter:_InkSwatches(t))),
      const Text('From top to bottom',style:TextStyle(fontWeight:FontWeight.bold)),
      const SizedBox(height:8),
      const Text('Colour mapping adjusts a gradient to the frame’s colour range. '
        'Dithering breaks it into individual ink dots. Viewed from a distance, the dots blend into shades.'),
      const SizedBox(height:8),
      const Text('Illustration using two of the six pigments.'),
    ])));
}

class _InkSwatches extends CustomPainter{
  final double spread;
  const _InkSwatches(this.spread);
  @override void paint(Canvas canvas,Size size){
    final paint=Paint();
    const blue=Color(0xff344b88),paper=Color(0xffede9d9);
    const rect=Rect.fromLTWH(-94,-41,188,82);
    for(int i=2;i>=0;i--){
      canvas.save();
      canvas.translate(size.width/2,size.height/2+(i-1)*58*spread);
      canvas.transform((Matrix4.identity()..setEntry(3,2,-.001)..rotateX(.97)..rotateZ(-.1)).storage);
      if(i==1){
        const order=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5];
        canvas.drawRect(rect,paint..shader=null..color=paper);
        paint.color=blue;
        for(int y=0;y<16;y++){
          for(int x=0;x<40;x++){
            if(order[(y%4)*4+x%4]>=16*x/40){
              canvas.drawRect(Rect.fromLTWH(-94+x*4.7,-41+y*5.125,4.7,5.125),paint);
            }
          }
        }
      }else{
        canvas.drawRect(rect,paint..shader=ui.Gradient.linear(rect.centerLeft,rect.centerRight,
          i==0?const [Color(0xff193fec),Colors.white]:const [blue,paper]));
      }
      canvas.restore();
    }
  }
  @override bool shouldRepaint(_InkSwatches old)=>spread!=old.spread;
}
