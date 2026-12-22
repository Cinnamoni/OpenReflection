part of 'main.dart';

const _sections=['Frame','Looks','Color','Dither','Adjust'];

String? unavailableControl(String key,String method,{bool pc=false,bool texture=false}){
  if(!pc&&method=='Official'&&const ['Strength','Edges','Edge damping','Sharpening','Sharpness','Adaptive sharpening','Smart strength'].contains(key)){
    return 'Calibrated Floyd–Steinberg uses 100% strength without damping or sharpening.';
  }
  switch(key){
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
    if(!fixedOfficial){
      if(key=='Edges'&&values['Edge damping']==0)return 'Enable edge damping first';
      if((key=='Sharpness'||key=='Adaptive sharpening')&&values['Sharpening']==0)return 'Enable sharpening first';
    }
    return unavailableControl(key,method,pc:values['PC-98']==1,texture:values['Texture']!=0);
  }

  List<String> commands(String group)=>switch(group){
    'Frame'=>['Border','Lanczos3'],
    'Looks'=>['Profile',if(officialDefaults(catalog)!=null)'Official','Saved looks',if(proEdit)...['Filter','Texture','Texture mix']],
    'Color'=>['Color',if(values['Color']!=0)tableBrightnessKey(values['Color']!.toInt()),'Saturation','OLED lift',if(proEdit)...['Mixer',...details.keys.skip(7)]],
    'Dither'=>['Dither',if(reason('Edge damping')==null||fixedOfficial)'Edge damping','Sharpening',if((method=='Silk'||method=='Adaptive Gradients')&&values['PC-98']!=1)'Softness',if(method=='Kuwahara + Jarvis'&&values['PC-98']!=1)'Smoothing','Strength',if(method=='Adaptive'&&values['PC-98']!=1)'Shadow cutoff',if(!proEdit&&values['PC-98']!=1&&const ['Fingerprint','Fractal Adaptive','Fractal Miniature'].contains(method))'Pattern size',if(proEdit)...['Edges','Smart strength','Pattern size','PC-98','Pixel size']],
    'Adjust'=>['Brightness','Contrast','Saturation','Sharpness','Adaptive sharpening','Clarity',
      if(proEdit)...['Selective','Exposure','S-curve','Lab range','Text protection']],
    _=>[],
  };

  String railName(String key)=>!proEdit&&key=='Looks'?tr('Profile'):
      !proEdit&&key=='Dither'?tr('Dithering'):sectionName(key);

  void selectSection(String name){
    if(section!=name)HapticFeedback.selectionClick();
    setState((){
      if(name=='Frame')resetInspection();
      if(name=='Adjust'){adjust='Brightness';sliderSection='Adjust';}
      tab=name=='Looks'?'Profile':name;
    });
  }

  Future<void> editorMenu(String group)async{
    if(const ['Looks','Color','Dither'].contains(group)){
      await editorOptions(group);
      return;
    }
    final general=group=='Tools';
    final items=general?['Edit mode','Send','History','Auto preferences',if(advanced&&method=='Adaptive'&&values['PC-98']!=1&&catalog['Profile'][values['Profile']]!='Manga'&&values['Strength']!>0)'Shadow inspection',if(catalog['frameLauncher']==true)'Open Reflection Frame',if(proEdit)...['Lab','Simulation',if(advanced)'Report'],'Reset']:[...commands(group),if(const ['Looks','Color','Dither'].contains(group))'Try options live','Reset section'];
    final selection=await showModalBottomSheet<String>(context:context,showDragHandle:true,sheetAnimationStyle:_sheetMotion(context),
      useSafeArea:true,backgroundColor:surface,builder:(ctx)=>SafeArea(child:ListView(
        shrinkWrap:true,padding:const EdgeInsets.fromLTRB(12,0,12,12),children:[
          Padding(padding:const EdgeInsets.fromLTRB(4,0,4,12),
            child:Text(railName(group),style:Theme.of(ctx).textTheme.titleLarge)),
          for(final key in items)Builder(builder:(_){
            final help=reason(key);
            if(key=='Edge damping'||key=='Sharpening'){
              return SwitchListTile(title:Text(tr(key)),value:finishSwitch(key),
                subtitle:fixedOfficial&&key=='Sharpening'?Text(tr('Calibrated Floyd–Steinberg uses 100% strength without damping or sharpening.')):null,
                onChanged:fixedOfficial?null:(_)=>Navigator.pop(ctx,key));
            }
            final disabled=(key=='Send'&&(!ready||analysing||openingTransfer))||help!=null||(!ready&&const ['Official','Open Reflection Frame','Lab','History','Mixer','Selective','Report','Shadow inspection'].contains(key));
            final detail=help??(key=='Edit mode'?(proEdit?'Switch to Quick Edit':'Switch to Pro Edit'):
                key=='Official'?'Reset all edits and framing. Uses the verified table with OpenReflection rendering.':
                key=='Open Reflection Frame'?'Choose the original photo there to use the manufacturer’s renderer.':
                key=='Report'?'Rendering diagnostics':null);
            final label=isTableBrightness(key)?'Table brightness':key=='Edit mode'?(proEdit?'Pro Edit':'Quick Edit'):key=='Color'?'Color calibration':
              key=='Dither'?'Dithering method':key=='Official'?'Reflection Original':key;
            final changed=modified(key);
            final active=key==tab||tab=='Adjust'&&key==adjust;
            return Padding(padding:const EdgeInsets.symmetric(vertical:3),child:ListTile(
              onLongPress:sliders.containsKey(key)?()=>helpFor(key):null,
              selected:active&&!disabled,selectedTileColor:_lilacWash,selectedColor:_accentInk,
              tileColor:disabled?_primaryText.withAlpha(20):_interactive,enabled:!disabled,
              leading:Icon(categories[key]??(switch(key){
                'Send'=>Icons.nfc_outlined,'Edit mode'=>Icons.tune_outlined,'Saved looks'=>Icons.bookmarks_outlined,
                'Official'=>Icons.photo_filter_outlined,'Open Reflection Frame'=>Icons.open_in_new_outlined,
                'Reset'=>Icons.restart_alt_outlined,_=>Icons.linear_scale_outlined,
              }),color:disabled?_secondaryText:_accentInk),
              title:Text(!proEdit&&_simpleTitles.containsKey(key)?sectionName(key):tr(label)),subtitle:detail==null?(disabled?Text(tr('Wait for the preview')):null):Text(tr(detail)),
              trailing:Row(mainAxisSize:MainAxisSize.min,children:[
                if(changed)const _ChangeDot(active:false),
                Icon(disabled?Icons.info_outline:active?Icons.check_circle_outlined:Icons.chevron_right,color:disabled?_secondaryText:_accentInk),
              ]),
              onTap:disabled?null:()=>Navigator.pop(ctx,key)));
          }),
        ])));
    if(!mounted||selection==null)return;
    switch(selection){
      case 'Edge damping':case 'Sharpening':
        final enable=!finishSwitch(selection);
        change({selection:enable?1:0,
          if(enable&&selection=='Sharpening'&&values['Sharpness']==0&&values['Adaptive sharpening']==0)
            'Adaptive sharpening':5,
          if(enable&&selection=='Edge damping'&&(values['Edges']??-1)<=0)'Edges':70});
        return;
      case 'Send':await sendDirect();return;
      case 'Edit mode':
        final next=!proEdit;
        try{
          await bridge.invokeMethod('setting',{'key':'proEdit','value':next});
          if(mounted)setState((){
            proEdit=next;
            if(!next&&(tab=='Texture'||tab=='Filter'||tab=='Adjust')){
              tab='Adjust';sliderSection='Adjust';adjust='Brightness';
            }
          });
        }catch(e){error(e);}
        return;
      case 'Official':
        final preset=officialDefaults(catalog);
        if(preset!=null){
          remember();
          values=preset;
          tab='Color';
          render(immediate:true);
        }
        return;
      case 'Open Reflection Frame':
        try{
          if(await bridge.invokeMethod<bool>('openFrame')!=true&&mounted)notice(context,tr('Reflection Frame is unavailable.'));
        }catch(e){error(e);}
        return;
      case 'Lab':await laboratory();return;
      case 'History':await timeline();return;
      case 'Simulation':await simulation();return;
      case 'Auto preferences':await configureAuto();return;
      case 'Shadow inspection':
        await openPage<void>(context,ShadowInspector(settings:{...values}));return;
      case 'Report':await report();return;
      case 'Saved looks':await looks();return;
      case 'Try options live':
        setState(()=>tab=group=='Looks'?'Profile':group);
        await browse(audition:true);return;
      case 'Mixer':await mixer();return;
      case 'Selective':await local();return;
      case 'Reset section':resetSection(group);return;
      case 'Reset':change(defaults);return;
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
    return Row(children:[
      Expanded(child:stale?TextButton(onPressed:()=>editorMenu(group),
        child:Text(tr(reason(adjust)??'Choose a setting'))):tools()),
      IconButton(tooltip:'${railName(group)} options',onPressed:()=>editorMenu(group),
        icon:Icon(Icons.tune_outlined,color:_accentInk)),
    ]);
  }

  Widget sectionBar()=>LayoutBuilder(builder:(ctx,box){
    final labelHeight=MediaQuery.textScalerOf(ctx).scale(14);
    final wide=box.maxWidth<335||labelHeight>14.5||norwegian;
    double width(String key){
      if(wide)return math.max(94.0,labelHeight*6.4);
      if(proEdit)return box.maxWidth/5;
      return box.maxWidth*(key=='Dither' ? 0.24 : key=='Color' ? 0.21 : 0.55/3);
    }
    final activeWidth=width(section);
    final start=_sections.takeWhile((key)=>key!=section).fold(0.0,(sum,key)=>sum+width(key));
    return ColoredBox(color:surface,child:SizedBox(
      height:railHeight(context),
      child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Stack(children:[
        AnimatedPositionedDirectional(duration:_motion(ctx,_Motion.fast),curve:Curves.easeOutCubic,
          start:start+2,top:6,bottom:6,width:activeWidth-4,
          child:DecoratedBox(decoration:BoxDecoration(color:_lilacWash,
            border:Border.all(color:_accentInk),borderRadius:BorderRadius.circular(16)))),
        Row(children:[
        for(final key in _sections)SizedBox(width:width(key),child:Padding(
          padding:const EdgeInsets.symmetric(horizontal:2,vertical:6),
          child:Semantics(selected:key==section,child:TextButton(
            style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:1),
              minimumSize:const Size(48,60),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),
              backgroundColor:Colors.transparent,
              foregroundColor:key==section?_accentInk:_primaryText),
            onLongPress:()=>helpFor(key),onPressed:()=>selectSection(key),
            child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
              SizedBox(width:42,child:Stack(alignment:Alignment.center,children:[
                AnimatedScale(scale:key==section?1.08:1,duration:_motion(ctx,_Motion.fast),
                  curve:Curves.easeOutBack,child:Icon(categories[key],size:23)),
                if(modified(key))Positioned(right:0,top:0,child:_ChangeDot(active:key==section)),
              ])),
              const SizedBox(height:4),
              Flexible(child:Text(railName(key),textAlign:TextAlign.center,
                style:const TextStyle(fontSize:14,height:1.1,fontWeight:FontWeight.w600))),
            ]))))),
      ]),]))));
  });
}

