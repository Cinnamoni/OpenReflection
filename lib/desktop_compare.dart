// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

// Comparison coordinates are expressed as fractions of the native crop.
// Both panes use the same centre and physical-pixel magnification.
class _DesktopCompareGeometry {
  final Size viewport;
  final double dpr;
  final double? magnification;
  final Offset center;
  const _DesktopCompareGeometry(this.viewport,this.dpr,this.magnification,this.center);
  double get scale=>magnification??math.min(viewport.width*dpr/1200,viewport.height*dpr/1600);
  Size get imageSize=>Size(1200*scale/dpr,1600*scale/dpr);
  double _bound(double value,double available,double extent){
    if(extent<=available||extent<=0)return .5;
    final margin=available/(2*extent);
    return value.clamp(margin,1-margin).toDouble();
  }
  Offset get boundedCenter=>Offset(
    _bound(center.dx,viewport.width,imageSize.width),
    _bound(center.dy,viewport.height,imageSize.height));
  Rect get rect{
    final c=boundedCenter,s=imageSize;
    return Rect.fromLTWH(viewport.width/2-c.dx*s.width,viewport.height/2-c.dy*s.height,s.width,s.height);
  }
  Offset pointAt(Offset p){
    final r=rect;
    return Offset((p.dx-r.left)/r.width,(p.dy-r.top)/r.height);
  }
  Offset centerFor(Offset point,Offset position){
    final s=imageSize;
    return Offset(point.dx-(position.dx-viewport.width/2)/s.width,
      point.dy-(position.dy-viewport.height/2)/s.height);
  }
}

enum _DesktopCompareMode {sideBySide,stacked,splitLeftRight,splitTopBottom}

class _DesktopOriginalCompare extends StatefulWidget {
  final Uint8List original,rendered;
  final List<int>? pigments;
  final Uint8List? indices;
  final _DesktopApprovedStatistics statistics;
  const _DesktopOriginalCompare(this.original,this.rendered,this.pigments,this.indices,this.statistics);
  @override State<_DesktopOriginalCompare> createState()=>_DesktopOriginalCompareState();
}

class _DesktopOriginalCompareState extends State<_DesktopOriginalCompare> with WidgetsBindingObserver {
  static const presets=[10,25,50,75,100,150,200,300,400];
  static const modeLabels=['Side by side','Stacked','Split left / right','Split top / bottom'];
  final modes=_DesktopCompareMode.values;
  _DesktopCompareMode mode=_DesktopCompareMode.sideBySide;
  double? magnification;
  DesktopPhysicalCalibration? physicalCalibration;
  bool physicalSize=false,physicalChanged=false,calibratingPhysical=false,monitorChecking=false;
  String? attemptMonitor;
  double? attemptDpr;
  bool attemptInvalid=false;
  Timer? monitorTimer;
  int zoomIntent=0;

