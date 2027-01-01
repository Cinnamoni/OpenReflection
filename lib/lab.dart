part of 'main.dart';

// The source crop and difference map share one fitted 3:4 viewport.
// Inspection is presentation-only: preserve its source point on resize.
class _ReportAccuracyMap extends StatefulWidget{
  final Uint8List accuracy;
  final Uint8List? crop;
  final double opacity;
  const _ReportAccuracyMap(this.accuracy,{required this.crop,required this.opacity});
  @override State<_ReportAccuracyMap> createState()=>_ReportAccuracyMapState();
}
class _ReportAccuracyMapState extends State<_ReportAccuracyMap>{
  final transform=TransformationController();
  Size? viewportSize;
  Rect fitted(Size size){
    final width=math.min(size.width,size.height*.75);
    return Rect.fromCenter(center:size.center(Offset.zero),width:width,height:width/.75);
  }
  void resize(Size size){
    final previous=viewportSize;
    viewportSize=size;
    if(previous==null||previous==size||previous.isEmpty||size.isEmpty)return;
    final scale=transform.value.getMaxScaleOnAxis();
    if(scale<=1){transform.value=Matrix4.identity();return;}
    final old=fitted(previous),next=fitted(size);
    final focus=transform.toScene(previous.center(Offset.zero));
    final normalized=Offset((focus.dx-old.left)/old.width,(focus.dy-old.top)/old.height);
    final target=next.topLeft+Offset(normalized.dx*next.width,normalized.dy*next.height);
    final shift=size.center(Offset.zero)-target*scale;
    transform.value=Matrix4.identity()
      ..translate(shift.dx.clamp(size.width*(1-scale),0.0),
          shift.dy.clamp(size.height*(1-scale),0.0))
      ..scale(scale);
  }
  @override void dispose(){transform.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(_,box){
    final size=box.biggest;
    resize(size);
    // Drop an old gesture's inertia when its logical viewport changes.
    return InteractiveViewer(key:ValueKey(size),transformationController:transform,maxScale:8,
      child:Stack(fit:StackFit.expand,children:[
        if(widget.crop!=null)Image.memory(widget.crop!,fit:BoxFit.contain),
        Opacity(opacity:widget.opacity,child:Image.memory(widget.accuracy,
          fit:BoxFit.contain,filterQuality:FilterQuality.none)),
      ]));
  });
}

// Compare the actual ink without a moving shimmer or a flash of the page
// behind it. The native reply may precede the first paintable PNG frame.
class _LabWaiting extends StatelessWidget{
  const _LabWaiting();
  @override Widget build(BuildContext context)=>ColoredBox(
    color:highContrast?surface:Color.lerp(_interactive,_lilacWash,.5)!,
    child:Center(child:_StudioIcon(Icons.hourglass_empty_rounded,color:_primaryText)));
}

// Keep the panel letter readable over either light or dark artwork. In Help
// this same chrome labels the illustrated four-way comparison.
class _LabPanelChrome extends StatelessWidget{
  final int panel;
  final bool selected;
  final Widget child;
  final String? label;
  const _LabPanelChrome({required this.panel,required this.selected,required this.child,this.label});
  @override Widget build(BuildContext context)=>ClipRect(child:Stack(fit:StackFit.expand,children:[
    child,
    IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(
      border:Border.all(color:selected?_accentInk:highContrast?_primaryText:_hairline,
        width:selected?3:highContrast?2:1)))),
    Positioned(left:5,top:5,child:IgnorePointer(child:ExcludeSemantics(child:Container(
      width:28,height:28,padding:const EdgeInsets.all(4),
      decoration:BoxDecoration(shape:BoxShape.circle,
        color:selected?_accentInk:highContrast?Colors.black:const Color(0xb8000000),
        border:Border.all(color:selected?_onAccent.withAlpha(70):
          Colors.white.withAlpha(highContrast?255:72),width:highContrast?2:1)),
      child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Text('ABCD'[panel],
        style:TextStyle(color:selected?_onAccent:Colors.white,fontWeight:FontWeight.w600)))))))),
    if(label!=null)Positioned(left:4,right:4,bottom:4,child:IgnorePointer(child:ExcludeSemantics(
      child:DecoratedBox(decoration:BoxDecoration(color:const Color(0xdb000000),
        borderRadius:BorderRadius.circular(4)),
        child:Padding(padding:const EdgeInsets.symmetric(horizontal:6,vertical:4),
          child:Text(label!,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,
            style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600))))))),
  ]));
}

// Available IDs come from the live catalogue, not hard-coded renderer indices.
// PC-98 overrides the chosen dither, so ask the user to turn it off first.
List<int> desktopDitherComparisonIds(Map catalog,Map<String,num> edit){
  if(edit['PC-98']==1)return [];
  final profile=edit['Profile']?.toInt(),profiles=catalog['Profile'];
  if(profiles is! List||profile==null||profile<0||profile>=profiles.length)return [];
  final names=catalog[profiles[profile]=='Manga'?'Mono':'Dither'];
  if(names is! List)return [];
  final ids=catalogOptionIds('Dither',names).where((id)=>names[id] is String).toList();
  final preferred=<int>{
    if(edit['Dither']!=null)edit['Dither']!.toInt(),
    for(final name in ['Official','Adaptive','No Dithering','Adaptive ordered'])names.indexOf(name),
    ...ids,
  };
  return preferred.where(ids.contains).toList();
}

List<int> desktopColourComparisonIds(Map catalog,Map<String,num> edit){
  final names=catalog['Color'];
  if(names is! List)return [];
  final ids=catalogOptionIds('Color',names,catalog:catalog);
  return <int>{if(edit['Color']!=null)edit['Color']!.toInt(),...ids}.where(ids.contains).toList();
}

