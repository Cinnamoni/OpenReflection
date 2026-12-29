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
  const _LabPanelChrome({required this.panel,required this.selected,required this.child});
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
  ]));
}

class _Lab extends StatefulWidget{
  final _Edit base;
  final Map catalog;
  final bool conserveMotion;
  const _Lab(this.base,this.catalog,{this.conserveMotion=false});
  @override State<_Lab> createState()=>_LabState();
}
class _LabState extends State<_Lab> with SingleTickerProviderStateMixin{
  final images=List<Uint8List?>.filled(4,null);
  final configs=<_Edit>[];
  final tickets=List<int>.filled(4,0);
  final pending=List<bool>.filled(4,false);
  final failed=List<bool>.filled(4,false);
  int active=0;
  bool makingSheet=false;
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
    return catalogOptionIds(key,names);
  }
  @override void initState(){
    super.initState();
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
    setState((){pending[i]=true;failed[i]=false;images[i]=null;});
    Uint8List? bytes;
    try{
      bytes=await bridge.invokeMethod<Uint8List>('inkProof',{...configs[i],'labIndex':i});
    }catch(_){/* A failed current request exposes a retry on its own panel. */}
    if(!mounted||id!=tickets[i])return;
    setState((){
      pending[i]=false;failed[i]=bytes==null||bytes.isEmpty;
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
        failed[panel]||images[panel]==null)return;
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
  @override Widget build(BuildContext context){
    final panel=active,revision=tickets[active];
    final config=configs[panel];
    final sheetLabel=tr(makingSheet?'Preparing…':'Test sheet');
    final useLabel=trFormat('Use {panel}',{'panel':"ABCD"[active]});
    final canMakeSheet=!makingSheet&&!images.contains(null);
    final canApply=!makingSheet&&images[active]!=null;
    final width=MediaQuery.sizeOf(context).width;
    final scale=MediaQuery.textScalerOf(context).scale(16)/16;
    // Reserve the navigation/title space at narrow widths and larger text.
    // Keep both actions accessible at full touch size, using their localized
    // labels as tooltips instead of overflowing or clipping the toolbar.
    final compact=width<340||width<440*scale&&scale>1.25||
      currentLanguage.code!='en'&&width<440;
    return Scaffold(appBar:AppBar(title:Text(tr('Lab')),actions:[
      IconButton(tooltip:tr('Reset zoom'),onPressed:makingSheet?null:resetZoom,icon:const _StudioIcon(Icons.zoom_out_map)),
      if(compact)...[
        IconButton(tooltip:sheetLabel,onPressed:canMakeSheet?sheet:null,
          icon:_StudioIcon(makingSheet?Icons.hourglass_top:Icons.grid_view_outlined)),
        IconButton(tooltip:useLabel,onPressed:canApply?()=>applyPanel(panel,revision):null,
          icon:const _StudioIcon(Icons.check)),
      ]else...[
        TextButton(onPressed:canMakeSheet?sheet:null,child:Text(sheetLabel)),
        TextButton(onPressed:canApply?()=>applyPanel(panel,revision):null,child:Text(useLabel)),
      ],
    ]),body:SafeArea(child:AbsorbPointer(absorbing:makingSheet,child:Column(children:[
      Expanded(child:Center(child:AspectRatio(aspectRatio:.75,child:LayoutBuilder(builder:(_,box){
        final w=box.maxWidth/2,h=box.maxHeight/2;
        Offset norm(Offset p)=>Offset(p.dx/w-.5,p.dy/h-.5);
        return GridView.count(crossAxisCount:2,childAspectRatio:.75,physics:const NeverScrollableScrollPhysics(),
          padding:EdgeInsets.zero,children:[for(int i=0;i<4;i++)Semantics(
            container:true,explicitChildNodes:true,button:true,selected:active==i,
            label:'ABCD'[i],enabled:!makingSheet,onTap:makingSheet?null:()=>selectPanel(i),
            child:Listener(onPointerDown:(_)=>stopReset(),child:GestureDetector(excludeFromSemantics:true,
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
            child:_LabPanelChrome(panel:i,selected:active==i,
              child:failed[i]?Center(child:IconButton(tooltip:tr('Retry preview'),
                onPressed:()=>selectPanel(i),icon:const _StudioIcon(Icons.refresh))):
                images[i]==null?const _LabWaiting():Stack(fit:StackFit.expand,children:[
                  const _LabWaiting(),
                  Transform.translate(offset:Offset(pan.dx*w,pan.dy*h),
                    child:Transform.scale(scale:zoom,child:Image.memory(images[i]!,
                      fit:BoxFit.fill,filterQuality:FilterQuality.none,excludeFromSemantics:true,
                      frameBuilder:(ctx,child,frame,synchronous)=>frame==null?const SizedBox.expand():
                        ColoredBox(color:Theme.of(ctx).scaffoldBackgroundColor,child:child)))),
                ])))))
          ]);
      })))),
      Text(tr('Tap a panel to edit · Pinch or double-tap to inspect'),textAlign:TextAlign.center),
      for(final key in ['Profile','Color','Dither'])Padding(padding:const EdgeInsets.symmetric(horizontal:14),
        child:DropdownButton<int>(isExpanded:true,value:ids(key,config).contains(config[key])?config[key]!.toInt():null,
          hint:Text('${tr(key)} · ${catalogDisplayName(key,options(key,config)[config[key]!.toInt()])}'),
          items:[for(final id in ids(key,config))
            DropdownMenuItem<int>(value:id,child:Text('${tr(key)} · ${catalogDisplayName(key,options(key,config)[id])}',overflow:TextOverflow.ellipsis))],
          onChanged:makingSheet?null:(index){
            if(index==null||makingSheet)return;
            setState((){
              if(key=='Profile'){
                // Use the same preset resolver as the editor: scene recipes
                // and native full-profile/strength overrides must also appear
                // in Lab proofs and in the edits applied from Lab.
                final preset=_selectedProfileEdit(index,widget.catalog,{...config,'PC-98':0});
                config..clear()..addAll(preset);
              }else{
                config[key]=index;
                // As in the live editor, changing only the colour table
                // must not switch the chosen pixel/dithering mode off.
                if(key=='Dither')config['PC-98']=0;
              }
              images[active]=null;
            });
            refresh(active);
          })),
    ]))));
  }
}

extension _Inspection on _StudioState{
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
      await showModalBottomSheet<void>(context:context,showDragHandle:true,useSafeArea:true,isScrollControlled:true,
        sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
        builder:(_)=>SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(tr('Rendering diagnostics'),style:Theme.of(context).textTheme.titleLarge),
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
            for(int i=0;i<6;i++)Row(children:[SizedBox(width:65,child:Text(tr(names[i]))),
              Expanded(child:LinearProgressIndicator(value:data['counts'][i]/1920000)),
              SizedBox(width:64,child:Text(percent(data['counts'][i]),textAlign:TextAlign.end))]),
            const Divider(),Text(finalTime),
          ]))));
    }catch(e){if(valid())error(e);}
    finally{if(mounted)setState(()=>openingReport=false);}
  }
}