  double get currentDpr=>View.of(context).devicePixelRatio;
  Future<String?> readMonitor()async{
    try{return await WindowsFileActions.picker.invokeMethod<String>('physicalMonitorIdentity');}
    catch(_){return null;}
  }
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);}
  void updateMonitorTimer(){
    if(!mounted){monitorTimer?.cancel();monitorTimer=null;return;}
    if(physicalCalibration!=null||attemptMonitor!=null){
      monitorTimer??=Timer.periodic(const Duration(milliseconds:250),(_)=>unawaited(checkPhysicalMonitor()));
    }else{monitorTimer?.cancel();monitorTimer=null;}
  }
  void invalidatePhysical(){
    if(!mounted)return;
    setState((){
      if(attemptMonitor!=null)attemptInvalid=true;
      physicalCalibration=null;physicalChanged=true;
      if(physicalSize){physicalSize=false;magnification=null;center=const Offset(.5,.5);}
    });
    updateMonitorTimer();
  }
  Future<void> checkPhysicalMonitor()async{
    if(!mounted||monitorChecking)return;
    final expected=attemptMonitor??physicalCalibration?.monitor;
    final dpr=attemptDpr??physicalCalibration?.dpr;
    if(expected==null||dpr==null)return;
    if(currentDpr!=dpr){invalidatePhysical();return;}
    monitorChecking=true;
    try{
      final actual=await readMonitor();
      if(!mounted||expected!=(attemptMonitor??physicalCalibration?.monitor)||
        dpr!=(attemptDpr??physicalCalibration?.dpr))return;
      if(actual!=expected||currentDpr!=dpr)invalidatePhysical();
    }finally{monitorChecking=false;}
  }
  @override void didChangeMetrics(){
    if(!mounted)return;
    final dpr=attemptDpr??physicalCalibration?.dpr;
    if(dpr==null)return;
    if(currentDpr!=dpr)invalidatePhysical();
    else unawaited(checkPhysicalMonitor());
  }
  Future<void> calibratePhysical()async{
    if(calibratingPhysical)return;
    final ticket=++zoomIntent;
    setState(()=>calibratingPhysical=true);
    try{
      final monitor=await readMonitor();
      if(!mounted||ticket!=zoomIntent)return;
      if(monitor==null||monitor.isEmpty){
        invalidatePhysical();notice(context,tr('Place the window entirely on one monitor to calibrate.'));return;
      }
      final dpr=currentDpr;
      attemptMonitor=monitor;attemptDpr=dpr;attemptInvalid=false;updateMonitorTimer();
      final result=await showDialog<DesktopPhysicalCalibration>(context:context,
        builder:(_)=>_PhysicalCalibrationDialog(monitor:monitor,dpr:dpr));
      if(!mounted||ticket!=zoomIntent||result==null)return;
      final actual=await readMonitor();
      if(!mounted||ticket!=zoomIntent)return;
      if(attemptInvalid||!result.matches(actual,currentDpr)){
        invalidatePhysical();notice(context,tr('Monitor or display scaling changed. Calibrate again.'));return;
      }
      setState((){
        physicalCalibration=result;physicalChanged=false;physicalSize=true;
        magnification=result.pixelMagnification;
      });
    }finally{
      attemptMonitor=null;attemptDpr=null;attemptInvalid=false;updateMonitorTimer();
      if(mounted)setState(()=>calibratingPhysical=false);
    }
  }
  Future<void> enablePhysicalSize()async{
    final selected=physicalCalibration;
    if(selected==null){await calibratePhysical();return;}
    final ticket=++zoomIntent;
    final monitor=await readMonitor();
    // A later Fit, preset or zoom gesture wins over a delayed monitor read.
    if(!mounted||ticket!=zoomIntent||!identical(physicalCalibration,selected))return;
    if(!selected.matches(monitor,currentDpr)){
      invalidatePhysical();notice(context,tr('Monitor or display scaling changed. Calibrate again.'));return;
    }
    setState((){physicalSize=true;magnification=selected.pixelMagnification;});
  }

  Offset center=const Offset(.5,.5);
  double divider=.5,gestureScale=1;
  Offset gestureAnchor=Offset.zero,tap=Offset.zero;
  bool detaching=false;
  Future<void> detach(bool anotherDisplay)async{
    if(detaching)return;
    setState(()=>detaching=true);
    try{
      final result=await WindowsPreviewWindow.open(translate:currentLanguage.code=='en'?null:tr,
        original:widget.original,rendered:widget.rendered,anotherDisplay:anotherDisplay);
      if(mounted&&anotherDisplay&&!result.onOtherDisplay){
        notice(context,tr(result.displayCount<2?'No other display is connected':'Could not move the preview to another display'));
      }
    }catch(_){if(mounted)notice(context,tr('Detached preview unavailable'));}
    finally{if(mounted)setState(()=>detaching=false);}
  }
  bool quietCanvas=false;
  bool showAnalysis=false,showNavigator=false,showClipping=false,loadingAnalysis=false,
    analysisFailed=false,loadingClipping=false,clippingFailed=false,histogramRendered=false,luminanceOnly=false;
  DesktopProofRaster? originalRaster,renderedRaster;
  ui.Image? originalOverlay,renderedOverlay;
  (int,int)? samplePoint;
  bool statisticsExpanded=false,statisticsLoading=false,statisticsFailed=false;
  DesktopProofQuality? qualityStatistics;

  DesktopPigmentDistribution? distribution;
  bool distributionExpanded=false,distributionLoading=false,distributionFailed=false;
  int distributionInk=0;
  int? distributionRegion;

  Future<void> loadDistribution()async{
    if(distributionLoading||distribution!=null||widget.indices==null)return;
    setState((){distributionLoading=true;distributionFailed=false;});
    try{
      final result=await DesktopPigmentDistribution.analyse(widget.indices!);
      if(mounted)setState(()=>distribution=result);
    }catch(_){if(mounted)setState(()=>distributionFailed=true);}
    finally{if(mounted)setState(()=>distributionLoading=false);}
  }

  static const allPigments=63;
  int visibility=allPigments;
  int? appliedVisibility;
  bool loadingPigmentMask=false,pigmentMaskFailed=false;
  ui.Image? pigmentOverlay;

  void setPigmentVisibility(int next){
    if(widget.indices==null)return;
    setState((){visibility=next;pigmentMaskFailed=false;});
    if(next==allPigments){
      final old=pigmentOverlay;
      setState((){pigmentOverlay=null;appliedVisibility=null;});
      old?.dispose();
    }else unawaited(refreshPigmentVisibility());
  }

  // At most one async native-size mask build runs. Rapid changes replace
  // the desired selection, and stale results are disposed without painting.
  Future<void> refreshPigmentVisibility()async{
    if(loadingPigmentMask||visibility==allPigments||widget.indices==null)return;
    setState(()=>loadingPigmentMask=true);
    try{
      while(mounted&&visibility!=allPigments&&appliedVisibility!=visibility){
        final requested=visibility;
        ui.Image? result;
        try{result=await desktopPigmentOverlay(widget.indices!,requested);}
        catch(_){if(mounted&&visibility==requested){setState(()=>pigmentMaskFailed=true);break;}}
        if(!mounted||visibility!=requested){result?.dispose();continue;}
        if(result==null)break;
        final old=pigmentOverlay;
        setState((){pigmentOverlay=result;appliedVisibility=requested;});
        old?.dispose();
      }
    }finally{if(mounted)setState(()=>loadingPigmentMask=false);}
  }


  Future<void> loadAnalysis()async{
    if(loadingAnalysis||originalRaster!=null&&renderedRaster!=null)return;
    setState((){loadingAnalysis=true;analysisFailed=false;});
    try{
      final a=await DesktopProofRaster.decode(widget.original);
      if(!mounted)return;
      final b=await DesktopProofRaster.decode(widget.rendered);
      if(!mounted)return;
      setState((){originalRaster=a;renderedRaster=b;});
      if(statisticsExpanded)unawaited(loadStatistics());
    }catch(_){if(mounted)setState(()=>analysisFailed=true);}
    finally{if(mounted)setState(()=>loadingAnalysis=false);}
  }

  Future<void> loadStatistics()async{
    if(statisticsLoading||qualityStatistics!=null)return;
    if(originalRaster==null||renderedRaster==null){await loadAnalysis();return;}
    setState((){statisticsLoading=true;statisticsFailed=false;});
    final identity=widget.statistics;
    try{
      final result=await identity.analyse(originalRaster!,renderedRaster!);
      if(mounted&&identical(identity,widget.statistics))setState(()=>qualityStatistics=result);
    }catch(_){if(mounted)setState(()=>statisticsFailed=true);}
    finally{if(mounted)setState(()=>statisticsLoading=false);}
  }

  void toggleAnalysis(){
    setState((){showAnalysis=!showAnalysis;if(!showAnalysis)showClipping=false;});
    if(showAnalysis)unawaited(loadAnalysis());
  }

  Future<void> toggleClipping()async{
    if(loadingClipping||originalRaster==null||renderedRaster==null)return;
    if(originalOverlay!=null&&renderedOverlay!=null){
      setState(()=>showClipping=!showClipping);return;
    }
    setState((){loadingClipping=true;clippingFailed=false;});
    ui.Image? a,b;
    try{
      a=await originalRaster!.clippingOverlay();
      if(!mounted)return;
      b=await renderedRaster!.clippingOverlay();
      if(!mounted)return;
      setState((){
        originalOverlay=a;renderedOverlay=b;showClipping=showAnalysis;
      });
      a=null;b=null; // Ownership moved to the route.
    }catch(_){if(mounted)setState(()=>clippingFailed=true);}
    finally{
      a?.dispose();b?.dispose();
      if(mounted)setState(()=>loadingClipping=false);
    }
  }

  @override void dispose(){
    WidgetsBinding.instance.removeObserver(this);monitorTimer?.cancel();
    originalOverlay?.dispose();renderedOverlay?.dispose();pigmentOverlay?.dispose();
    super.dispose();
  }

  void sampleAt(_DesktopCompareGeometry geometry,Offset point){
    if(!geometry.rect.contains(point))return;
    final p=geometry.pointAt(point);
    setState(()=>samplePoint=((p.dx*1200).floor().clamp(0,1199).toInt(),
      (p.dy*1600).floor().clamp(0,1599).toInt()));
  }

  Widget mask(ui.Image? overlay,Rect rect,{String? key})=>Positioned.fromRect(rect:rect,
    child:IgnorePointer(child:RawImage(key:key==null?null:ValueKey(key),image:overlay,fit:BoxFit.fill,filterQuality:FilterQuality.none)));

  Widget marker(Rect rect){
    final point=samplePoint!;
    final x=rect.left+(point.$1+.5)*rect.width/1200;
    final y=rect.top+(point.$2+.5)*rect.height/1600;
    return Positioned(left:x-10,top:y-10,width:20,height:20,
      child:const IgnorePointer(child:Stack(alignment:Alignment.center,children:[
        _StudioIcon(Icons.add_circle_outline,size:20,color:Colors.black),
        _StudioIcon(Icons.add,size:16,color:Colors.white),
      ])));
  }

  Widget navigator(_DesktopCompareGeometry geometry){
    final rect=geometry.rect,size=geometry.viewport;
    final width=math.min(104.0,size.width*.28),height=width*4/3;
    final visible=Rect.fromLTRB(
      (-rect.left/rect.width).clamp(0.0,1.0).toDouble()*width,
      (-rect.top/rect.height).clamp(0.0,1.0).toDouble()*height,
      ((size.width-rect.left)/rect.width).clamp(0.0,1.0).toDouble()*width,
      ((size.height-rect.top)/rect.height).clamp(0.0,1.0).toDouble()*height);
    void move(Offset position){
      final desired=Offset((position.dx/width).clamp(0.0,1.0).toDouble(),
        (position.dy/height).clamp(0.0,1.0).toDouble());
      setState(()=>center=_DesktopCompareGeometry(size,geometry.dpr,magnification,desired).boundedCenter);
    }
    final current=geometry.boundedCenter;
    Offset shifted(Offset delta)=>_DesktopCompareGeometry(size,geometry.dpr,magnification,current+delta).boundedCenter;
    void pan(Offset delta){final next=shifted(delta);if(next!=current)setState(()=>center=next);}
    VoidCallback? action(Offset delta)=>shifted(delta)==current?null:()=>pan(delta);
    const left=Offset(-.1,0),right=Offset(.1,0),up=Offset(0,-.1),down=Offset(0,.1);
    return Positioned(right:8,bottom:8,child:Material(
      color:Colors.black,elevation:4,borderRadius:BorderRadius.circular(4),clipBehavior:Clip.antiAlias,
      child:Semantics(container:true,label:tr('Navigator thumbnail. Select a region to pan both previews.'),
        value:'${(current.dx*100).round()}%, ${(current.dy*100).round()}%',
        onScrollLeft:action(left),onScrollRight:action(right),
        onScrollUp:action(up),onScrollDown:action(down),
        child:Focus(onKeyEvent:(_,event){
          if(event is! KeyDownEvent&&event is! KeyRepeatEvent)return KeyEventResult.ignored;
          final delta=switch(event.logicalKey){
            LogicalKeyboardKey.arrowLeft=>left,LogicalKeyboardKey.arrowRight=>right,
            LogicalKeyboardKey.arrowUp=>up,LogicalKeyboardKey.arrowDown=>down,_=>null};
          if(delta==null)return KeyEventResult.ignored;
          pan(delta);return KeyEventResult.handled;
        },child:Builder(builder:(ctx)=>DecoratedBox(position:DecorationPosition.foreground,
          decoration:BoxDecoration(border:Focus.of(ctx).hasPrimaryFocus?
            Border.all(color:Theme.of(ctx).colorScheme.primary,width:2):null),
          child:GestureDetector(key:const ValueKey('compare-navigator'),behavior:HitTestBehavior.opaque,
            excludeFromSemantics:true,
            onTapDown:(d)=>move(d.localPosition),onPanStart:(d)=>move(d.localPosition),
            onPanUpdate:(d)=>move(d.localPosition),
            child:SizedBox(width:width,height:height,child:Stack(fit:StackFit.expand,children:[
              Image.memory(widget.original,fit:BoxFit.fill,filterQuality:FilterQuality.low,excludeFromSemantics:true),
              Positioned.fromRect(rect:visible,child:IgnorePointer(child:DecoratedBox(
                decoration:BoxDecoration(color:Colors.white.withOpacity(.10),
                  border:Border.all(color:Colors.black,width:3)),
                child:DecoratedBox(decoration:BoxDecoration(border:Border.all(color:Colors.white,width:1.5)))))),
            ])))))))));
  }

  bool get splitMode=>mode==_DesktopCompareMode.splitLeftRight||mode==_DesktopCompareMode.splitTopBottom;
  bool get vertical=>mode==_DesktopCompareMode.stacked||mode==_DesktopCompareMode.splitTopBottom;

  void setZoom(double? value)=>setState((){
    zoomIntent++;
    physicalSize=false;magnification=value;
    if(value==null)center=const Offset(.5,.5);
  });
  void zoomAt(_DesktopCompareGeometry geometry,double next,Offset position,Offset anchor,{bool keepPhysical=false}){
    final updated=_DesktopCompareGeometry(geometry.viewport,geometry.dpr,next,geometry.boundedCenter);
    final wanted=updated.centerFor(anchor,position);
    setState((){
      if(!keepPhysical){zoomIntent++;physicalSize=false;}
      magnification=next;
      center=_DesktopCompareGeometry(geometry.viewport,geometry.dpr,next,wanted).boundedCenter;
    });
  }
  Widget image(Uint8List bytes,String key,Rect rect)=>Positioned.fromRect(
    rect:rect,child:Image.memory(bytes,key:ValueKey(key),fit:BoxFit.fill,
      filterQuality:FilterQuality.none,
      errorBuilder:(_,__,___)=>Center(child:Text(tr('Preview unavailable')))));
  Widget label(String value)=>IgnorePointer(child:DecoratedBox(
    decoration:BoxDecoration(color:Colors.black87,borderRadius:BorderRadius.circular(5)),
    child:Padding(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),
      child:Text(tr(value),style:const TextStyle(color:Colors.white)))));
  Widget pane({required bool original,required bool overlay})=>LayoutBuilder(builder:(context,box){
    final size=box.biggest;
    if(size.width<=0||size.height<=0)return const SizedBox.shrink();
    final geometry=_DesktopCompareGeometry(size,MediaQuery.devicePixelRatioOf(context),magnification,center);
    final rect=geometry.rect;
    Widget art=Stack(fit:StackFit.expand,children:[
      ColoredBox(key:ValueKey(original?'compare-source-surround':'compare-proof-surround'),
        color:desktopCanvasColor(Theme.of(context),contrast:highContrast)),
      if(!overlay)...[
        image(original?widget.original:widget.rendered,
          original?'compare-original-image':'compare-rendered-image',rect),
        if(!original&&pigmentOverlay!=null)mask(pigmentOverlay,rect,key:'compare-pigment-mask'),
        if(showClipping)mask(original?originalOverlay:renderedOverlay,rect),
      ]else ...[
        image(widget.rendered,'compare-rendered-image',rect),
        if(pigmentOverlay!=null)mask(pigmentOverlay,rect,key:'compare-pigment-mask'),
        if(showClipping)mask(renderedOverlay,rect),
        ClipRect(clipper:_DesktopCompareClip(divider,vertical),child:Stack(fit:StackFit.expand,children:[
          image(widget.original,'compare-original-image',rect),
          if(showClipping)mask(originalOverlay,rect),
        ])),
      ],
    ]);
    return ClipRect(child:Stack(fit:StackFit.expand,children:[
      Listener(
        onPointerSignal:(event){
          if(event is! PointerScrollEvent||event.scrollDelta.dy==0)return;
          GestureBinding.instance.pointerSignalResolver.register(event,(_){
            final next=(geometry.scale*math.exp(-event.scrollDelta.dy*.0018)).clamp(.1,4.0).toDouble();
            zoomAt(geometry,next,event.localPosition,geometry.pointAt(event.localPosition));
          });
        },
        child:GestureDetector(
          key:ValueKey(original?'compare-original-pane':'compare-rendered-pane'),
          behavior:HitTestBehavior.opaque,
          onTapUp:showAnalysis?(d)=>sampleAt(geometry,d.localPosition):null,
          onDoubleTapDown:(d)=>tap=d.localPosition,
          onDoubleTap:(){
            if(magnification==1&&!physicalSize){setZoom(null);return;}
            zoomAt(geometry,1,tap,geometry.pointAt(tap));
          },
          onScaleStart:(s){
            gestureAnchor=geometry.pointAt(s.localFocalPoint);gestureScale=geometry.scale;
          },
          onScaleUpdate:(s){
            if(magnification==null&&s.scale==1)return;
            final next=(gestureScale*s.scale).clamp(.1,4.0).toDouble();
            zoomAt(geometry,next,s.localFocalPoint,gestureAnchor,
              keepPhysical:physicalSize&&(next-geometry.scale).abs()<.000001);
          },
          child:art)),
      if(showAnalysis&&samplePoint!=null)marker(rect),
      if(!quietCanvas)Positioned(top:8,left:8,child:label(original?'Original':'Rendered')),
      if(overlay)...[
        if(!quietCanvas)Positioned(top:vertical?null:8,bottom:vertical?8:null,right:8,child:label('Rendered')),
        Positioned(left:vertical?0:divider*size.width-12,right:vertical?0:null,
          top:vertical?divider*size.height-12:0,bottom:vertical?null:0,
          width:vertical?null:24,height:vertical?24:null,
          child:_desktopProofControl(GestureDetector(behavior:HitTestBehavior.opaque,
            onHorizontalDragUpdate:vertical?null:(d)=>setState(()=>divider=(divider+d.delta.dx/size.width).clamp(.02,.98).toDouble()),
            onVerticalDragUpdate:vertical?(d)=>setState(()=>divider=(divider+d.delta.dy/size.height).clamp(.02,.98).toDouble()):null,
            child:Stack(alignment:Alignment.center,children:[
              Container(width:vertical?null:2,height:vertical?2:null,color:Colors.white),
              CircleAvatar(radius:12,backgroundColor:Theme.of(context).colorScheme.primary,
                child:_StudioIcon(vertical?Icons.swap_vert:Icons.swap_horiz,size:16,
                  color:Theme.of(context).colorScheme.onPrimary)),
            ])),label:'Split view',vertical:vertical,position:divider,
            move:(step)=>setState(()=>divider=(divider+step).clamp(.02,.98).toDouble()))),
      ],
      if(!quietCanvas&&showNavigator&&original&&size.width>=180&&size.height>=180&&
          (rect.width>size.width||rect.height>size.height))navigator(geometry),
    ]));
  });

  Widget artwork()=>Padding(padding:const EdgeInsets.all(_WinSpace.micro),child:splitMode?
    pane(original:true,overlay:true):Flex(direction:vertical?Axis.vertical:Axis.horizontal,children:[
      Expanded(child:pane(original:true,overlay:false)),
      const SizedBox(width:8,height:8),
      Expanded(child:pane(original:false,overlay:false)),
    ]));

  Widget analysisNote(String label){
    final theme=Theme.of(context);
    return Text(tr(label),style:highContrast?theme.textTheme.bodyMedium:
      theme.textTheme.bodySmall?.copyWith(color:theme.colorScheme.onSurfaceVariant));
  }

  Widget pigmentControls()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(tr('Pigment visibility'),style:Theme.of(context).textTheme.titleSmall),
    if(widget.indices==null)Text(tr('Pigment visibility unavailable'))
    else ...[
      analysisNote('Hidden ink pixels appear gray; inspection only.'),
      Wrap(spacing:_gap,runSpacing:_gap,children:[
        for(int i=0;i<6;i++)FilterChip(
          key:ValueKey('compare-pigment-$i'),
          label:Text(tr(_DesktopPigmentCoverage.names[i])),
          avatar:CircleAvatar(backgroundColor:_DesktopPigmentCoverage.colours[i]),
          selected:(visibility&(1<<i))!=0,
          onSelected:(visible)=>setPigmentVisibility(visible?visibility|(1<<i):visibility&~(1<<i))),
      ]),
      TextButton(key:const ValueKey('compare-pigment-reset'),
        onPressed:visibility==allPigments?null:()=>setPigmentVisibility(allPigments),
        child:Text(tr('Show all pigments'))),
      if(loadingPigmentMask&&visibility!=allPigments)const LinearProgressIndicator(),
      if(pigmentMaskFailed)TextButton(onPressed:refreshPigmentVisibility,
        child:Text(tr('Retry'))),
    ],
  ]);

  String distributionRegionLabel(int? region)=>region==null?tr('Whole proof'):
    '${tr('Row')} ${region~/3+1} · ${tr('Column')} ${region%3+1}';

  Widget distributionControls(){
    final result=distribution;
    final percentageStyle=Theme.of(context).textTheme.bodyMedium!.copyWith(fontWeight:FontWeight.w600);
    final measure=TextPainter(text:TextSpan(text:'100.00%',style:percentageStyle),
      textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context))..layout();
    final cellHeight=math.max(52.0,measure.height+2*_WinSpace.group);
    final cellWidth=measure.width+2*_WinSpace.related;
    measure.dispose();
    return Column(key:const ValueKey('compare-distribution-section'),
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        ListTile(contentPadding:EdgeInsets.zero,dense:!highContrast,
          minVerticalPadding:highContrast?null:8,
          title:Text(tr('Pigment distribution'),style:Theme.of(context).textTheme.titleSmall),
          trailing:_StudioIcon(distributionExpanded?Icons.expand_less:Icons.expand_more),
          onTap:(){
            setState(()=>distributionExpanded=!distributionExpanded);
            if(distributionExpanded)unawaited(loadDistribution());
          }),
        if(distributionExpanded)...[
        if(widget.indices==null)Text(tr('Pigment distribution unavailable'))
        else if(distributionLoading)const LinearProgressIndicator()
        else if(distributionFailed)TextButton(onPressed:loadDistribution,child:Text(tr('Retry')))
        else if(result!=null)...[
          // This uses the full physical pigment raster, even when WR-054
          // hides selected ink pixels or the RGB display simulation changes.
          analysisNote('Select an ink and a region to inspect actual pigment coverage.'),
          const SizedBox(height:8),
          DropdownButtonFormField<int>(
            key:const ValueKey('compare-distribution-ink'),
            value:distributionInk,isExpanded:true,
            decoration:InputDecoration(labelText:tr('Pigment')),
            items:[for(int i=0;i<6;i++)DropdownMenuItem(value:i,
              child:Text(tr(_DesktopPigmentCoverage.names[i])))],
            onChanged:(ink){if(ink!=null)setState(()=>distributionInk=ink);}),
          const SizedBox(height:8),
          LayoutBuilder(builder:(ctx,box){
            // Keep spatial correspondence with the image's nine regions.
            // Only scroll horizontally when the measured labels no longer
            // fit; never silently scale down the user's enlarged text.
            final width=math.max(box.maxWidth,3*cellWidth+2*_WinSpace.related);
            final grid=SizedBox(width:width,child:Column(key:const ValueKey('compare-distribution-grid'),children:[
              for(int row=0;row<3;row++)...[
                if(row>0)const SizedBox(height:_WinSpace.related),
                SizedBox(height:cellHeight,child:Row(children:[
                  for(int col=0;col<3;col++)...[
                    if(col>0)const SizedBox(width:_WinSpace.related),
                    Expanded(child:distributionCell(result,row*3+col,percentageStyle)),
                  ],
                ])),
              ],
            ]));
            return width>box.maxWidth+.01?SingleChildScrollView(
              scrollDirection:Axis.horizontal,primary:false,child:grid):grid;
          }),
          const SizedBox(height:6),
          TextButton.icon(key:const ValueKey('compare-distribution-whole'),
            onPressed:distributionRegion==null?null:()=>setState(()=>distributionRegion=null),
            icon:const _StudioIcon(Icons.grid_on),label:Text(tr('Whole proof'))),
          Text(distributionRegionLabel(distributionRegion),key:const ValueKey('compare-distribution-region'),
            style:Theme.of(context).textTheme.titleSmall),
          Text('${tr('Pixels')}: ${result.total(distributionRegion)}',
            key:const ValueKey('compare-distribution-total')),
          const SizedBox(height:4),
          distributionCounts(result),
          const SizedBox(height:8),
        ],
        ],
      ]);
  }

  Widget distributionCell(DesktopPigmentDistribution result,int region,TextStyle percentageStyle){
    final percentage=result.percentage(distributionInk,region);
    final percent='${percentage.toStringAsFixed(2)}%';
    final selected=distributionRegion==region;
    final scheme=Theme.of(context).colorScheme;
    final color=Color.lerp(scheme.surfaceContainerHighest,_DesktopPigmentCoverage.colours[distributionInk],percentage/100)!;
    final foreground=color.computeLuminance()>.45?Colors.black:Colors.white;
    final caption='${distributionRegionLabel(region)}: $percent';
    return Semantics(label:caption,button:true,selected:selected,
      child:Tooltip(message:caption,excludeFromSemantics:true,
        child:Material(color:color,shape:RoundedRectangleBorder(
          borderRadius:_desktopControlRadius,side:BorderSide(
            color:selected?scheme.primary:scheme.outline,width:selected?3:1)),
          child:InkWell(key:ValueKey('compare-distribution-cell-$region'),
            borderRadius:_desktopControlRadius,
            onTap:()=>setState(()=>distributionRegion=region),
            child:Center(child:ExcludeSemantics(child:Padding(padding:const EdgeInsets.all(4),
              child:Text(percent,style:percentageStyle.copyWith(color:foreground)))))))));
  }

  Widget distributionCounts(DesktopPigmentDistribution result){
    final theme=Theme.of(context);
    final labelStyle=theme.textTheme.bodyMedium!;
    final valueStyle=theme.textTheme.labelMedium!.copyWith(
      fontFeatures:const [ui.FontFeature.tabularFigures()]);
    final selectedStyle=labelStyle.copyWith(fontWeight:FontWeight.w600);
    final names=[for(final name in _DesktopPigmentCoverage.names)tr(name)];
    final counts=result.counts(distributionRegion);
    final values=[for(int i=0;i<6;i++)
      '${counts[i]} · ${result.percentage(i,distributionRegion).toStringAsFixed(2)}%'];
    double width(String text,TextStyle style,TextDirection direction){
      final painter=TextPainter(text:TextSpan(text:text,style:style),
        textDirection:direction,textScaler:MediaQuery.textScalerOf(context))..layout();
      final measured=painter.width;painter.dispose();return measured;
    }
    final labelWidth=names.map((name)=>width(name,selectedStyle,Directionality.of(context))).reduce(math.max);
    final valueWidth=values.map((value)=>width(value,valueStyle,TextDirection.ltr)).reduce(math.max);
    return LayoutBuilder(builder:(ctx,box){
      // Keep all six rows aligned. Stack as a group rather than compressing
      // translated pigment names or precise numerical readings into half-width columns.
      final stacked=box.maxWidth<_WinSpace.icon+2*_WinSpace.related+labelWidth+valueWidth;
      return Column(key:const ValueKey('compare-distribution-readouts'),children:[
        for(int ink=0;ink<6;ink++)
          Padding(padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),child:Row(
            crossAxisAlignment:stacked?CrossAxisAlignment.start:CrossAxisAlignment.center,children:[
              SizedBox(width:_WinSpace.icon,height:_WinSpace.icon,
                key:ValueKey('compare-distribution-swatch-$ink'),child:Center(
                  child:Container(width:12,height:12,decoration:BoxDecoration(
                    color:_DesktopPigmentCoverage.colours[ink],
                    border:Border.all(color:theme.colorScheme.outline),borderRadius:BorderRadius.circular(2))))),
              const SizedBox(width:_WinSpace.related),
              Expanded(child:stacked?Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(names[ink],key:ValueKey('compare-distribution-label-$ink'),
                  style:distributionInk==ink?selectedStyle:labelStyle),
                const SizedBox(height:_WinSpace.micro),
                Align(alignment:AlignmentDirectional.centerEnd,child:Text(values[ink],
                  key:ValueKey('compare-distribution-count-$ink'),textDirection:TextDirection.ltr,style:valueStyle)),
              ]):Row(children:[
                Expanded(child:Text(names[ink],key:ValueKey('compare-distribution-label-$ink'),
                  style:distributionInk==ink?selectedStyle:labelStyle)),
                const SizedBox(width:_WinSpace.related),
                Text(values[ink],key:ValueKey('compare-distribution-count-$ink'),
                  textDirection:TextDirection.ltr,style:valueStyle),
              ])),
            ])),
      ]);
    });
  }

  Widget statisticLines(List<(String,String,String)> rows){
    final theme=Theme.of(context);
    final scaler=MediaQuery.textScalerOf(context),direction=Directionality.of(context);
    final labelStyle=theme.textTheme.bodyMedium!;
    final valueStyle=theme.textTheme.labelMedium!.copyWith(
      fontWeight:FontWeight.w600,fontFeatures:const [ui.FontFeature.tabularFigures()]);
    TextDirection valueDirection(String value)=>value==tr('Unavailable')||value==tr('Cached')?
      direction:TextDirection.ltr;
    double measure(String value){
      final painter=TextPainter(text:TextSpan(text:value,style:valueStyle),
        textDirection:valueDirection(value),textScaler:scaler)..layout();
      final width=painter.width;painter.dispose();return width;
    }
    final valueWidth=rows.map((row)=>measure(row.$2)).reduce(math.max).ceilToDouble()+2;
    return LayoutBuilder(builder:(ctx,box){
      // Give the labels the unused column width. At magnified text a narrow
      // analysis rail reads better as stacked label/value pairs.
      final stacked=box.maxWidth<valueWidth+scaler.scale(88)+_WinSpace.related||
        (scaler.scale(16)>20.8&&box.maxWidth<600);
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        for(final (label,value,key) in rows)
          Padding(padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),
            child:Builder(builder:(_){
              final title=Text(tr(label),key:ValueKey('$key-label'),style:labelStyle);
              final number=Text(value,key:ValueKey(key),textDirection:valueDirection(value),
                textAlign:direction==TextDirection.ltr?TextAlign.right:TextAlign.left,style:valueStyle);
              return stacked?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                title,const SizedBox(height:_WinSpace.micro),number,
              ]):Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Expanded(child:title),const SizedBox(width:_WinSpace.related),
                SizedBox(width:valueWidth,child:number),
              ]);
            })),
      ]);
    });
  }

  Widget statisticsControls(){
    final quality=qualityStatistics,timing=widget.statistics.timing;
    String percent(double value)=>'${value.toStringAsFixed(2)}%';
    String ms(int value)=>'$value ms';
    final unavailable=tr('Unavailable');
    return Column(key:const ValueKey('compare-statistics-section'),
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        ListTile(contentPadding:EdgeInsets.zero,dense:!highContrast,
          minVerticalPadding:highContrast?null:8,
          title:Text(tr('Render statistics'),style:Theme.of(context).textTheme.titleSmall),
          trailing:_StudioIcon(statisticsExpanded?Icons.expand_less:Icons.expand_more),
          onTap:(){
            setState(()=>statisticsExpanded=!statisticsExpanded);
            if(statisticsExpanded)unawaited(loadStatistics());
          }),
        if(statisticsExpanded)...[
          Text(tr('Objective proof differences'),style:Theme.of(context).textTheme.titleSmall),
          analysisNote('Aligned displayed sRGB, including borders. Lower error is closer; not a perceptual or physical panel score.'),
          if(statisticsLoading||loadingAnalysis)const LinearProgressIndicator()
          else if(statisticsFailed||analysisFailed)TextButton(onPressed:loadStatistics,child:Text(tr('Retry')))
          else if(quality!=null)...[
            statisticLines([
              ('RGB mean absolute error',percent(quality.rgbMaePercent),'compare-stat-rgb'),
              ('Linear luma mean absolute error',percent(quality.lumaMaePercent),'compare-stat-luma'),
              ('8×8 block luma error',percent(quality.blockLumaMaePercent),'compare-stat-block-error'),
              ('8×8 block luma contrast relative to source',
                quality.blockContrastPercent==null?unavailable:percent(quality.blockContrastPercent!),'compare-stat-contrast'),
            ]),
            analysisNote('Block metrics average 8×8 pixels. Contrast 100% equals source; uniform source has no contrast ratio.'),
          ],
          const Divider(height:20),
          Text(tr('Measured performance'),style:Theme.of(context).textTheme.titleSmall),
          if(timing==null)Text(tr('Timing unavailable for this approved proof.'),key:const ValueKey('compare-stat-timing-unavailable'))
          else ...[
            Text(tr(timing.displayOnly?'Display-only refresh':timing.cached?'Cached final request':'Full render request'),
              key:const ValueKey('compare-stat-provenance')),
            statisticLines([
              ('Request elapsed','${timing.requestMs.toStringAsFixed(2)} ms','compare-stat-request'),
              ('Native resize',timing.resizeMs==null?tr('Cached'):ms(timing.resizeMs!),'compare-stat-resize'),
              ('Native processing',ms(timing.processingMs),'compare-stat-processing'),
              ('Native output',ms(timing.outputMs),'compare-stat-output'),
              ('Native processing throughput',
                timing.megapixelsPerSecond==null?unavailable:'${timing.megapixelsPerSecond!.toStringAsFixed(2)} MP/s',
                'compare-stat-throughput'),
            ]),
            if(timing.prepared&&!timing.displayOnly&&!timing.cached)Text(tr('Reused prepared adjustments.')),
            analysisNote('Approved full-size request only. Elapsed includes queue and bridge time; draft, screen repaint and throughput for cached or display-only requests are excluded.'),
          ],
          const SizedBox(height:8),
        ],
      ]);
  }

  Widget inspector(){
    final data=histogramRendered?renderedRaster:originalRaster;
    final sample=samplePoint;
    return Material(color:Theme.of(context).colorScheme.surfaceContainerLow,
      child:SingleChildScrollView(key:const ValueKey('compare-inspector'),
        padding:highContrast?_WinSpace.pageInsets:_WinSpace.panelInsets,
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(tr('Preview analysis'),style:Theme.of(context).textTheme.titleMedium),
          const SizedBox(height:4),
          analysisNote('Displayed sRGB pixels, including borders.'),
          const SizedBox(height:8),
          pigmentControls(),
          Divider(height:highContrast?_WinSpace.section:_inset),
          statisticsControls(),
          Divider(height:highContrast?_WinSpace.section:_inset),
          distributionControls(),
          if(widget.pigments!=null)_DesktopPigmentCoverage(widget.pigments!)
          else Text(tr('Pigment coverage unavailable')),
          Divider(height:highContrast?_WinSpace.section:_inset),
          if(loadingAnalysis)const LinearProgressIndicator()
          else if(analysisFailed)TextButton.icon(onPressed:loadAnalysis,
            icon:const _StudioIcon(Icons.refresh),label:Text(tr('Retry image analysis')))
          else if(data!=null)...[
            Wrap(spacing:_gap,runSpacing:_gap,children:[
              ChoiceChip(label:Text(tr('Original')),selected:!histogramRendered,
                onSelected:(_)=>setState(()=>histogramRendered=false)),
              ChoiceChip(label:Text(tr('Rendered')),selected:histogramRendered,
                onSelected:(_)=>setState(()=>histogramRendered=true)),
            ]),
            const SizedBox(height:8),
            Wrap(spacing:_gap,runSpacing:_gap,children:[
              ChoiceChip(label:Text('RGB'),selected:!luminanceOnly,
                onSelected:(_)=>setState(()=>luminanceOnly=false)),
              ChoiceChip(label:Text(tr('Luminance')),selected:luminanceOnly,
                onSelected:(_)=>setState(()=>luminanceOnly=true)),
            ]),
            const SizedBox(height:8),
            SizedBox(height:96,width:double.infinity,child:CustomPaint(
              key:const ValueKey('compare-histogram'),
              painter:_DesktopHistogram(data,luminanceOnly,Theme.of(context).colorScheme.onSurface))),
            // The histogram paints bin zero at the physical left and bin
            // 255 at the right. Keep its axis matched in RTL as well.
            Row(key:const ValueKey('compare-histogram-axis'),textDirection:TextDirection.ltr,
              mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
                Text('0',key:const ValueKey('compare-histogram-min'),textDirection:TextDirection.ltr,
                  style:Theme.of(context).textTheme.labelMedium),
                const SizedBox(width:_WinSpace.micro),
                Expanded(child:Text(tr(luminanceOnly?'Linear Y · log counts':'RGB · log counts'),
                  key:const ValueKey('compare-histogram-caption'),
                  textDirection:Directionality.of(context),textAlign:TextAlign.center,
                  style:Theme.of(context).textTheme.bodySmall)),
                const SizedBox(width:_WinSpace.micro),
                Text('255',key:const ValueKey('compare-histogram-max'),textDirection:TextDirection.ltr,
                  style:Theme.of(context).textTheme.labelMedium),
              ]),
            Divider(height:highContrast?_WinSpace.section:_inset),
            Text(tr('Clipping endpoints'),style:Theme.of(context).textTheme.titleSmall),
            const SizedBox(height:6),
            _EndpointCount('Full black',data.shadows,data.count,const Color(0xff00a8e5)),
            _EndpointCount('Full white',data.highlights,data.count,const Color(0xffe000a0)),
            analysisNote('Intentional black, white and mat pixels are included.'),
            FilterChip(label:Text(tr(loadingClipping?'Preparing overlay…':'Clipping overlay')),
              selected:showClipping,onSelected:loadingClipping?null:(_)=>toggleClipping()),
            if(clippingFailed)Text(tr('Overlay unavailable. Try again.')),
          ],
          Divider(height:highContrast?_WinSpace.section:_inset),
          Text(tr('Colour sampler'),style:Theme.of(context).textTheme.titleSmall),
          if(sample==null)analysisNote('Click either image to sample the same pixel in both.')
          else...[
            Text('x: ${sample.$1}   y: ${sample.$2}',key:const ValueKey('compare-sample-coordinate'),
              textDirection:TextDirection.ltr,
              style:Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontFeatures:const [ui.FontFeature.tabularFigures()])),
            if(originalRaster!=null&&renderedRaster!=null)...[
              _DesktopSampleReadout('Original',originalRaster!.sample(sample.$1,sample.$2)),
              _DesktopSampleReadout('Rendered',renderedRaster!.sample(sample.$1,sample.$2)),
            ],
          ],
        ])));
  }

  Widget workspace()=>LayoutBuilder(builder:(context,box){
    if(!showAnalysis)return artwork();
    // Preserve the usual compact rail at 100% text. Give magnified
    // labels and numeric readouts more room before falling back to a
    // full-width inspector; never squeeze the proof below 640 logical px.
    final scale=MediaQuery.textScalerOf(context).scale(14)/14;
    final railWidth=300.0+180.0*(scale-1).clamp(0.0,1.0);
    if(box.maxWidth>=640+railWidth)return Row(children:[
      Expanded(child:artwork()),
      SizedBox(key:const ValueKey('compare-analysis-rail'),width:railWidth,
        height:double.infinity,child:inspector()),
    ]);
    return Column(children:[
      Expanded(child:artwork()),
      SizedBox(key:const ValueKey('compare-analysis-bottom'),
        height:math.min(250.0,box.maxHeight*.40),width:double.infinity,child:inspector()),
    ]);
  });

  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr('Compare')),actions:[
          IconButton(key:const ValueKey('compare-focus'),isSelected:quietCanvas,
            tooltip:tr(quietCanvas?'Exit focus view':'Focus view'),
            icon:_StudioIcon(quietCanvas?Icons.close_fullscreen:Icons.center_focus_strong),
            onPressed:()=>setState(()=>quietCanvas=!quietCanvas)),
      PopupMenuButton<bool>(key:const ValueKey('compare-detach'),tooltip:tr('Detach comparison snapshot'),
        enabled:!detaching,icon:const _StudioIcon(Icons.open_in_new),onSelected:detach,
        itemBuilder:(_)=>[
          PopupMenuItem(value:false,child:Text(tr('Detach comparison snapshot'))),
          PopupMenuItem(value:true,child:Text(tr('Detach comparison to another display'))),
        ]),
    ]),
    body:SafeArea(child:LayoutBuilder(builder:(context,box)=>Column(children:[
      // A wrapped toolbar can exceed the available height at magnified
      // text sizes. Scroll its commands independently and preserve artwork.
      ConstrainedBox(constraints:BoxConstraints(maxHeight:math.max(1.0,box.maxHeight*.5)),
        child:SingleChildScrollView(child:SizedBox(width:double.infinity,child:Material(
        key:const ValueKey('compare-toolbar'),color:Theme.of(context).colorScheme.surfaceContainerLow,
        child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:_WinSpace.micro),
          child:Wrap(alignment:WrapAlignment.start,crossAxisAlignment:WrapCrossAlignment.center,
            spacing:_gap,runSpacing:_gap,children:[
          PopupMenuButton<_DesktopCompareMode>(key:const ValueKey('compare-mode'),
            tooltip:tr('Comparison layout'),initialValue:mode,
            onSelected:(value)=>setState((){mode=value;divider=.5;}),
            itemBuilder:(_)=>[for(final value in modes)
              PopupMenuItem(value:value,child:Text(tr(modeLabels[value.index])))],
            child:Padding(padding:const EdgeInsets.all(8),
              child:Row(mainAxisSize:MainAxisSize.min,children:[
                const _StudioIcon(Icons.view_column_outlined),const SizedBox(width:8),
                Flexible(child:Text(tr(modeLabels[mode.index]))),const _StudioIcon(Icons.arrow_drop_down)]))),
          PopupMenuButton<int>(key:const ValueKey('compare-zoom'),
            tooltip:tr('Zoom presets'),onSelected:(value)=>setZoom(value==0?null:value/100),
            itemBuilder:(_)=>[PopupMenuItem(value:0,child:Text(tr('Fit'))),
              for(final percent in presets)PopupMenuItem(value:percent,child:Text('$percent%'))],
            child:Padding(padding:const EdgeInsets.all(8),child:Row(mainAxisSize:MainAxisSize.min,children:[
              Flexible(child:Text(physicalSize?tr('Physical size'):magnification==null?tr('Fit'):'${(magnification!*100).round()}%')),const _StudioIcon(Icons.arrow_drop_down)]))),
          TextButton(key:const ValueKey('compare-fit'),onPressed:()=>setZoom(null),child:Text(tr('Fit'))),
          TextButton(key:const ValueKey('compare-100'),onPressed:()=>setZoom(1),child:const Text('100%')),
          Tooltip(message:tr(physicalCalibration==null?'Calibrate physical size with a ruler first.':'Physical size'),
            child:FilterChip(showCheckmark:highContrast,key:const ValueKey('compare-physical'),label:Text(tr('Physical size')),
              selected:physicalSize,onSelected:calibratingPhysical?null:(value){
                if(value)unawaited(enablePhysicalSize());else setZoom(null);
              })),
          IconButton(key:const ValueKey('compare-physical-calibrate'),
            tooltip:tr('Calibrate physical size'),icon:const _StudioIcon(Icons.straighten),
            onPressed:calibratingPhysical?null:calibratePhysical),
          FilterChip(showCheckmark:highContrast,key:const ValueKey('compare-analysis-toggle'),label:Text(tr('Analysis')),
            selected:showAnalysis,onSelected:(_)=>toggleAnalysis()),
          if(!showAnalysis&&visibility!=allPigments)
            TextButton(onPressed:()=>setPigmentVisibility(allPigments),child:Text(tr('Show all pigments'))),
          FilterChip(showCheckmark:highContrast,key:const ValueKey('compare-navigator-toggle'),label:Text(tr('Navigator')),
            selected:showNavigator,onSelected:(value)=>setState((){
              showNavigator=value;
              if(value)quietCanvas=false;
            })),
        ])))))),
      if(physicalChanged||physicalSize&&physicalCalibration!=null)
        ConstrainedBox(constraints:BoxConstraints(maxHeight:box.maxHeight*.16),
          child:SingleChildScrollView(child:physicalChanged?
            Text(tr('Monitor or display scaling changed. Calibrate again.'),
              key:const ValueKey('compare-physical-invalidated'),textAlign:TextAlign.center):
            Text('${physicalCalibration!.panelWidthMm.toStringAsFixed(1)} × ${physicalCalibration!.panelHeightMm.toStringAsFixed(1)} mm · ${tr('Ruler calibrated')}',key:const ValueKey('compare-physical-size'),
              textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall))),
      Expanded(child:workspace()),
      ConstrainedBox(constraints:BoxConstraints(maxHeight:box.maxHeight*.18),
        child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.fromLTRB(12,2,12,8),
          child:Text(tr('Scroll to zoom · Drag either view to pan · Double-click for 100%'),
            textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall)))),
    ]))));
}