class _Lab extends StatefulWidget{
  final _Edit base;
  final Map catalog;
  final bool conserveMotion,ditherOnly,colourOnly;
  bool get fixedOnly=>ditherOnly||colourOnly;
  String get comparisonKey=>colourOnly?'Color':'Dither';
  String get comparisonId=>colourOnly?'colour':'dither';
  final bool Function(Uint8List?)? validateProof;
  const _Lab(this.base,this.catalog,{this.conserveMotion=false,this.ditherOnly=false,this.colourOnly=false,this.validateProof});
  @override State<_Lab> createState()=>_LabState();
}
class _LabState extends State<_Lab> with SingleTickerProviderStateMixin{
  final images=List<Uint8List?>.filled(4,null);
  final configs=<_Edit>[];
  final tickets=List<int>.filled(4,0);
  final pending=List<bool>.filled(4,false);
  final failed=List<bool>.filled(4,false);
  final decoded=List<bool>.filled(4,false);
  int active=0;
  bool makingSheet=false;
  bool singleRow=false;
  double zoom=1,start=1;
  Offset pan=Offset.zero,anchor=Offset.zero;
  double resetFromZoom=1;
  Offset resetFromPan=Offset.zero;
  late final AnimationController resetMotion=AnimationController(vsync:this,
    duration:const Duration(milliseconds:_Motion.normal))..addListener((){
      final value=_Motion.settle.transform(resetMotion.value);
      setState((){
        zoom=1+(resetFromZoom-1)*(1-value);
        pan=resetFromPan*(1-value);
      });
    });
  bool get animate=>!_visualMotionConserve(context,widget.conserveMotion)&&_decorativeMotionEnabled(context);
  void stopReset(){if(resetMotion.isAnimating)resetMotion.stop();}
  void resetZoom(){
    stopReset();
    if(!animate||zoom==1){setState((){zoom=1;pan=Offset.zero;});return;}
    resetFromZoom=zoom;resetFromPan=pan;
    resetMotion.forward(from:0);
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(resetMotion.isAnimating&&!animate){stopReset();zoom=1;pan=Offset.zero;}
  }
  List options(String key,_Edit config)=>widget.catalog[key=='Dither'&&widget.catalog['Profile'][config['Profile']]=='Manga'?'Mono':key];
  List<int> ids(String key,_Edit config){
    final names=options(key,config);
    return catalogOptionIds(key,names,catalog:widget.catalog);
  }
  @override void initState(){
    super.initState();
    if(widget.fixedOnly){
      for(final method in (widget.colourOnly?desktopColourComparisonIds(widget.catalog,widget.base):desktopDitherComparisonIds(widget.catalog,widget.base)).take(4)){
        // All non-method settings stay exactly fixed. Lab uses raw ink
        // proofs (paper=0) consistently; the editor's display is untouched.
        configs.add({...widget.base,'paper':0,widget.comparisonKey:method});
        refresh(configs.length-1);
      }
      return;
    }
    for(final method in ['','Adaptive','No Dithering','Adaptive ordered']){
      final v={...widget.base,'paper':0};
      final id=options('Dither',v).indexOf(method);
      if(id>=0&&method.isNotEmpty){v['Dither']=id;v['PC-98']=0;}
      configs.add(v);refresh(configs.length-1);
    }
  }
  @override void dispose(){
    // Attempt both independent cleanups even if either native reply fails
    // after the route has closed; never retry against a newer editor.
    bridge.invokeMethod<void>('closeOptions').catchError((_){});
    bridge.invokeMethod<void>('clearLab').catchError((_){});resetMotion.dispose();super.dispose();
  }
  Future<void> refresh(int i)async{
    final id=++tickets[i];
    setState((){pending[i]=true;failed[i]=false;decoded[i]=false;images[i]=null;});
    Uint8List? bytes;
    try{
      bytes=await bridge.invokeMethod<Uint8List>('inkProof',{...configs[i],'labIndex':i});
    }catch(_){/* A failed current request exposes a retry on its own panel. */}
    if(!mounted||id!=tickets[i])return;
    setState((){
      pending[i]=false;failed[i]=bytes==null||bytes.isEmpty||
        widget.fixedOnly&&widget.validateProof?.call(bytes)!=true;
      images[i]=failed[i]?null:bytes;
    });
  }
  void selectPanel(int i){
    if(makingSheet)return;
    setState(()=>active=i);
    if(!pending[i]&&images[i]==null)refresh(i);
  }
  void applyPanel(int panel,int revision){
    // The toolbar may still have an enabled callback from the previous
    // frame. Only approve the panel and proof that the button represented.
    if(!mounted||ModalRoute.isCurrentOf(context)!=true||makingSheet||
        active!=panel||tickets[panel]!=revision||pending[panel]||
        failed[panel]||images[panel]==null||widget.fixedOnly&&!decoded[panel])return;
    Navigator.pop(context,{...configs[panel]});
  }
  Future<void> sheet()async{
    if(makingSheet||images.contains(null))return;
    // A reset already requested by the user defines the fitted sheet,
    // never a crop sampled in the middle of its presentation animation.
    final settling=resetMotion.isAnimating;
    stopReset();
    setState((){
      if(settling){zoom=1;pan=Offset.zero;}
      makingSheet=true;
    });
    bool current()=>mounted&&ModalRoute.isCurrentOf(context)==true;
    try{
      final x=(600-pan.dx*1200/zoom).round().clamp(300,900);
      final y=(800-pan.dy*1600/zoom).round().clamp(400,1200);
      final bytes=await bridge.invokeMethod<Uint8List>('labSheet',{'x':x,'y':y});
      // Back begins removing the route before State.dispose runs. Do not
      // reopen Review or report a stale failure over the editor during exit.
      if(!current())return;
      if(bytes==null||bytes.isEmpty){
        notice(context,tr('Preview unavailable'));
        return;
      }
      await openPage(context,Review(bytes,'A · B / C · D'),waitForExit:true);
    }catch(e){if(current())notice(context,e);}
    finally{if(mounted)setState(()=>makingSheet=false);}
  }
  String methodLabel(int panel){
    final config=configs[panel];
    final key=widget.comparisonKey;
    return recipeLabel(key,options(key,config)[config[key]!.toInt()],widget.catalog,config);
  }
  List<int> choices(String key,int panel){
    final list=ids(key,configs[panel]);
    if(!widget.fixedOnly)return list;
    final used={for(int i=0;i<configs.length;i++)if(i!=panel)configs[i][widget.comparisonKey]!.toInt()};
    return list.where((id)=>!used.contains(id)).toList();
  }
  // A candidate is usable only after its current PNG actually paints.
  // Decode errors become panel-specific retries instead of enabling Apply.
  void proofDecoded(int i,int ticket,bool ok){
    if(!widget.fixedOnly||!mounted||ticket!=tickets[i]||images[i]==null)return;
    if(ok&&decoded[i])return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||ticket!=tickets[i]||images[i]==null)return;
      if(ok&&!decoded[i])setState(()=>decoded[i]=true);
      if(!ok)setState((){images[i]=null;decoded[i]=false;failed[i]=true;});
    });
  }
  Widget picture(int i,BuildContext context){
    final ticket=tickets[i];
    return Image.memory(images[i]!,fit:BoxFit.fill,filterQuality:FilterQuality.none,
      excludeFromSemantics:true,
      errorBuilder:widget.fixedOnly?(ctx,error,stack){
        proofDecoded(i,ticket,false);return const _LabWaiting();
      }:null,
      frameBuilder:(ctx,child,frame,synchronous){
        if(frame==null)return const SizedBox.expand();
        proofDecoded(i,ticket,true);
        return ColoredBox(color:Theme.of(ctx).scaffoldBackgroundColor,child:child);
      });
  }
  @override Widget build(BuildContext context){
    final panel=active,revision=tickets[active];
    final config=configs[panel];
    final sheetLabel=tr(makingSheet?'Preparing…':'Test sheet');
    final useLabel=trFormat('Use {panel}',{'panel':"ABCD"[active]});
    final canMakeSheet=!makingSheet&&!images.contains(null);
    final canApply=!makingSheet&&images[active]!=null&&(!widget.fixedOnly||decoded[active]);
    final width=MediaQuery.sizeOf(context).width;
    final scale=MediaQuery.textScalerOf(context).scale(16)/16;
    // Reserve the navigation/title space at narrow widths and larger text.
    // Keep both actions accessible at full touch size, using their localized
    // labels as tooltips instead of overflowing or clipping the toolbar.
    final compact=width<340||width<440*scale&&scale>1.25||
      currentLanguage.locale.languageCode!='en'&&width<440;
    final across=_desktop&&singleRow;
    Widget selector(String key)=>DropdownButton<int>(key:widget.fixedOnly?ValueKey('windows-${widget.comparisonId}-choices'):
          _desktop?ValueKey('windows-lab-selector-$key'):null,
          isExpanded:true,value:choices(key,panel).contains(config[key])?config[key]!.toInt():null,
          hint:Text('${tr(key)} · ${recipeLabel(key,options(key,config)[config[key]!.toInt()],widget.catalog,config)}'),
          items:[for(final id in choices(key,panel))
            DropdownMenuItem<int>(value:id,child:Text('${tr(key)} · ${recipeLabel(key,options(key,config)[id],widget.catalog,config)}',overflow:TextOverflow.ellipsis))],
          onChanged:makingSheet?null:(index){
            if(index==null||makingSheet||!choices(key,active).contains(index))return;
            if(widget.fixedOnly&&index==configs[active][widget.comparisonKey])return;
            setState((){
              if(key=='Profile'){
                // Use the same preset resolver as the editor: scene recipes
                // and native full-profile/strength overrides must also appear
                // in Lab proofs and in the edits applied from Lab.
                final preset=profileEdit(index,widget.catalog,{...config,'PC-98':0});
                config..clear()..addAll(preset);
              }else{
                config[key]=index;
                // As in the live editor, changing only the colour table
                // must not switch the chosen pixel/dithering mode off.
                if(key=='Dither'&&!widget.fixedOnly)config['PC-98']=0;
              }
              images[active]=null;
            });
            refresh(active);
          });
    Widget desktopControls()=>Column(mainAxisSize:MainAxisSize.min,children:[
      const Divider(height:1),
      ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(context).height*.38),
        child:SingleChildScrollView(key:const ValueKey('windows-lab-controls'),primary:false,
          padding:_WinSpace.panelInsets,child:Center(child:ConstrainedBox(
            constraints:const BoxConstraints(maxWidth:1000),
            child:LayoutBuilder(builder:(ctx,box){
              final fields=[for(final key in ['Profile','Color','Dither'])selector(key)];
              // Use the desktop width to give artwork another two rows.
              // Reflow the same controls at large text sizes; in a short
              // window the controls scroll without covering the proof.
              final wide=box.maxWidth>=820*scale;
              return Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
                Text(tr('A–D · Wheel to zoom · Drag to pan · Enter to apply'),textAlign:TextAlign.center,
                  style:Theme.of(ctx).textTheme.bodySmall),
                const SizedBox(height:_WinSpace.micro),
                if(wide)Row(children:[
                  for(int i=0;i<fields.length;i++)...[
                    if(i>0)const SizedBox(width:_WinSpace.related),
                    Expanded(child:fields[i]),
                  ],
                ]) else ...[
                  for(int i=0;i<fields.length;i++)...[
                    if(i>0)const SizedBox(height:_WinSpace.micro),
                    fields[i],
                  ],
                ],
              ]);
            }))))),
    ]);
    return _toolKeys(Scaffold(appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr(widget.colourOnly?'Compare colour tables':widget.ditherOnly?'Compare dithering methods':'Lab')),actions:[
      if(_desktop)IconButton(tooltip:across?'2 × 2':'1 × 4',icon:Icon(across?Icons.grid_view:Icons.view_column),
        onPressed:()=>setState(()=>singleRow=!singleRow)),
      IconButton(tooltip:tr('Reset zoom'),onPressed:makingSheet?null:resetZoom,icon:const _StudioIcon(Icons.zoom_out_map)),
      if(compact)...[
        if(!widget.fixedOnly)IconButton(tooltip:sheetLabel,onPressed:canMakeSheet?sheet:null,
          icon:_StudioIcon(makingSheet?Icons.hourglass_top:Icons.grid_view_outlined)),
        IconButton(key:widget.fixedOnly?ValueKey('windows-${widget.comparisonId}-apply'):null,
          tooltip:useLabel,onPressed:canApply?()=>applyPanel(panel,revision):null,
          icon:const _StudioIcon(Icons.check)),
      ]else...[
        if(!widget.fixedOnly)TextButton(onPressed:canMakeSheet?sheet:null,child:Text(sheetLabel)),
        TextButton(key:widget.fixedOnly?ValueKey('windows-${widget.comparisonId}-apply'):null,
          onPressed:canApply?()=>applyPanel(panel,revision):null,child:Text(useLabel)),
      ],
    ]),body:SafeArea(child:AbsorbPointer(absorbing:makingSheet,child:Column(children:[
      Expanded(child:Center(child:AspectRatio(aspectRatio:across?3.0:.75,child:LayoutBuilder(builder:(_,box){
        final w=box.maxWidth/(across?4:2),h=box.maxHeight/(across?1:2);
        Offset norm(Offset p)=>Offset(p.dx/w-.5,p.dy/h-.5);
        return GridView.count(crossAxisCount:across?4:2,childAspectRatio:.75,physics:const NeverScrollableScrollPhysics(),
          padding:EdgeInsets.zero,children:[for(int i=0;i<configs.length;i++)Semantics(
            key:widget.fixedOnly?ValueKey('windows-${widget.comparisonId}-panel-$i'):null,
            container:true,explicitChildNodes:true,button:true,selected:active==i,
            label:widget.fixedOnly?'${"ABCD"[i]} · ${methodLabel(i)}':'ABCD'[i],
            enabled:!makingSheet,onTap:makingSheet?null:()=>selectPanel(i),
            child:Listener(onPointerDown:(_)=>stopReset(),onPointerSignal:_desktop?(event){
              if(event is! PointerScrollEvent||event.scrollDelta.dy==0)return;
              GestureBinding.instance.pointerSignalResolver.register(event,(_){
                stopReset();
                setState((){
                  final point=norm(event.localPosition);
                  final next=(zoom*(event.scrollDelta.dy<0?1.2:1/1.2)).clamp(1.0,20.0).toDouble();
                  final p=point-(point-pan)*(next/zoom),edge=(next-1)/2;
                  zoom=next;
                  pan=Offset(p.dx.clamp(-edge,edge),p.dy.clamp(-edge,edge));
                });
              });
            }:null,child:GestureDetector(excludeFromSemantics:true,
            behavior:widget.fixedOnly?HitTestBehavior.opaque:HitTestBehavior.deferToChild,
            onTap:()=>selectPanel(i),
            onDoubleTap:()=>setState((){
              // A high-density panel can already exceed the native proof
              // width. Keep the inspection target in the same range as
              // pinch, never shrinking the four fitted images.
              zoom=zoom==1?(1200/(w*MediaQuery.devicePixelRatioOf(context))).clamp(1.0,20.0).toDouble():1;
              pan=Offset.zero;
            }),
            onScaleStart:(s){stopReset();start=zoom;anchor=(norm(s.localFocalPoint)-pan)/zoom;},
            onScaleUpdate:(s)=>setState((){
              zoom=(start*s.scale).clamp(1,20).toDouble();
              final p=norm(s.localFocalPoint)-anchor*zoom,limit=(zoom-1)/2;
              pan=Offset(p.dx.clamp(-limit,limit),p.dy.clamp(-limit,limit));
            }),
            child:_LabPanelChrome(panel:i,selected:active==i,label:widget.fixedOnly?methodLabel(i):null,
              child:failed[i]?Center(child:IconButton(tooltip:tr('Retry preview'),
                onPressed:()=>selectPanel(i),icon:const _StudioIcon(Icons.refresh))):
                images[i]==null?const _LabWaiting():Stack(fit:StackFit.expand,children:[
                  const _LabWaiting(),
                  Transform.translate(offset:Offset(pan.dx*w,pan.dy*h),
                    child:Transform.scale(scale:zoom,child:picture(i,context))),
                ])))))
          ]);
      })))),
      if(widget.fixedOnly)Wrap(alignment:WrapAlignment.center,spacing:_desktop?_gap:6,runSpacing:_desktop?_gap:4,children:[
        for(int i=0;i<configs.length;i++)Tooltip(message:methodLabel(i),
          child:ChoiceChip(key:ValueKey('windows-select-${widget.comparisonId}-panel-$i'),
            label:Text('ABCD'[i]),selected:active==i,
            onSelected:makingSheet?null:(_)=>selectPanel(i))),
      ]),
      if(_desktop&&!widget.fixedOnly)desktopControls() else ...[
      Text(tr(_desktop?'A–D · Wheel to zoom · Drag to pan · Enter to apply':'Tap a panel to edit · Pinch or double-tap to inspect'),textAlign:TextAlign.center),
        for(final key in widget.fixedOnly?[widget.comparisonKey]:['Profile','Color','Dither'])
          Padding(padding:EdgeInsets.symmetric(horizontal:_desktop?_WinSpace.panel:14),child:selector(key)),
      ],
    ])))),{
      for(int i=0;i<4;i++)SingleActivator([LogicalKeyboardKey.keyA,LogicalKeyboardKey.keyB,
        LogicalKeyboardKey.keyC,LogicalKeyboardKey.keyD][i]):(){if(!makingSheet&&i<configs.length)selectPanel(i);},
      const SingleActivator(LogicalKeyboardKey.digit0,control:true):resetZoom,
      const SingleActivator(LogicalKeyboardKey.enter):(){if(canApply)applyPanel(panel,revision);},
    });
  }
}

