part of 'main.dart';

const _sections=['Frame','Looks','Color','Dither','Adjust'];

String? unavailableControl(String key,String method,{bool pc=false,bool texture=false}){
  if(!pc&&method=='Official'&&const ['Strength','Edges','Edge damping','Sharpening','Sharpness','Adaptive sharpening','Smart strength'].contains(key)){
    return 'Calibrated Floyd–Steinberg uses 100% strength without damping or sharpening.';
  }
  switch(key){
    case '1-bit ink':return !pc&&binaryInkDither(method)?null:'Choose 1-bit Colour first';
    case '1-bit threshold':
    case 'Invert 1-bit':return !pc&&binaryThresholdDither(method)?null:'Choose 1-bit Colour first';
    case 'Texture mix':return texture?null:'Select a texture first';
    case 'Pixel size':return pc?null:'Enable PC-98 first';
    case 'Smart strength':return !pc&&(experimentalDithers.contains(method)||const ['Adaptive','Adaptive ordered','Adaptive Gradients','Silk'].contains(method))
        ?null:'Choose Regional Diffusion, Adaptive Screen, Gradient Diffusion or Silk Diffusion';
    case 'Pattern size':return !pc&&const ['Honeycomb','Sakura','Star Tone','Fingerprint','Fractal Adaptive','Fractal Miniature'].contains(method)
        ?null:'Choose a geometric, fingerprint or mosaic screen';
    case 'Edge damping':
    case 'Edges':
      if(pc)return 'Turn off PC-98 first';
      if(!const ['Riemersma','Heckbert','Burkes','Dot Diffusion','Direct Search'].contains(method)&&!RegExp(r'^(Silk|Adaptive|Floyd|Kuwahara|Serpentine|Spectra Ostromoukhov|Atkinson|Stucki|Sierra|Gradient|OKLab|Profile)').hasMatch(method)){
        return 'Choose a method with edge protection';
      }
      return null;
    case 'Strength':return !pc&&method=='No Dithering'?'Dithering is off':null;
  }
  return null;
}

extension _Navigation on _StudioState {
  String get section=>switch(tab){
    'Profile'||'Filter'||'Texture'=>'Looks',
    'Adjust'=>sliderSection,
    _=>tab,
  };
  String get method=>options('Dither')[values['Dither']!.toInt()] as String;
  bool get fixedOfficial=>method=='Official'&&values['PC-98']!=1;
  bool finishSwitch(String key){
    if(fixedOfficial)return false;
    if(key=='Sharpening')return values[key]!=0&&
        ((values['Sharpness']??0)>0||(values['Adaptive sharpening']??0)>0);
    if(values[key]==0)return false;
    if(values[key]==1)return true;
    final edge=values['Edges']??-1;
    return method.startsWith('Adaptive')||method=='Silk'||(edge>=0?edge>0:
        const ['People','Nature','Anime'].contains(catalog['Profile'][values['Profile']]));
  }
  String? reason(String key){
    if(key=='Ideal softening'&&(values['Color']!=41||method!='Skipper Balanced'||values['PC-98']==1))return 'Choose Skipper Quality first';
    if(!fixedOfficial){
      if(key=='Edges'&&values['Edge damping']==0)return 'Enable edge damping first';
      if((key=='Sharpness'||key=='Adaptive sharpening')&&values['Sharpening']==0)return 'Enable sharpening first';
    }
    return unavailableControl(key,method,pc:values['PC-98']==1,texture:values['Texture']!=0);
  }