class _DesktopCompareClip extends CustomClipper<Rect> {
  final double fraction;
  final bool vertical;
  const _DesktopCompareClip(this.fraction,this.vertical);
  @override Rect getClip(Size size)=>Rect.fromLTWH(0,0,
    vertical?size.width:size.width*fraction,vertical?size.height*fraction:size.height);
  @override bool shouldReclip(covariant _DesktopCompareClip oldClipper)=>
    fraction!=oldClipper.fraction||vertical!=oldClipper.vertical;
}

class _DesktopHistogram extends CustomPainter {
  final DesktopProofRaster raster;
  final bool luminance;
  final Color foreground;
  const _DesktopHistogram(this.raster,this.luminance,this.foreground);
  @override void paint(Canvas canvas,Size size){
    if(size.isEmpty)return;
    final series=luminance?[raster.luminance]:[raster.red,raster.green,raster.blue];
    final colours=luminance?[foreground]:[const Color(0xffed5252),const Color(0xff35aa67),const Color(0xff4e8fff)];
    int maximum=1;
    for(final bins in series)for(final n in bins)maximum=math.max(maximum,n);
    final scale=math.log(1+maximum);
    final grid=Paint()..color=foreground.withOpacity(.15)..strokeWidth=1;
    for(int i=0;i<=4;i++){
      final y=size.height*i/4;
      canvas.drawLine(Offset(0,y),Offset(size.width,y),grid);
    }
    canvas.save();
    canvas.clipRect(Offset.zero&size);
    for(int channel=0;channel<series.length;channel++){
      final bins=series[channel],path=Path();
      for(int i=0;i<bins.length;i++){
        final x=(i+.5)*size.width/256;
        final y=size.height*(1-math.log(1+bins[i])/scale);
        if(i==0)path.moveTo(x,y);else path.lineTo(x,y);
      }
      final fill=Path.from(path)..lineTo(size.width,size.height)..lineTo(0,size.height)..close();
      canvas.drawPath(fill,Paint()..color=colours[channel].withOpacity(.15));
      canvas.drawPath(path,Paint()..color=colours[channel]..style=PaintingStyle.stroke..strokeWidth=1.3);
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _DesktopHistogram old)=>
    old.raster!=raster||old.luminance!=luminance||old.foreground!=foreground;
}

class _DesktopPigmentCoverage extends StatelessWidget{
  static const names=['Black','White','Yellow','Red','Blue','Green'];
  static const colours=[Color(0xff242424),Color(0xfff5f5f5),Color(0xffe9c938),
    Color(0xffd94640),Color(0xff3558bc),Color(0xff31935f)];
  final List<int> counts;
  const _DesktopPigmentCoverage(this.counts);
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(tr('Six-pigment coverage'),key:const ValueKey('compare-pigment-coverage'),
      style:Theme.of(context).textTheme.titleSmall),
    const SizedBox(height:6),
    ClipRRect(borderRadius:BorderRadius.circular(4),child:SizedBox(height:12,child:Row(children:[
      for(int i=0;i<6;i++)if(counts[i]>0)Expanded(flex:counts[i],child:ColoredBox(color:colours[i])),
    ]))),
    const SizedBox(height:6),
    for(int i=0;i<6;i++)_EndpointCount(names[i],counts[i],1200*1600,colours[i]),
    Text(tr('From the approved wire raster, not the simulated colours.'),
      style:highContrast?Theme.of(context).textTheme.bodyMedium:
        Theme.of(context).textTheme.bodySmall?.copyWith(color:Theme.of(context).colorScheme.onSurfaceVariant)),
  ]);
}