extension _Inspection on _StudioState{
  bool get canCompareDither=>_desktop&&ready&&editing&&desktopCommandsAvailable&&!dragging&&
    desktopDitherComparisonIds(catalog,values).length>=2;
  Future<void> desktopCompareDither()async{
    if(!canCompareDither)return;
    final ticket=generation,id=project;
    final result=await openPage<_Edit>(context,_Lab({...values},catalog,conserveMotion:motionConserve,
      ditherOnly:true,validateProof:_comparisonPngIntact),waitForExit:true,conserveMotion:motionConserve);
    if(!mounted||!foreground||!editing||project!=id||result==null||ModalRoute.isCurrentOf(context)!=true)return;
    if(ticket!=generation){
      notice(context,tr('The photo changed. Choose an option again.'));return;
    }
    final method=result['Dither']?.toInt();
    if(method!=null&&desktopDitherComparisonIds(catalog,values).contains(method)&&method!=values['Dither'])
      change({'Dither':method});
  }
  bool get canCompareColour=>_desktop&&ready&&editing&&desktopCommandsAvailable&&!dragging&&
    values['PC-98']!=1&&(catalog['Profile'] as List)[values['Profile']!.toInt()]!='Manga'&&
    desktopColourComparisonIds(catalog,values).length>=2;
  Future<void> desktopCompareColour()async{
    if(!canCompareColour)return;
    final ticket=generation,id=project;
    final result=await openPage<_Edit>(context,_Lab({...values},catalog,conserveMotion:motionConserve,
      colourOnly:true,validateProof:_comparisonPngIntact),waitForExit:true,conserveMotion:motionConserve);
    if(!mounted||!foreground||!editing||project!=id||result==null||ModalRoute.isCurrentOf(context)!=true)return;
    if(ticket!=generation){
      notice(context,tr('The photo changed. Choose an option again.'));return;
    }
    final table=result['Color']?.toInt();
    if(table!=null&&desktopColourComparisonIds(catalog,values).contains(table)&&table!=values['Color'])
      change({'Color':table});
  }
  Future<void> laboratory()async{
    final ticket=generation,id=project;
    final result=await openPage<_Edit>(context,_Lab({...values},catalog,conserveMotion:motionConserve),waitForExit:true,conserveMotion:motionConserve,sideTransition:true);
    if(!mounted||!editing||project!=id||result==null||ModalRoute.isCurrentOf(context)!=true)return;
    // Lab panels are complete render recipes from the opening edit. Auto
    // may finish while Lab is open; applying an obsolete panel would
    // overwrite its result with settings the user did not see updated.
    if(ticket!=generation){
      notice(context,tr('The photo changed. Choose an option again.'));
      return;
    }
    change({...result,'paper':values['paper']!});
  }
  Future<void> report()async{
    if(!foreground||!ready||!editing||openingReport)return;
    final ticket=generation,id=project;
    bool valid()=>mounted&&foreground&&editing&&ready&&ticket==generation&&id==project&&ModalRoute.isCurrentOf(context)==true;
    setState(()=>openingReport=true);
    try{
      final data=await bridge.invokeMethod<Map>('renderReport');
      // Navigation and editing remain available while the native worker
      // generates diagnostics. Do not present a late report over a new tool
      // or after another app takes focus; a new foreground tap can retry.
      if(!valid())return;
      final image=data?['image'];
      if(data==null||image is! Uint8List||image.isEmpty){
        notice(context,tr('Preview unavailable'));return;
      }
      String percent(num n)=>'${(n/19200).toStringAsFixed(1)}%';
      final crop=data['crop'];
      double opacity=crop is Uint8List ? .7 : 1.0;
      const names=['Black','White','Yellow','Red','Blue','Green'];
      await _adaptiveTool<void>(context:context,showDragHandle:true,useSafeArea:true,isScrollControlled:true,
        sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
        builder:(ctx)=>SafeArea(child:SingleChildScrollView(
          padding:_desktop?_WinSpace.pageInsets:const EdgeInsets.all(20),child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            if(_desktop)Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
              Expanded(child:Text(tr('Rendering diagnostics'),style:Theme.of(ctx).textTheme.titleLarge)),
              const SizedBox(width:_WinSpace.related),
              IconButton(key:const ValueKey('windows-render-report-close'),tooltip:tr('Close'),
                onPressed:()=>Navigator.pop(ctx),icon:const _StudioIcon(Icons.close)),
            ])else Text(tr('Rendering diagnostics'),style:Theme.of(context).textTheme.titleLarge),
            if(data['accuracy'] is Uint8List&&data['bands'] is List)
              ExpansionTile(key:const ValueKey('colour-accuracy'),tilePadding:EdgeInsets.zero,
                title:Text(tr('Colour accuracy')),children:[
                  Text(tr('Estimated difference from the source, including your edits. Pinch to inspect.')),
                  StatefulBuilder(builder:(ctx,update)=>Column(children:[
                    SizedBox(height:300,child:_ReportAccuracyMap(data['accuracy'] as Uint8List,
                      crop:crop is Uint8List?crop:null,opacity:opacity)),
                    if(crop is Uint8List)Slider(value:opacity,label:'${(opacity*100).round()}%',
                      semanticFormatterCallback:(v)=>'${tr("Colour accuracy")} ${(v*100).round()}%',
                      onChanged:(v)=>update(()=>opacity=v)),
                  ])),
                  for(int i=0;i<4;i++)Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[
                    _StudioIcon(Icons.square,color:const [Color(0xff23855e),Color(0xffe9c43a),Color(0xffed832e),Color(0xffc42e46)][i]),
                    const SizedBox(width:8),
                    Expanded(child:Text(tr(['Close','Moderate','Large','Very large'][i]))),
                    Text('${(data["bands"][i]/1200).toStringAsFixed(1)}%'),
                  ])),
                  Text('OKLab · 4×4 · 0.04 / 0.08 / 0.16',style:Theme.of(context).textTheme.bodySmall),
                ]),
            Center(child:Image.memory(image,height:250,filterQuality:FilterQuality.none)),
            Text(trFormat('Source crop · Pink outside gamut {percent}',{'percent':percent(data['outside'])})),
            Text(trFormat('Blue near black {black} · Yellow near white {white}',{'black':percent(data['black']),'white':percent(data['white'])})),
            const Divider(),
            Text(trFormat('Neighbouring dots that differ · {percent}',{'percent':'${(100*data['changes']/3837200).toStringAsFixed(1)}%'})),
            Text(trFormat('Mean weighted OKLab error · {error} (4×4 patches)',{'error':data['error'].toStringAsFixed(3)})),
            const SizedBox(height:8),
            if(_desktop)_WindowsReportPigments(names:names,counts:List<num>.from(data['counts'] as List))
            else for(int i=0;i<6;i++)Row(children:[SizedBox(width:65,child:Text(tr(names[i]))),
              Expanded(child:LinearProgressIndicator(value:data['counts'][i]/1920000)),
              SizedBox(width:64,child:Text(percent(data['counts'][i]),textAlign:TextAlign.end))]),
            const Divider(),Text(finalTime),
          ]))));
    }catch(e){if(valid())error(e);}
    finally{if(mounted)setState(()=>openingReport=false);}
  }
}