  List<String> commands(String group)=>switch(group){
    'Frame'=>['Border','Lanczos3'],
    'Looks'=>['Profile','Saved looks',if(proEdit)...['Filter','Texture','Texture mix']],
    'Color'=>['Color',if(values['Color']!=0)tableBrightnessKey(values['Color']!.toInt()),'Saturation','OLED lift',if(proEdit)...['Mixer',...details.keys.skip(7)]],
    'Dither'=>['Dither',if(reason('1-bit ink')==null)'1-bit ink',if(reason('1-bit threshold')==null)...['1-bit threshold','Invert 1-bit'],if(reason('Edge damping')==null||fixedOfficial)'Edge damping','Sharpening',if((method=='Silk'||method=='Adaptive Gradients')&&values['PC-98']!=1)'Softness',if(method=='Kuwahara + Jarvis'&&values['PC-98']!=1)'Smoothing','Strength',if(values['Color']==41&&method=='Skipper Balanced'&&values['PC-98']!=1)'Ideal softening',if(method=='Adaptive'&&values['PC-98']!=1)'Shadow cutoff',if(!proEdit&&values['PC-98']!=1&&const ['Fingerprint','Fractal Adaptive','Fractal Miniature'].contains(method))'Pattern size',if(proEdit)...['Edges','Smart strength','Pattern size','PC-98','Pixel size']],
    'Adjust'=>['Brightness','Contrast','Saturation','Sharpness','Adaptive sharpening','Clarity',
      if(proEdit)...['Selective','Exposure','S-curve','Lab range','Text protection']],
    _=>[],
  };

  String railName(String key)=>!proEdit&&key=='Looks'?tr('Profile'):
      !proEdit&&key=='Dither'?tr('Dithering'):sectionName(key);

  void rememberAdjustment(){
    if(_desktop||tab!='Adjust')return;
    if(memoryProject!=project){adjustmentMemory.clear();memoryProject=project;}
    adjustmentMemory[(proEdit,sliderSection)]=adjust;
  }

  bool get inlineAdjustments=>const ['Brightness','Contrast','Saturation'].contains(adjust)&&!_desktop&&section=='Adjust'&&tab=='Adjust'&&
      MediaQuery.textScalerOf(context).scale(16)<=16.5&&!highContrast&&
      MediaQuery.sizeOf(context).width>=320;

