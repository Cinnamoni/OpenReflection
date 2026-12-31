part of 'main.dart';

// Isolated audition route: its previews never mutate the editor, history or
// native full-resolution transfer buffer. Only Apply returns a renderer ID.
class _Audition extends StatefulWidget {
  final _OptionBrowser browser;
  const _Audition(this.browser);
  @override State<_Audition> createState()=>_AuditionState();
}
class _AuditionState extends State<_Audition>{
  late int selected;
  int? previous;
  bool get compareDither=>!_desktop&&browser.pro&&browser.category=='Dither';
  late List<int> ids;
  final textures=_ProofTextures();
  final thumbs=<int,Future<Uint8List?>>{};
  late Future<_ProofFrame?> mainPreview;
  bool openingCatalogue=false;
  bool? desktopList;
  final ScrollController strip=ScrollController(),wideControls=ScrollController();
  final TransformationController view=TransformationController();
  final proofViewKey=GlobalKey();
  _OptionBrowser get browser=>widget.browser;
  String name(int id)=>browser.label(id);
  @override void initState(){
    super.initState();
    selected=browser.selected;
    final available=browser.availableIds;
    final stars=browser.shelf?.read('stars/${browser.category}')??[];
    final recents=browser.shelf?.read('recent/${browser.category}')??[];
    ids=<int>{if((!browser.quickProfile&&!compareDither)||available.contains(selected))selected,for(final n in [...stars,...recents])
      ...available.where((i)=>browser.names[i]==n),...available}.toList();
    // Preserve the selected legacy ID in Pro Edit, but never surface it
    // as an audition choice in Quick Edit.
    ids=ids.where((i)=>i>=0&&i<browser.names.length&&browser.names[i]!=''&&
      !_archived(browser.catalog,browser.category,browser.names[i])).toList();
    if(!ids.contains(selected))selected=ids.first;
    mainPreview=selectedPreview(selected);
  }
  Future<_ProofFrame?> selectedPreview(int id)=>textures.request(
    compareDither?'inkProof':'optionPreview','audition',
    {...browser.settings(id),'previewWidth':compareDither?1200:600});
  Future<Uint8List?> preview(int id,int width)async{
    try{
      final bytes=await bridge.invokeMethod<Uint8List>('optionPreview',
        {...browser.settings(id),'previewWidth':width});
      return bytes==null||bytes.isEmpty?null:bytes;
    }catch(_){return null;}
  }
  void select(int id){
    if(selected==id)return;
    setState((){
      previous=selected;
      selected=id;
      if(!compareDither)view.value=Matrix4.identity();
      mainPreview=selectedPreview(id);
    });
  }
  Future<void> catalogue()async{
    bool canPresent(){
      final life=WidgetsBinding.instance.lifecycleState;
      return mounted&&(life==null||life==AppLifecycleState.resumed||life==AppLifecycleState.detached)&&
        ModalRoute.isCurrentOf(context)==true;
    }
    if(openingCatalogue||!canPresent())return;
    setState(()=>openingCatalogue=true);
    try{
      try{await bridge.invokeMethod<void>('closeOptions');}
      catch(_){
        if(canPresent())notice(context,tr('Could not open catalogue. Try again.'));
        return;
      }
      // Native cleanup can finish after Android loses foreground focus.
      // Keep the current audition and let a fresh tap reopen the catalogue.
      if(!canPresent())return;
      ModalRoute<dynamic>? route;
      final choice=await _adaptiveTool<int>(context:context,isScrollControlled:true,
        sheetAnimationStyle:browser.conserveMotion?AnimationStyle.noAnimation:_sheetMotion(context),
        useSafeArea:true,showDragHandle:true,builder:(ctx){route=ModalRoute.of(ctx);return _OptionBrowser(
          browser.category,browser.names,selected,browser.settings,catalog:browser.catalog,position:browser.position,
          shelf:browser.shelf,pro:browser.pro,shared:browser.shared,recommendation:browser.recommendation,conserveMotion:browser.conserveMotion,derivativeBase:browser.derivativeBase);});
      await route?.completed;
      if(!mounted||ModalRoute.isCurrentOf(context)!=true)return;
      setState((){thumbs.clear();if(choice!=null&&choice>=0&&choice!=selected&&(!compareDither||ids.contains(choice))){previous=selected;selected=choice;}
        mainPreview=selectedPreview(selected);if(!compareDither)view.value=Matrix4.identity();});
    }finally{if(mounted)setState(()=>openingCatalogue=false);}
  }
  @override void dispose(){
    strip.dispose();wideControls.dispose();view.dispose();textures.close();
    // Disposal is best-effort; active catalogue transitions still await cleanup.
    bridge.invokeMethod<void>('closeOptions').catchError((_){});
    super.dispose();
  }
  Widget pendingProof(int id)=>FutureBuilder<Uint8List?>(
    key:ValueKey(id),future:thumbs[id],builder:(ctx,result){
      final preview=result.data;
      final moving=!browser.conserveMotion&&_decorativeMotionEnabled(ctx);
      // A tapped filmstrip card already has a recipe-specific preview.
      // Reuse it while the large proof loads; never imply that a previous
      // option is the selected one, or request another thumbnail.
      final artwork=preview==null?null:Image.memory(preview,
        key:const ValueKey('audition-pending-art'),fit:BoxFit.contain,
        filterQuality:FilterQuality.medium,excludeFromSemantics:true,
        errorBuilder:(_,__,___)=>const SizedBox.shrink());
      return Stack(fit:StackFit.expand,children:[
        if(artwork!=null)
          // Native dither swaps retain the inspection transform while the
          // selected thumbnail loads its large proof. Keep the status pill
          // outside the viewport and leave the zoom controls locked until ready.
          if(compareDither)IgnorePointer(child:InteractiveViewer(
            transformationController:view,maxScale:8,panEnabled:false,scaleEnabled:false,
            child:artwork))else artwork,
        Align(alignment:preview==null?Alignment.center:Alignment.bottomCenter,
          child:Padding(padding:const EdgeInsets.all(8),child:Semantics(liveRegion:true,
            child:Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),
              decoration:BoxDecoration(color:surface,borderRadius:BorderRadius.circular(20),
                border:Border.all(color:_hairline)),
              child:Row(mainAxisSize:MainAxisSize.min,children:[
                ExcludeSemantics(child:SizedBox.square(dimension:18,child:moving?
                  const CircularProgressIndicator(key:ValueKey('audition-pending-indicator'),strokeWidth:2):
                  const _StudioIcon(Icons.hourglass_empty_rounded,key:ValueKey('audition-pending-indicator'),size:18))),
                const SizedBox(width:8),
                Flexible(child:Text(tr('Preparing…'),style:Theme.of(ctx).textTheme.bodySmall)),
              ]))))),
      ]);
    });
  // Measure the same two-line caption treatment for every eligible option.
  // The proof and thumbnails must not move simply because a name wraps.
  double captionHeight(BuildContext context,TextStyle style,double width){
    final measure=TextPainter(textDirection:Directionality.of(context),
      locale:Localizations.maybeLocaleOf(context),textScaler:MediaQuery.textScalerOf(context),
      maxLines:2,ellipsis:'…',textHeightBehavior:DefaultTextStyle.of(context).textHeightBehavior);
    var height=0.0;
    for(final id in ids){
      measure.text=TextSpan(text:name(id),style:DefaultTextStyle.of(context).style.merge(style));
      measure.layout(maxWidth:math.max(1.0,width));
      height=math.max(height,measure.height);
    }
    measure.dispose();
    return height.ceilToDouble();
  }
  @override Widget build(BuildContext context){
    final displayedId=selected,displayedPreview=mainPreview;
    return Scaffold(
    appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,
      centerTitle:_desktop?false:null,title:Text(tr('Try options live')),actions:[
      if(compareDither&&ids.length>1)IconButton(
        key:const ValueKey('dither-compare-swap'),
        tooltip:'${tr("Compare")} · ${name(previous??ids.firstWhere((id)=>id!=selected))}',
        onPressed:openingCatalogue?null:()=>select(previous??ids.firstWhere((id)=>id!=selected)),
        icon:const _StudioIcon(Icons.swap_horiz)),
      IconButton(tooltip:tr('Full catalogue'),onPressed:openingCatalogue?null:catalogue,icon:const _StudioIcon(Icons.grid_view_outlined))]),
    body:SafeArea(child:Padding(padding:_desktop?_WinSpace.panelInsets:const EdgeInsets.all(12),child:LayoutBuilder(builder:(context,box){
      final titleStyle=Theme.of(context).textTheme.titleMedium!;
      final tileStyle=Theme.of(context).textTheme.bodySmall!;
      final scale=MediaQuery.textScalerOf(context).scale(12)/12;
      // A short wide window is best used side by side. Reserving the
      // filmstrip below the photo can leave no proof at large text sizes.
      final listDock=_desktop&&box.maxWidth>=720;
      final wide=listDock||box.maxWidth>=520&&box.maxWidth>box.maxHeight*1.5;
      final controlsWidth=listDock?math.min(352.0,box.maxWidth*.45):wide?math.min(420.0,box.maxWidth*.57):box.maxWidth;
      final tileWidth=math.min(controlsWidth,math.min(136.0,92.0*math.max(1.0,scale)));
      final titleHeight=captionHeight(context,titleStyle,controlsWidth-(listDock?24:0));
      final tileCaption=captionHeight(context,tileStyle,tileWidth-8);
      final rowCaption=listDock?captionHeight(context,tileStyle,controlsWidth-104):0.0;
      final rowHeight=math.max(76.0,rowCaption+16);
      final stride=(listDock?rowHeight:tileWidth)+8;
      if(_desktop&&desktopList!=listDock){
        desktopList=listDock;
        WidgetsBinding.instance.addPostFrameCallback((_){
          if(!mounted||desktopList!=listDock||!strip.hasClients||!strip.position.hasContentDimensions)return;
          final index=ids.indexOf(selected),position=strip.position;
          if(index<0)return;
          final start=index*stride,end=start+stride-8;
          var target=position.pixels;
          if(start<target)target=start;
          else if(end>target+position.viewportDimension)target=end-position.viewportDimension;
          strip.jumpTo(target.clamp(position.minScrollExtent,position.maxScrollExtent).toDouble());
        });
      }
      final stripHeight=math.max(math.min(148.0,MediaQuery.sizeOf(context).height*.21),tileCaption+48);
      final duration=_visualMotionConserve(context,browser.conserveMotion)?Duration.zero:_motion(context,_Motion.fast);
      final proof=Center(key:proofViewKey,child:AspectRatio(aspectRatio:.75,child:FutureBuilder<_ProofFrame?>(
        key:ValueKey(displayedId),future:displayedPreview,builder:(_,result){
          final bytes=result.data;
          if(result.connectionState!=ConnectionState.done)return pendingProof(displayedId);
          if(bytes==null)return Center(child:TextButton.icon(onPressed:()=>setState((){mainPreview=selectedPreview(selected);}),
              icon:const _StudioIcon(Icons.refresh),label:Text(tr('Retry preview'))));
          return InteractiveViewer(transformationController:view,maxScale:8,
            child:bytes.image(fit:BoxFit.contain));
        })));
      final title=Padding(padding:const EdgeInsets.symmetric(vertical:8),child:SizedBox(height:titleHeight,
        width:double.infinity,child:Align(alignment:_desktop?AlignmentDirectional.centerStart:Alignment.center,
          child:Text(name(displayedId),maxLines:2,textAlign:_desktop?TextAlign.start:TextAlign.center,
            overflow:TextOverflow.ellipsis,style:titleStyle))));
      void move(int step){
        if(ids.isEmpty||openingCatalogue)return;
        final index=(ids.indexOf(selected)+step).clamp(0,ids.length-1).toInt();
        select(ids[index]);
        if(strip.hasClients)strip.jumpTo((index*stride).clamp(0.0,strip.position.maxScrollExtent).toDouble());
      }
      final filmstrip=_toolKeys(ListView.separated(
        key:_desktop?const ValueKey('windows-audition-options'):null,
        controller:strip,scrollDirection:listDock?Axis.vertical:Axis.horizontal,itemCount:ids.length,
        separatorBuilder:(_,__)=>listDock?const SizedBox(height:8):const SizedBox(width:8),itemBuilder:(_,index){
          final id=ids[index];
          final artwork=FutureBuilder<Uint8List?>(future:thumbs.putIfAbsent(id,()=>preview(id,120)),
            builder:(_,result)=>result.data!=null?Image.memory(result.data!,fit:BoxFit.contain):
              _StudioIcon(result.connectionState==ConnectionState.done?Icons.broken_image_outlined:Icons.image_outlined));
          return SizedBox(key:_desktop?ValueKey('windows-audition-option-$id'):null,
            width:listDock?null:tileWidth,height:listDock?rowHeight:null,
            child:Semantics(selected:id==selected,button:true,
            child:Material(animationDuration:duration,
              color:listDock?(id==selected?Theme.of(context).colorScheme.secondaryContainer:Theme.of(context).colorScheme.surface):
                id==selected?_lilacWash:_interactive,
              shape:RoundedRectangleBorder(borderRadius:_desktop?_desktopPanelRadius:_cardRadius,side:BorderSide(
                color:id==selected?_accentInk:_hairline,width:id==selected?2:1)),clipBehavior:Clip.antiAlias,
              child:InkWell(onHover:_desktop?(hover){if(hover&&!openingCatalogue)select(id);}:null,onTap:()=>select(id),
                child:listDock?Padding(padding:const EdgeInsets.all(_WinSpace.related),child:Row(children:[
                  SizedBox(width:56,height:rowHeight-16,child:artwork),
                  const SizedBox(width:_WinSpace.related),
                  Expanded(child:Text(name(id),maxLines:2,overflow:TextOverflow.ellipsis,style:tileStyle)),
                ])):Column(children:[
                  Expanded(child:artwork),
                  Padding(padding:const EdgeInsets.all(4),child:SizedBox(height:tileCaption,
                    width:tileWidth-8,child:Center(child:Text(name(id),maxLines:2,
                      overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,style:tileStyle)))),
                ])))));
        }),{
          const SingleActivator(LogicalKeyboardKey.arrowLeft):()=>move(-1),
          const SingleActivator(LogicalKeyboardKey.arrowRight):()=>move(1),
          if(listDock)...{
            const SingleActivator(LogicalKeyboardKey.arrowUp):()=>move(-1),
            const SingleActivator(LogicalKeyboardKey.arrowDown):()=>move(1),
          },
          const SingleActivator(LogicalKeyboardKey.enter):()async{
            final frame=await displayedPreview;
            if(mounted&&frame!=null&&!openingCatalogue&&selected==displayedId&&
                identical(mainPreview,displayedPreview)&&ModalRoute.isCurrentOf(context)==true)Navigator.pop(context,displayedId);
          },
        });
      final actions=Row(children:[
        Expanded(child:OutlinedButton(onPressed:()=>Navigator.pop(context),child:Text(tr('Cancel')))),
        const SizedBox(width:8),
        Expanded(child:FutureBuilder<_ProofFrame?>(future:displayedPreview,builder:(_,result)=>FilledButton(
          onPressed:!openingCatalogue&&result.connectionState==ConnectionState.done&&result.data!=null?(){
            // An enabled action may still be painted when the next option
            // is selected or the full catalogue starts opening.
            if(!mounted||openingCatalogue||selected!=displayedId||
                !identical(mainPreview,displayedPreview)||ModalRoute.isCurrentOf(context)!=true)return;
            Navigator.pop(context,displayedId);
          }:null,
          child:Text(tr('Apply'))))),
      ]);
      if(listDock)return Row(children:[
        Expanded(child:proof),
        const SizedBox(width:_WinSpace.panel),
        SizedBox(width:controlsWidth,child:DecoratedBox(
          key:const ValueKey('windows-audition-dock'),
          decoration:BoxDecoration(color:Theme.of(context).colorScheme.surface,
            border:BorderDirectional(start:BorderSide(color:Theme.of(context).colorScheme.outlineVariant))),
          child:Padding(padding:_WinSpace.panelInsets,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            title,const SizedBox(height:_WinSpace.related),
            Expanded(child:Scrollbar(controller:strip,child:filmstrip)),
            const SizedBox(height:_WinSpace.related),const Divider(height:1),
            const SizedBox(height:_WinSpace.related),actions,
          ])))),
      ]);
      if(wide)return Row(children:[
        Expanded(child:proof),
        const SizedBox(width:12),
        SizedBox(width:controlsWidth,child:Column(children:[
          Expanded(child:LayoutBuilder(builder:(context,available){
            // Keep the action row visible; if a very short window cannot
            // contain the complete controls, scroll only the title and strip.
            return Scrollbar(controller:wideControls,thumbVisibility:true,child:
              SingleChildScrollView(controller:wideControls,primary:false,child:Column(children:[
                title,
                SizedBox(height:math.max(tileCaption+48,
                  math.min(148.0,available.maxHeight-titleHeight-16)),child:filmstrip),
              ])));
          })),
          const SizedBox(height:8),actions,
        ])),
      ]);
      return Column(children:[
        Expanded(child:proof),title,SizedBox(height:stripHeight,child:filmstrip),
        const SizedBox(height:8),actions,
      ]);
    }))));
  }
}