/// Keep report labels and values aligned using their real localized metrics.
class _WindowsReportPigments extends StatelessWidget {
  final List<String> names;
  final List<num> counts;
  const _WindowsReportPigments({required this.names,required this.counts});
  String percent(int i)=>'${(counts[i]/19200).toStringAsFixed(1)}%';
  @override Widget build(BuildContext context){
    final theme=Theme.of(context).textTheme;
    final style=theme.bodyMedium!;
    final amounts=theme.labelMedium!.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()]);
    final direction=Directionality.of(context),scaler=MediaQuery.textScalerOf(context);
    double measure(Iterable<String> texts,TextStyle textStyle,TextDirection dir){
      final painter=TextPainter(textDirection:dir,textScaler:scaler,maxLines:1);
      double width=0;
      for(final text in texts){
        painter.text=TextSpan(text:text,style:textStyle);painter.layout();
        width=math.max(width,painter.width.ceilToDouble());
      }
      painter.dispose();return width;
    }
    final labelWidth=measure(names.map(tr),style,direction);
    final valueWidth=measure(List.generate(names.length,percent),amounts,TextDirection.ltr);
    return LayoutBuilder(builder:(ctx,box){
      final stacked=scaler.scale(16)>20.8||
        labelWidth+valueWidth+2*_WinSpace.related+100>box.maxWidth;
      return Column(key:const ValueKey('windows-report-pigments'),
        crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(tr('Pigment distribution'),style:theme.titleSmall),
        const SizedBox(height:_WinSpace.micro),
        for(int i=0;i<names.length;i++)Padding(key:ValueKey('windows-report-pigment-row-$i'),
          padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),child:Builder(builder:(_){
            final label=Text(tr(names[i]),key:ValueKey('windows-report-pigment-label-$i'),style:style);
            final value=Text(percent(i),key:ValueKey('windows-report-pigment-value-$i'),
              style:amounts,textAlign:TextAlign.end,textDirection:TextDirection.ltr);
            final bar=LinearProgressIndicator(key:ValueKey('windows-report-pigment-bar-$i'),
              value:counts[i]/1920000);
            return stacked?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,
                spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[label,value]),
              const SizedBox(height:_WinSpace.micro),bar,
            ]):Row(children:[
              SizedBox(width:labelWidth,child:label),const SizedBox(width:_WinSpace.related),
              Expanded(child:bar),const SizedBox(width:_WinSpace.related),
              SizedBox(width:valueWidth,child:value),
            ]);
          })),
      ]);
    });
  }
}