  Widget adjustmentShortcuts({bool omitActive=false})=>SizedBox(height:48,child:Row(
    mainAxisSize:omitActive?MainAxisSize.min:MainAxisSize.max,
    mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
      for(final entry in const {
        'Brightness':Icons.brightness_6_outlined,
        'Contrast':Icons.contrast,
        'Saturation':Icons.water_drop_outlined,
      }.entries)if(!omitActive||entry.key!=adjust)IconButton(
        key:ValueKey('adjust-shortcut-${entry.key}'),
        tooltip:sectionName(entry.key),isSelected:adjust==entry.key,
        icon:_StudioIcon(entry.value,color:adjust==entry.key?_accentInk:_secondaryText),
        onPressed:autoLocked||dragging||reason(entry.key)!=null?null:
          ()=>setState((){adjust=entry.key;rememberAdjustment();})),
    ]));

  void selectSection(String name){
    if(autoLocked||(!_desktop&&sliderPointer&&dragging))return;
    if(section!=name&&_decorativeMotionEnabled(context))_studioHaptic();
    setState((){
      rememberAdjustment();
      if(name=='Frame')resetInspection();
      final saved=memoryProject==project?adjustmentMemory[(proEdit,name)]:null;
      if(!_desktop&&saved!=null&&commands(name).contains(saved)&&sliders.containsKey(saved)&&reason(saved)==null){
        tab='Adjust';sliderSection=name;adjust=saved;return;
      }
      if(name=='Adjust'){adjust='Brightness';sliderSection='Adjust';}
      tab=name=='Looks'?'Profile':name;
    });
  }

  Future<void> switchEditorMode()async{
    if(_desktop||autoLocked||switchingEditorMode||(!_desktop&&sliderPointer&&dragging))return;
    switchingEditorMode=true;
    final next=!proEdit;
    try{
      await bridge.invokeMethod('setting',{'key':'proEdit','value':next});
      if(mounted)setState((){
        rememberAdjustment();
        proEdit=next;
        if(!next&&(tab=='Texture'||tab=='Filter'||tab=='Adjust')){
          tab='Adjust';sliderSection='Adjust';adjust='Brightness';
        }
        if(!_desktop&&tab=='Adjust'&&sliderSection=='Adjust'){
          final saved=adjustmentMemory[(next,'Adjust')];
          adjust=saved!=null&&commands('Adjust').contains(saved)&&
              sliders.containsKey(saved)&&reason(saved)==null?saved:'Brightness';
        }
      });
    }catch(e){error(e);}
    finally{switchingEditorMode=false;}
  }

  List<String> get editorToolItems=>[
    if(!_desktop)'Edit mode','Send','History','Auto preferences',
    if(advanced&&method=='Adaptive'&&values['PC-98']!=1&&
        catalog['Profile'][values['Profile']]!='Manga'&&values['Strength']!>0)'Shadow inspection',
    if(proEdit)...['Lab','Simulation',if(advanced)'Report'],
    'Reset',if(!_desktop)'Settings',
  ];

  bool toolDisabled(String key)=>(key=='Send'&&(!ready||analysing||openingTransfer))||
    (key=='Report'&&openingReport)||(key=='Auto preferences'&&savingAutoPreferences)||
    reason(key)!=null||(!ready&&const ['Lab','History','Mixer','Selective','Report','Shadow inspection'].contains(key));

  Future<void> editorMenu(String group)async{
    if(autoLocked)return;
    if(_desktop&&group!='Tools'){
      await openDesktopOptions(group);
      return;
    }
    if(const ['Looks','Color','Dither'].contains(group)){
      await editorOptions(group);
      return;
    }
    final general=group=='Tools';
    if(!_desktop&&menuProject!=project){
      menuProject=project;
      menuPositions=PageStorageBucket();
    }
    final menuKey='editor-menu-$proEdit-$group';
    final items=general?editorToolItems:[...commands(group),if(const ['Looks','Color','Dither'].contains(group))'Try options live','Reset section'];
    final sourceProject=project;
    ModalRoute<dynamic>? menuRoute;
    Widget menu(BuildContext ctx){
        menuRoute=ModalRoute.of(ctx);
        final list=SafeArea(child:ListView(
        key:_desktop||general?null:PageStorageKey<String>(menuKey),
        shrinkWrap:true,padding:const EdgeInsets.fromLTRB(12,0,12,12),children:[
          Padding(padding:const EdgeInsets.fromLTRB(4,0,4,12),
            child:Text(railName(group),style:Theme.of(ctx).textTheme.titleLarge)),
          if(_desktop&&general&&options('Profile').any((name)=>_legacyProfiles.contains(name)))
            CheckboxListTile(title:Text(tr('Legacy profiles')),value:includeLegacyProfiles,
              onChanged:(_)=>Navigator.pop(ctx,'Legacy profiles')),
          for(final key in items)Builder(builder:(_){
            if(!_desktop&&key=='Settings'){
              return ExpansionTile(key:const ValueKey('editor-settings-links'),
                leading:const _StudioIcon(Icons.settings_outlined),title:Text(tr('Settings')),
                children:[
                  for(final page in [_SettingsCategory.editor,_SettingsCategory.tables,
                      _SettingsCategory.camera,_SettingsCategory.appearance,_SettingsCategory.frame])
                    ListTile(leading:_StudioIcon(page.icon),title:Text(tr(page.title)),
                      onTap:()=>Navigator.pop(ctx,'settings/${page.name}')),
                ]);
            }
            final help=reason(key);
            if(key=='Edge damping'||key=='Sharpening'){
              return SwitchListTile(title:Text(tr(key)),value:finishSwitch(key),
                subtitle:fixedOfficial&&key=='Sharpening'?Text(tr('Calibrated Floyd–Steinberg uses 100% strength without damping or sharpening.')):null,
                onChanged:fixedOfficial?null:(_)=>Navigator.pop(ctx,key));
            }
            final disabled=toolDisabled(key);
            final detail=help??(key=='Edit mode'?(proEdit?'Switch to Quick Edit':'Switch to Pro Edit'):
                key=='Report'?(openingReport?'Preparing…':'Rendering diagnostics'):
                key=='Auto preferences'&&savingAutoPreferences?'Saving…':null);
            final label=isTableBrightness(key)?'Table brightness':key=='Edit mode'?(proEdit?'Pro Edit':'Quick Edit'):key=='Color'?'Color calibration':
              key=='Dither'?'Dithering method':key;
            final changed=modified(key);
            final active=key==tab||tab=='Adjust'&&key==adjust;
            return Padding(padding:const EdgeInsets.symmetric(vertical:3),child:ListTile(
              onLongPress:sliders.containsKey(key)?()=>helpFor(key):null,
              selected:active&&!disabled,selectedTileColor:_lilacWash,selectedColor:_accentInk,
              tileColor:disabled?_primaryText.withAlpha(20):_interactive,enabled:!disabled,
              leading:_StudioIcon(categories[key]??(switch(key){
                'Send'=>Icons.nfc_outlined,'Edit mode'=>Icons.tune_outlined,'Saved looks'=>Icons.bookmarks_outlined,
                'Reset'=>Icons.restart_alt_outlined,_=>Icons.linear_scale_outlined,
              }),color:disabled?_secondaryText:_accentInk),
              title:Text(!proEdit&&_simpleTitles.containsKey(key)?sectionName(key):tr(label)),subtitle:detail==null?(disabled?Text(tr('Wait for the preview')):null):Text(tr(detail)),
              trailing:Row(mainAxisSize:MainAxisSize.min,children:[
                if(changed)const _ChangeDot(active:false),
                _StudioIcon(disabled?Icons.info_outline:active?Icons.check_circle_outlined:Icons.chevron_right,color:disabled?_secondaryText:_accentInk),
              ]),
              onTap:disabled?null:()=>Navigator.pop(ctx,key)));
          }),
          if(general)Wrap(spacing:6,children:[
            for(final key in (proEdit?['Looks','Color','Dither','Adjust']:['Frame','Looks','Adjust']))
              ActionChip(avatar:_StudioIcon(categories[key],size:18),label:Text(railName(key)),
                onPressed:()=>Navigator.pop(ctx,'jump/$key')),
            if(!proEdit)ActionChip(avatar:const _StudioIcon(Icons.auto_awesome,size:18),label:Text(tr('Auto')),
              onPressed:ready?()=>Navigator.pop(ctx,'jump/Auto'):null),
          ]),
        ]));
        return _desktop||general?list:PageStorage(bucket:menuPositions,child:list);
    }
    final selection=await (_desktop?
      _desktopToolDialog<String>(context,menu,conserveMotion:motionConserve,width:500):
      showModalBottomSheet<String>(context:context,showDragHandle:true,
        sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
        useSafeArea:true,backgroundColor:surface,builder:menu));
    if(!mounted||selection==null||autoLocked)return;
    // Dedicated tools replace the outgoing menu. Wait for its exit
    // before opening another sheet or page, without stacking moving
    // controls or continuing against a different photo.
    if(selection.startsWith('jump/')){
      await menuRoute?.completed;
      if(!mounted||!editing||project!=sourceProject||autoLocked||!foreground||ModalRoute.isCurrentOf(context)!=true)return;
      final key=selection.substring(5);
      if(key=='Auto'){if(ready)await smartAuto();}else{selectSection(key);}
      return;
    }
    if(selection.startsWith('settings/')||const ['Edit mode','History','Simulation','Auto preferences','Lab','Shadow inspection','Report','Selective'].contains(selection)){
      await menuRoute?.completed;
      if(!mounted||!editing||!foreground||project!=sourceProject||autoLocked||returningHome||
          openingTransfer||finishingEditor||picking||ModalRoute.isCurrentOf(context)!=true)return;
    }
    if(selection.startsWith('settings/')){
      await studio(destination:selection.substring(9));
      return;
    }
    await runEditorAction(selection,group,menuRoute:menuRoute);
  }

  Future<void> runEditorAction(String selection,String group,{ModalRoute<dynamic>? menuRoute})async{
    switch(selection){
      case 'Edge damping':case 'Sharpening':
        final enable=!finishSwitch(selection);
        change({selection:enable?1:0,
          if(enable&&selection=='Sharpening'&&values['Sharpness']==0&&values['Adaptive sharpening']==0)
            'Adaptive sharpening':5,
          if(enable&&selection=='Edge damping'&&(values['Edges']??-1)<=0)'Edges':70});
        return;
      case 'Send':await sendDirect(menuExit:menuRoute?.completed);return;
      case 'Legacy profiles':rememberDesktopGroup('Legacy',!includeLegacyProfiles);return;
      case 'Edit mode':
        // Keep the outgoing Tools sheet in its original Quick/Pro palette.
        // The route has fully exited before revealing the new controls.
        await switchEditorMode();
        return;
      case 'Lab':await laboratory();return;
      case 'History':await timeline();return;
      case 'Simulation':await simulation();return;
      case 'Auto preferences':await configureAuto();return;
      case 'Shadow inspection':
        await openPage<void>(context,ShadowInspector(settings:{...values},lightweight:motionConserve),conserveMotion:motionConserve,sideTransition:true);return;
      case 'Report':await report();return;
      case 'Saved looks':await looks();return;
      case 'Try options live':
        setState(()=>tab=group=='Looks'?'Profile':group);
        await browse(audition:true);return;
      case 'Mixer':await mixer();return;
      case 'Selective':await local();return;
      case 'Reset section':resetSection(group);return;
      case 'Reset':change(resetPhotoDefaults(catalog));return;
      case 'Profile':case 'Filter':case 'Texture':case 'Color':case 'Dither':
        setState(()=>tab=selection);
        await browse();return;
      default:
        setState((){sliderSection=group;adjust=selection;tab='Adjust';});
    }
  }

  Widget optionsBar(){
    final group=section;
    final stale=tab=='Adjust'&&(reason(adjust)!=null||!commands(group).contains(adjust));
    return Row(textDirection:_desktop?null:_androidControlDirection,children:[
      Expanded(child:stale?TextButton(onPressed:()=>editorMenu(group),
        child:Text(tr(reason(adjust)??'Choose a setting'))):tools()),
      IconButton(tooltip:'${railName(group)} options',onPressed:()=>editorMenu(group),
        icon:_StudioIcon(Icons.tune_outlined,color:_accentInk)),
    ]);
  }

  Widget sectionBar()=>LayoutBuilder(builder:(ctx,box){
    final labelHeight=MediaQuery.textScalerOf(ctx).scale(14);
    final wide=box.maxWidth<335||labelHeight>14.5||currentLanguage.locale.languageCode!='en';
    double width(String key){
      if(wide)return math.max(94.0,labelHeight*6.4);
      if(proEdit)return box.maxWidth/5;
      return box.maxWidth*(key=='Dither' ? 0.24 : key=='Color' ? 0.21 : 0.55/3);
    }
    final activeWidth=width(section);
    final start=_sections.takeWhile((key)=>key!=section).fold(0.0,(sum,key)=>sum+width(key));
    return ColoredBox(color:Colors.transparent,child:SizedBox(
      height:railHeight(context),
      child:_SectionRailViewport(selected:section,start:start,width:activeWidth,
        trackWidth:_sections.fold(0.0,(sum,key)=>sum+width(key)),viewport:box.maxWidth,
        animate:!motionConserve,child:Stack(children:[
        AnimatedPositionedDirectional(
          key:_desktop?null:ValueKey((box.maxWidth,labelHeight,wide,proEdit,Directionality.of(ctx))),
          duration:motionConserve?Duration.zero:_motion(ctx,_Motion.fast),curve:_Motion.settle,
          start:start+2,top:6,bottom:6,width:activeWidth-4,
          child:DecoratedBox(decoration:BoxDecoration(color:_lilacWash,
            border:highContrast?Border.all(color:_primaryText):null,borderRadius:_desktop?_panelRadius:_cardRadius))),
        Row(children:[
        for(final key in _sections)SizedBox(width:width(key),child:Padding(
          padding:const EdgeInsets.symmetric(horizontal:2,vertical:6),
          child:Semantics(selected:key==section,child:TextButton(
            style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:1),
              minimumSize:const Size(_target,60),shape:const RoundedRectangleBorder(borderRadius:_cardRadius),
              backgroundColor:Colors.transparent,
              foregroundColor:key==section?_accentInk:_primaryText),
            onLongPress:()=>helpFor(key),onPressed:()=>selectSection(key),
            child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
              SizedBox(width:42,child:Stack(alignment:Alignment.center,children:[
                AnimatedScale(scale:key==section?1.08:1,duration:motionConserve?Duration.zero:_motion(ctx,_Motion.fast),
                  curve:Curves.easeOutBack,child:_StudioIcon(categories[key],size:_desktop?23:24)),
                if(modified(key))PositionedDirectional(end:0,top:0,child:_ChangeDot(active:key==section)),
              ])),
              const SizedBox(height:4),
              Flexible(child:Text(railName(key),textAlign:TextAlign.center,
                style:const TextStyle(fontSize:14,height:1.1,fontWeight:FontWeight.w600))),
            ]))))),
      ]),]))));
  });
}