class _EndpointCount extends StatelessWidget{
  final String label;
  final int count,total;
  final Color colour;
  const _EndpointCount(this.label,this.count,this.total,this.colour);
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(vertical:2),
    child:Row(children:[
      Container(width:12,height:12,decoration:BoxDecoration(color:colour,
        border:Border.all(color:Theme.of(context).colorScheme.outline),borderRadius:BorderRadius.circular(2))),
      const SizedBox(width:_WinSpace.related),Expanded(child:Text(tr(label))),
      const SizedBox(width:_WinSpace.related),
      Text('${(count*100/total).toStringAsFixed(1)}%',textDirection:TextDirection.ltr,
        style:Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontWeight:FontWeight.w600,fontFeatures:const [ui.FontFeature.tabularFigures()])),
    ]));
}

class _DesktopSampleReadout extends StatelessWidget{
  final String title;
  final DesktopProofSample sample;
  const _DesktopSampleReadout(this.title,this.sample);
  @override Widget build(BuildContext context){
    final lab=sample.lab;
    final numbers=Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontFeatures:const [ui.FontFeature.tabularFigures()]);
    return Padding(padding:const EdgeInsets.only(top:_WinSpace.related),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(width:28,height:28,decoration:BoxDecoration(
        color:Color.fromARGB(255,sample.red,sample.green,sample.blue),
        borderRadius:BorderRadius.circular(4),border:Border.all(color:Theme.of(context).colorScheme.outline))),
      const SizedBox(width:8),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr(title),style:Theme.of(context).textTheme.titleSmall),
        const SizedBox(height:_WinSpace.micro),
        SelectableText('RGB ${sample.red}, ${sample.green}, ${sample.blue}',
          textDirection:TextDirection.ltr,style:numbers),
        SelectableText('Lab D65 ${lab.$1.toStringAsFixed(1)}, ${lab.$2.toStringAsFixed(1)}, ${lab.$3.toStringAsFixed(1)}',
          textDirection:TextDirection.ltr,style:numbers),
      ])),
    ]));
  }
}