/// Sample the active native LUT grid without converting abstract ink
/// coordinates to display RGB or writing the renderer's current recipe.
class DesktopLutSlice {
  final List<int> targets;
  final bool coordinates,adaptive;
  const DesktopLutSlice(this.targets,this.coordinates,this.adaptive);
  static DesktopLutSlice decode(String? raw){
    final value=jsonDecode(raw??'null');
    if(value is! Map||value['coordinates'] is! bool||value['adaptive'] is! bool||
        value['targets'] is! List)throw const FormatException('Invalid LUT slice');
    final targets=value['targets'] as List;
    if(targets.length!=81||targets.any((v)=>v is! int||v<0||v>0xffffff))
      throw const FormatException('Invalid LUT targets');
    return DesktopLutSlice(List<int>.unmodifiable(targets),value['coordinates'],value['adaptive']);
  }
  static int input(int axis,int level,int cell){
    final c=List<int>.filled(3,0);
    c[axis]=level;c[(axis+1)%3]=((cell%9)*255+4)~/8;c[(axis+2)%3]=((cell~/9)*255+4)~/8;
    return c[0]<<16|c[1]<<8|c[2];
  }
  double? meanAbsoluteDifference(DesktopLutSlice other){
    if(coordinates||other.coordinates)return null;
    int difference=0;
    for(int i=0;i<targets.length;i++){
      for(final shift in [0,8,16]){
        difference+=(((targets[i]>>shift)&255)-((other.targets[i]>>shift)&255)).abs();
      }
    }
    return difference/(targets.length*3);
  }
}