// Keep the selected section visible on narrow screens and with large text.
// A deliberate swipe is not a selection change and must remain undisturbed.
class _SectionRailViewport extends StatefulWidget {
  final String selected;
  final double start,width,trackWidth,viewport;
  final bool animate;
  final Widget child;
  const _SectionRailViewport({required this.selected,required this.start,
    required this.width,required this.trackWidth,required this.viewport,
    required this.animate,required this.child});
  @override State<_SectionRailViewport> createState()=>_SectionRailViewportState();
}

class _SectionRailViewportState extends State<_SectionRailViewport> {
  final scroll=ScrollController(keepScrollOffset:false);
  ({String selected,TextDirection direction,double start,double width,
    double track,double viewport})? layout;

  @override void dispose(){scroll.dispose();super.dispose();}

  void revealSelection(BuildContext context){
    final next=(selected:widget.selected,direction:Directionality.of(context),
      start:widget.start,width:widget.width,track:widget.trackWidth,
      viewport:widget.viewport);
    final previous=layout;
    if(previous==next)return;
    layout=next;
    final sameGeometry=previous!=null&&previous.direction==next.direction&&
      previous.track==next.track&&previous.viewport==next.viewport;
    final duration=widget.animate&&sameGeometry&&previous.selected!=next.selected
      ?_motion(context,_Motion.fast):Duration.zero;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||layout!=next||!scroll.hasClients||
          !scroll.position.hasContentDimensions)return;
      final position=scroll.position;
      var target=position.pixels;
      if(next.width>next.viewport||next.start<target)target=next.start;
      else if(next.start+next.width>target+next.viewport)
        target=next.start+next.width-next.viewport;
      target=target.clamp(position.minScrollExtent,position.maxScrollExtent).toDouble();
      if((target-position.pixels).abs()<=.01){
        // Stop an interrupted reveal if the new selection is already visible.
        if(sameGeometry&&previous.selected!=next.selected&&position.isScrollingNotifier.value)
          scroll.jumpTo(target);
        return;
      }
      if(duration==Duration.zero)scroll.jumpTo(target);
      else unawaited(scroll.animateTo(target,duration:duration,curve:_Motion.settle));
    });
  }

  @override Widget build(BuildContext context){
    revealSelection(context);
    return SingleChildScrollView(key:const ValueKey('editor-section-rail'),
      controller:scroll,scrollDirection:Axis.horizontal,child:widget.child);
  }
}