/// A user measures the exact distance between two drawn end marks. No OS
/// resolution or assumed monitor density is used as a physical measurement.
class _PhysicalCalibrationDialog extends StatefulWidget {
  final String monitor;
  final double dpr;
  const _PhysicalCalibrationDialog({required this.monitor,required this.dpr});
  @override State<_PhysicalCalibrationDialog> createState()=>_PhysicalCalibrationDialogState();
}
class _PhysicalCalibrationDialogState extends State<_PhysicalCalibrationDialog> {
  final length=TextEditingController(),diagonal=TextEditingController();
  final rulerKey=GlobalKey();
  double? measuredWidth;
  double? rulerSpan(){
    final width=rulerKey.currentContext?.size?.width;
    return width==null?null:math.max(0.0,width-8);
  }
  double? number(String input)=>double.tryParse(input.trim().replaceAll(',','.'));
  @override void dispose(){length.dispose();diagonal.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,box){
      final theme=Theme.of(context),colors=theme.colorScheme;
      // Constrain the form before the AlertDialog's intrinsic measurement.
      // Both DesktopFormDialog branches reserve these same horizontal
      // insets, so the ruler's explicit span fits the real content width.
      final available=box.maxWidth-MediaQuery.viewInsetsOf(context).horizontal-
        2*_WinSpace.panel-2*_WinSpace.group;
      final formWidth=math.min(340.0,math.max(0.0,available));
      final ruler=math.min(240.0,math.max(0.0,formWidth-8));
      final result=measuredWidth==ruler?DesktopPhysicalCalibration.measure(
        monitor:widget.monitor,dpr:widget.dpr,logicalRulerPixels:ruler,
        measuredMm:number(length.text)??double.nan,activeDiagonalInches:number(diagonal.text)??double.nan):null;
      return DesktopFormDialog(title:tr('Calibrate physical size'),width:formWidth,
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(tr('Measure the distance between the end marks with a physical ruler.'),style:theme.textTheme.bodyMedium),
        const SizedBox(height:_WinSpace.panel),
        Center(child:DecoratedBox(decoration:BoxDecoration(
          color:colors.surfaceContainerLow,borderRadius:_desktopPanelRadius),
          child:SizedBox(key:const ValueKey('compare-physical-ruler'),
            width:ruler+8,height:32,child:CustomPaint(key:rulerKey,painter:_PhysicalRulerPainter(colors.onSurface))))),
        const SizedBox(height:_WinSpace.group),
        TextField(key:const ValueKey('compare-physical-measured'),controller:length,
          keyboardType:const TextInputType.numberWithOptions(decimal:true),
          decoration:InputDecoration(labelText:tr('Measured length (mm)')),
          onChanged:(_)=>setState(()=>measuredWidth=rulerSpan())),
        const SizedBox(height:_WinSpace.related),
        TextField(key:const ValueKey('compare-physical-diagonal'),controller:diagonal,
          keyboardType:const TextInputType.numberWithOptions(decimal:true),
          decoration:InputDecoration(labelText:tr('Active panel diagonal (inches)')),
          onChanged:(_)=>setState((){})),
        const SizedBox(height:_WinSpace.related),
        Text(tr('Enter the viewable 3:4 panel diagonal, excluding the bezel. No device size is assumed.'),
          style:theme.textTheme.bodySmall?.copyWith(color:highContrast?colors.onSurface:colors.onSurfaceVariant)),
        if(length.text.isNotEmpty&&diagonal.text.isNotEmpty&&result==null)Padding(
          padding:const EdgeInsets.only(top:_WinSpace.micro),
          child:Text(tr('Check measurements or measure the ruler again.'),style:theme.textTheme.bodySmall?.copyWith(color:colors.error))),
        const SizedBox(height:_WinSpace.group),
        // Keep the action with the ruler-dependent validity calculation.
        // Both buttons remain in the same scrolling form on short windows.
        Wrap(alignment:WrapAlignment.end,spacing:_WinSpace.related,runSpacing:_WinSpace.related,children:[
          FilledButton(key:const ValueKey('compare-physical-apply'),
            onPressed:result==null?null:(){
              if(rulerSpan()==ruler)Navigator.pop(context,result);
              else setState(()=>measuredWidth=null);
            },
            child:Text(tr('Use physical size'))),
          TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr('Cancel'))),
        ]),
      ]),actions:const []);
    });
}
class _PhysicalRulerPainter extends CustomPainter {
  final Color color;
  const _PhysicalRulerPainter(this.color);
  @override void paint(Canvas canvas,Size size){
    final paint=Paint()..color=color..strokeWidth=1.5;
    final y=size.height/2;
    canvas.drawLine(Offset(4,y),Offset(size.width-4,y),paint);
    for(final x in [4.0,size.width-4])canvas.drawLine(Offset(x,y-11),Offset(x,y+11),paint);
  }
  @override bool shouldRepaint(covariant _PhysicalRulerPainter old)=>color!=old.color;
}