class DesktopLutInspector extends StatefulWidget{
  final Map catalog;
  const DesktopLutInspector(this.catalog,{super.key});
  @override State<DesktopLutInspector> createState()=>_DesktopLutInspectorState();
}
class _DesktopLutInspectorState extends State<DesktopLutInspector>{
  late final ids=catalogOptionIds('Color',widget.catalog['Color'] as List,catalog:widget.catalog);
  late int a=ids.first,b=ids.last;
  int axis=2,level=128,cell=40,revision=0,sortColumn=0;
  bool ascending=true;
  bool busy=true,failed=false;
  DesktopLutSlice? left,right;
  @override void initState(){super.initState();refresh();}
  Future<void> refresh()async{
    final ticket=++revision;
    setState((){busy=true;failed=false;left=null;right=null;});
    final requestAxis=axis,requestLevel=level;
    Future<DesktopLutSlice> sample(int id)async=>DesktopLutSlice.decode(
      await bridge.invokeMethod<String>('desktopLutSlice',{'id':id,'axis':requestAxis,'level':requestLevel}));
    try{
      final pair=await Future.wait([sample(a),sample(b)]);
      if(mounted&&ticket==revision)setState((){left=pair[0];right=pair[1];busy=false;});
    }catch(_){if(mounted&&ticket==revision)setState((){failed=true;busy=false;});}
  }
  String hex(int c)=>'#${c.toRadixString(16).padLeft(6,'0').toUpperCase()}';
  String tuple(int c)=>'${c>>16&255}, ${c>>8&255}, ${c&255}';
  String name(int id)=>catalogDisplayName('Color',widget.catalog['Color'][id]);
  String gridKind(DesktopLutSlice? data,{required bool input})=>
    tr(input?'Input RGB':data?.coordinates==true?'Ink coordinates (false colour)':'RGB target');
  String gridHeading(int slot)=>switch(slot){
    0=>tr('Input RGB'),1=>'A · ${name(a)}',_=>'B · ${name(b)}',
  };
  TextStyle? get gridTitleStyle=>Theme.of(context).textTheme.titleSmall;
  TextStyle? get gridKindStyle=>Theme.of(context).textTheme.bodySmall?.copyWith(
    color:Theme.of(context).colorScheme.onSurfaceVariant);
  double gridTextHeight(BuildContext ctx,String label,TextStyle? style,double width){
    final painter=TextPainter(
      text:TextSpan(text:label,style:DefaultTextStyle.of(ctx).style.merge(style)),
      textDirection:Directionality.of(ctx),textScaler:MediaQuery.textScalerOf(ctx),
      locale:Localizations.maybeLocaleOf(ctx),textHeightBehavior:DefaultTextStyle.of(ctx).textHeightBehavior)
      ..layout(maxWidth:math.max(1.0,width));
    final height=painter.height.ceilToDouble();
    painter.dispose();
    return height;
  }
  Widget grid(DesktopLutSlice? data,{required bool input,int slot=0,double headingHeight=0,double kindHeight=0}){
    final title=gridKind(data,input:input);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(_desktop)...[
        ConstrainedBox(constraints:BoxConstraints(minHeight:headingHeight),
          child:Semantics(header:true,child:Text(gridHeading(slot),key:ValueKey('windows-lut-heading-$slot'),
            style:gridTitleStyle))),
        if(!input||kindHeight>0)...[
          const SizedBox(height:_WinSpace.micro),
          ConstrainedBox(constraints:BoxConstraints(minHeight:kindHeight),
            child:input?const SizedBox.shrink():Text(title,style:gridKindStyle)),
        ],
      ]else Text(title,style:Theme.of(context).textTheme.titleSmall),
      if(!_desktop&&data?.adaptive==true)Text(tr('Adaptive base grid · scene-dependent rendering may differ')),
      SizedBox(height:_desktop?_WinSpace.related:6),
      AspectRatio(aspectRatio:1,child:GridView.count(crossAxisCount:9,
        physics:const NeverScrollableScrollPhysics(),padding:EdgeInsets.zero,
        children:[for(int i=0;i<81;i++)Builder(builder:(_){
          final value=input?DesktopLutSlice.input(axis,level,i):data!.targets[i];
          return Semantics(selected:cell==i,button:true,label:tuple(value),
            child:Tooltip(message:tuple(value),child:InkWell(onTap:()=>setState(()=>cell=i),
              child:Container(decoration:BoxDecoration(color:Color(0xff000000|value),
                border:Border.all(color:cell==i?Colors.white:Colors.black26,width:cell==i?3:.5))))));
        })])),
      const SizedBox(height:8),
      SelectableText(input?hex(DesktopLutSlice.input(axis,level,cell)):
        data!.coordinates?tuple(data.targets[cell]):hex(data.targets[cell]),
        textDirection:_desktop?TextDirection.ltr:null,
        style:_desktop?Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontFeatures:const [ui.FontFeature.tabularFigures()]):null),
      if(_desktop&&data?.adaptive==true)...[
        const SizedBox(height:_WinSpace.micro),
        Text(tr('Adaptive base grid · scene-dependent rendering may differ'),
          style:Theme.of(context).textTheme.bodySmall),
      ],
    ]);
  }
  Widget picker(int selected,ValueChanged<int> onChange,String label)=>DropdownButtonFormField<int>(
    key:ValueKey('lut-picker-$label'),value:selected,isExpanded:true,
    decoration:InputDecoration(labelText:label),
    items:[for(final id in ids)DropdownMenuItem(value:id,child:Text(name(id),overflow:TextOverflow.ellipsis))],
    onChanged:(v){if(v!=null&&v!=selected){setState(()=>onChange(v));refresh();}});
  Widget axisChooser()=>Wrap(spacing:_desktop?_WinSpace.related:6,
    runSpacing:_desktop?_WinSpace.related:0,children:[
      for(int i=0;i<3;i++)ChoiceChip(label:Text(['R','G','B'][i]),
        selected:axis==i,onSelected:(_){if(axis!=i){setState(()=>axis=i);refresh();}}),
    ]);
  Widget levelChooser()=>DropdownButton<int>(key:const ValueKey('lut-slice-level'),value:level,
    items:[for(final v in <int>{0,32,64,96,128,160,192,224,255})DropdownMenuItem(value:v,child:Text('${['R','G','B'][axis]} = $v'))],
    onChanged:(v){if(v!=null&&v!=level){setState(()=>level=v);refresh();}});
  Widget desktopPanel(String id,Widget child)=>Container(
    key:ValueKey('windows-lut-$id'),
    padding:_WinSpace.panelInsets,
    decoration:BoxDecoration(color:Theme.of(context).colorScheme.surface,
      borderRadius:_desktopPanelRadius,
      border:Border.all(color:Theme.of(context).colorScheme.outline)),
    child:child);
  Widget desktopControls()=>desktopPanel('controls',LayoutBuilder(builder:(ctx,box){
    final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
    final first=picker(a,(v)=>a=v,'A'),second=picker(b,(v)=>b=v,'B');
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(box.maxWidth>=480*scale)Row(children:[
        Expanded(child:first),const SizedBox(width:_WinSpace.related),Expanded(child:second),
      ])else...[
        first,const SizedBox(height:_WinSpace.related),second,
      ],
      const SizedBox(height:_WinSpace.panel),
      Wrap(spacing:_WinSpace.group,runSpacing:_WinSpace.related,
        crossAxisAlignment:WrapCrossAlignment.center,children:[axisChooser(),levelChooser()]),
    ]);
  }));
  Widget comparisons()=>LayoutBuilder(builder:(ctx,box){
    if(_desktop){
      final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
      final across=box.maxWidth>=math.max(720,600*scale);
      // Keep all three swatch grids aligned even when a localized LUT name
      // or the false-colour explanation wraps. Stacked cards need no reserve.
      final width=(box.maxWidth-2*_WinSpace.related)/3-_WinSpace.panelInsets.horizontal-2;
      final headingHeight=across?List.generate(3,(slot)=>gridTextHeight(ctx,
        gridHeading(slot),gridTitleStyle,width)).reduce(math.max):0.0;
      final kindHeight=across?[gridKind(left,input:false),gridKind(right,input:false)]
        .map((label)=>gridTextHeight(ctx,label,gridKindStyle,width)).reduce(math.max):0.0;
      final data=<DesktopLutSlice?>[null,left,right];
      final panels=[for(int i=0;i<data.length;i++)desktopPanel('grid-$i',
        grid(data[i],input:i==0,slot:i,headingHeight:headingHeight,kindHeight:kindHeight))];
      if(across)return Row(
        crossAxisAlignment:CrossAxisAlignment.start,children:[
          for(int i=0;i<panels.length;i++)...[
            if(i>0)const SizedBox(width:_WinSpace.related),Expanded(child:panels[i]),
          ],
        ]);
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        for(final panel in panels)Padding(padding:const EdgeInsets.only(bottom:_WinSpace.related),
          child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),child:panel))),
      ]);
    }
    final cards=[grid(null,input:true),grid(left,input:false),grid(right,input:false)];
    if(box.maxWidth<570)return Column(children:[for(final card in cards)Padding(padding:const EdgeInsets.only(bottom:16),child:card)]);
    return Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      for(final card in cards)Expanded(child:Padding(padding:const EdgeInsets.all(8),child:card)),
    ]);
  });
  List<Widget> readings()=>[
    Text('${tr('Selected input')}: ${tuple(DesktopLutSlice.input(axis,level,cell))}'),
    Text('A · ${name(a)}: ${tuple(left!.targets[cell])}'),
    Text('B · ${name(b)}: ${tuple(right!.targets[cell])}'),
    if(left!.meanAbsoluteDifference(right!) case final double delta)
      Text('${tr('Mean absolute RGB channel difference on this slice')}: ${delta.toStringAsFixed(2)} / 255'),
  ];
  @override Widget build(BuildContext context)=>_toolKeys(Scaffold(
    appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,
      centerTitle:_desktop?false:null,title:Text(tr('LUT comparison and analysis'))),
    body:SafeArea(child:ListView(key:const ValueKey('lut-inspector-scroll'),padding:_desktop?_WinSpace.pageInsets:const EdgeInsets.all(16),children:[
      Text(tr('Explore a 9 × 9 input slice through the actual native colour tables. Targets are before dithering; false colours encode ink coordinates, not measured appearance.'),
        style:_desktop?Theme.of(context).textTheme.bodyMedium:null),
      const SizedBox(height:12),
      if(_desktop)...[
        desktopControls(),const SizedBox(height:_WinSpace.panel),
      ]else...[
        picker(a,(v)=>a=v,'A'),picker(b,(v)=>b=v,'B'),axisChooser(),levelChooser(),
      ],
      if(busy)const LinearProgressIndicator(),
      if(failed)TextButton(onPressed:refresh,child:Text(tr('Retry'))),
      if(left!=null&&right!=null)comparisons(),
      if(left!=null&&right!=null)...[
        if(_desktop)...[
          const SizedBox(height:_WinSpace.panel),
          desktopPanel('readings',Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            for(final reading in readings())Padding(padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),child:reading),
          ])),
        ]else...readings(),
        ExpansionTile(title:const Text('81 samples'),children:[Builder(builder:(_){
          final ids=List.generate(81,(i)=>i);
          int value(int i,int column)=>switch(column){
            0=>i,1=>DesktopLutSlice.input(axis,level,i),2=>left!.targets[i],_=>right!.targets[i],
          };
          ids.sort((a,b)=>value(a,sortColumn).compareTo(value(b,sortColumn))*(ascending?1:-1));
          return SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(
            sortColumnIndex:sortColumn,sortAscending:ascending,showCheckboxColumn:false,
            columns:[for(final label in ['#','Input','A','B'])DataColumn(label:Text(label),
              onSort:(i,up)=>setState((){sortColumn=i;ascending=up;}))],
            rows:[for(final id in ids)DataRow(selected:cell==id,onSelectChanged:(_)=>setState(()=>cell=id),
              cells:[DataCell(Text('${id+1}')),for(int j=1;j<4;j++)DataCell(Text(tuple(value(id,j))))])]));
        })]),
      ],
    ]))),_nudgeKeys((d)=>setState((){
      final x=(cell%9+d.dx.toInt()).clamp(0,8).toInt();
      final y=(cell~/9+d.dy.toInt()).clamp(0,8).toInt();
      cell=y*9+x;
    })));
}
