part of 'main.dart';

const _optionPanelGroups=['Looks','Color','Dither'];
const _finishSwitches=['Edge damping','Sharpening','Smart strength','PC-98','Invert 1-bit'];

// Presentation only: order by visible impact, and use the same existing
// renderer capability checks. The keys and values are the existing edit keys.
Map<String,List<String>> editorOptionControls(String group,String method,{
  bool proEdit=false,bool pc=false,bool edgeDamping=false,bool sharpening=false,
  bool texture=false,int color=0,
}){
  bool available(String key)=>unavailableControl(key,method,pc:pc,texture:texture)==null;
  return switch(group){
    'Looks'=>{
      'Refine image':['Brightness','Contrast','Saturation'],
      'More adjustments':[if(sharpening&&available('Sharpness'))'Sharpness',
        if(sharpening&&available('Adaptive sharpening'))'Adaptive sharpening','Clarity'],
      'Other looks':['Saved looks',if(proEdit)...['Filter','Texture',if(texture)'Texture mix']],
    },
    'Color'=>{
      'Tone and colour':[if(color!=0&&tableLevels.containsKey(tableBrightnessKey(color)))tableBrightnessKey(color),'Saturation'],
      'Advanced colour':['OLED lift',if(proEdit)...['Mixer',...details.keys.skip(7)]],
    },
    'Dither'=>{
      'Texture and detail':[
        if(!pc&&binaryInkDither(method))'1-bit ink',
        if(!pc&&binaryThresholdDither(method))...['1-bit threshold','Invert 1-bit'],
        if(available('Strength'))'Strength',
        if(!pc&&color==41&&method=='Skipper Balanced')'Ideal softening',
        if(!pc&&method=='Adaptive')'Shadow cutoff',
        if(!pc&&const ['Silk','Adaptive Gradients'].contains(method))'Softness',
        if(!pc&&method=='Kuwahara + Jarvis')'Smoothing',
        if(available('Pattern size'))'Pattern size',
        if(available('Edge damping'))'Edge damping',
        if(edgeDamping&&available('Edges'))'Edges',
        if(available('Sharpening'))'Sharpening',
        if(sharpening&&available('Sharpness'))'Sharpness',
        if(sharpening&&available('Adaptive sharpening'))'Adaptive sharpening',
      ],
      if(proEdit)'Advanced diffusion':[
        if(available('Smart strength'))'Smart strength','PC-98',if(pc)'Pixel size',
      ],
    },
    _=>{},
  };
}

// Reuse the preset resolver instead of introducing a second set of defaults.
// This is a comparison/reset reference only; it never changes the current edit.
Map<String,num> editorProfileReference(Map catalog,Map<String,num> edit){
  final base=editorDefaults(catalog['defaultColor'] as int? ?? 40);
  final id=availableProfile(edit['Profile'],catalog);
  if(id==0)return base;
  // The compatible imported-camera exception is already part of sceneRecipe.
  if(catalog['animeCameraImport']==true&&catalog['Color'] is List){
    final imported=(catalog['Color'] as List).indexOf('Imported');
    if(imported>0&&edit['Color']==imported)base['Color']=imported;
  }
  return profileEdit(id,catalog,base);
}

extension _EditorOptions on _StudioState{
  Future<void> editorOptions(String group)async{
    // The same live editor preview remains behind the sheet. Dedicated tools
    // close it before opening their existing routes.
    final sourceProject=project;
    ModalRoute<dynamic>? panelRoute;
    Widget panel(BuildContext ctx){panelRoute=ModalRoute.of(ctx);return _EditorOptionsPanel(owner:this,initial:group);}
    final selection=await (_desktop?
      _desktopToolDialog<String>(context,panel,conserveMotion:motionConserve,width:640,fullHeight:true):
      showModalBottomSheet<String>(context:context,
        isScrollControlled:true,useSafeArea:true,showDragHandle:true,
        barrierColor:Colors.transparent,backgroundColor:surface,
        sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),builder:panel));
    if(!mounted)return;
    if(dragging)render(); // Also settle an interrupted drag on back/dismiss.
    if(selection==null)return;
    // Dedicated tools replace the panel rather than covering its exiting
    // controls with a second moving sheet or a translucent page.
    await panelRoute?.completed;
    // The outgoing sheet can finish after Android has lost foreground
    // focus. Do not open a new dedicated tool behind another application.
    if(!mounted||!foreground||!editing||project!=sourceProject||autoLocked||returningHome||
        finishingEditor||openingTransfer||picking||ModalRoute.isCurrentOf(context)!=true)return;
    await runOptionAction(selection);
  }

  Future<void> runOptionAction(String selection)async{
    switch(selection){
      case 'Saved looks':await looks();return;
      case 'Mixer':if(ready)await mixer();else notice(context,tr('Wait for the preview'));return;
      case 'Compare colours':if(ready)await compareInk();else notice(context,tr('Wait for the preview'));return;
      case 'Compare dithering methods':await desktopCompareDither();return;
      case 'Try options live':await browse(audition:true);return;
      default:return;
    }
  }
}

class _EditorOptionsPanel extends StatefulWidget{
  final _StudioState owner;
  final String initial;
  final bool docked;
  const _EditorOptionsPanel({super.key,required this.owner,required this.initial,this.docked=false});
  @override State<_EditorOptionsPanel> createState()=>_EditorOptionsPanelState();
}

class _EditorOptionsPanelState extends State<_EditorOptionsPanel>{
  _StudioState get editor=>widget.owner;
  late String group=widget.initial;
  final scrolls=<String,ScrollController>{};
  // In the compact sheet, the header and tabs scroll with each group's
  // separately keyed list. Keep the highlight state across that reparenting.
  final tabSurface=GlobalKey();
  bool opening=false;

  String memoryKey(String name)=>_desktop?name:'${editor.proEdit}/$name';

  ScrollController scrollFor(String name)=>scrolls.putIfAbsent(name,(){
    final controller=ScrollController(initialScrollOffset:editor.optionPanelOffsets[memoryKey(name)]??0,keepScrollOffset:false);
    controller.addListener((){
      if(controller.hasClients)editor.optionPanelOffsets[memoryKey(name)]=math.max(0.0,controller.offset);
    });
    return controller;
  });
  @override void initState(){
    super.initState();
    editor.settledEditRevision.addListener(refresh);
  }
  @override void dispose(){
    editor.settledEditRevision.removeListener(refresh);
    for(final controller in scrolls.values)controller.dispose();
    super.dispose();
  }

  void refresh(){if(mounted)setState((){});}
  void finishDrag(){if(editor.mounted&&editor.dragging)editor.render();}
  void selectGroup(String next){
    if(next==group||opening)return;
    finishDrag();
    editor.selectSection(next);
    setState(()=>group=next);
  }
  String groupLabel(String key)=>_optionGroupLabel(key);
  String selectionKey(String key)=>key=='Looks'?'Profile':key;
  String selectionLabel(String key)=>tr(switch(key){'Profile'=>'Profile','Color'=>'Color table','Dither'=>'Dithering method',_=>key});

  Future<void> choose(String key)async{
    if(opening)return;
    finishDrag();
    setState(()=>opening=true);
    editor.setState(()=>editor.tab=key);
    try{await editor.browse();}
    finally{if(mounted)setState(()=>opening=false);}
  }
  void action(String key){
    finishDrag();
    if(key=='Try options live')editor.setState(()=>editor.tab=selectionKey(group));
    if(widget.docked){
      unawaited(editor.runOptionAction(key));
      return;
    }
    Navigator.pop(context,key);
  }
  void change(Map<String,num> delta){
    finishDrag();
    if(delta.entries.any((e)=>editor.values[e.key]!=e.value))editor.change(delta);
    refresh();
  }
  int referenceValue(String key,Map<String,num> base){
    final range=editor.sliders[key]!;
    return (base[key]??range.last).round().clamp(range.first,range[1]).toInt();
  }
  Widget changed(String key,Map<String,num> base)=>editor.values[key]!=base[key]
    ?Padding(padding:const EdgeInsetsDirectional.only(end:6),child:Tooltip(
      message:tr('Differs from profile defaults'),child:const _ChangeDot(active:false)))
    :_desktop?const SizedBox(width:14):const SizedBox.shrink();
  Widget sectionTitle(String label)=>Padding(padding:_desktop?const EdgeInsetsDirectional.only(start:14,top:_inset,bottom:_gap):const EdgeInsets.only(top:14,bottom:4),
    child:Text(tr(label),style:Theme.of(context).textTheme.labelMedium));

  Widget optionChoice(String key,Map<String,num> base){
    final name=editor.options(key)[editor.values[key]!.toInt()] as String;
    final note=optionDescription(key,name,catalog:editor.catalog,edit:editor.values,
        derivativeBase:editor.catalog['derivativeBase'] as String?);
    return Material(color:_interactive,shape:RoundedRectangleBorder(borderRadius:_desktop?_desktopPanelRadius:_cardRadius,
      side:BorderSide(color:_hairline)),child:ListTile(key:ValueKey('option-choice-$key'),
      leading:_StudioIcon(categories[key],color:_accentInk),
      title:Text(editor.currentName(key),style:Theme.of(context).textTheme.titleMedium),
      subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(selectionLabel(key)),if(note.isNotEmpty)Text(note),
      ]),
      trailing:Row(mainAxisSize:MainAxisSize.min,children:[changed(key,base),_StudioIcon(Icons.expand_more,color:_accentInk)]),
      onTap:opening?null:()=>choose(key)));
  }

  Widget component(String key,Map<String,num> base)=>ListTile(
    key:ValueKey('option-component-$key'),contentPadding:EdgeInsets.zero,
    leading:_StudioIcon(categories[key],color:_accentInk),title:Text(selectionLabel(key)),
    subtitle:Text(editor.currentName(key)),
    trailing:Row(mainAxisSize:MainAxisSize.min,children:[changed(key,base),const _StudioIcon(Icons.chevron_right)]),
    onTap:()=>selectGroup(key));

  Widget slider(String key,Map<String,num> base){
    final range=editor.sliders[key]!,value=editor.values[key]!.round();
    final initial=referenceValue(key,base),label=editor.sectionName(key);
    final percent=isTableBrightness(key)||const ['Strength','Softness','Ideal softening','Smoothing','Adaptive sharpening',
      'Texture mix','Saturation','Contrast'].contains(key);
    String format(int v)=>key=='Edges'&&v==-1?tr('Auto'):'$v${percent?'%':''}';
    void reset()=>change({key:initial});
    final boundaryLabels=[format(range.first),format(range[1])];
    final actions=[
      Tooltip(message:'$label · ${tr('Enter value')}',child:GestureDetector(onDoubleTap:reset,
        child:TextButton(onPressed:()async{
          finishDrag();await editor.exactValue(key,defaultValue:initial);refresh();
        },style:TextButton.styleFrom(backgroundColor:_interactive,foregroundColor:_accentInk,
          shape:_desktop?null:const StadiumBorder()),child:_EditorValueLabel(format(value),boundaryLabels)))),
      IconButton(tooltip:'$label · ${tr('Reset')}',onPressed:value==initial?null:reset,
        icon:_StudioIcon(Icons.restart_alt_outlined,size:_desktop?null:20)),
      IconButton(tooltip:'$label · ${tr('Help')}',onPressed:()=>editor.helpFor(key),
        icon:_StudioIcon(Icons.info_outline,size:_desktop?null:20)),
    ];
    return Padding(key:ValueKey('option-control-$key'),padding:const EdgeInsets.symmetric(vertical:2),child:Column(children:[
      LayoutBuilder(builder:(ctx,box){
        final theme=Theme.of(ctx);
        final titleStyle=theme.textTheme.titleSmall??const TextStyle(fontSize:15);
        final valueStyle=(theme.textTheme.labelLarge??const TextStyle()).merge(
          theme.textButtonTheme.style?.textStyle?.resolve({}))
          .copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()]);
        final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
        // Reserve the larger endpoint plus generous button padding and the
        // two unchanged 48dp touch targets before letting a label share a row.
        // At ordinary scale keep the compact arrangement; at large scale
        // make room for a whole label instead of squeezing letters beside it.
        final labelWidth=_editorOneLineWidth(ctx,[label],titleStyle);
        final actionWidth=2*_target+math.max(_target,_editorOneLineWidth(ctx,boundaryLabels,valueStyle)+32);
        final stacked=(_desktop||scale>1.35)&&labelWidth+14+actionWidth+8>box.maxWidth;
        final title=Row(children:[
          SizedBox(width:14,child:changed(key,base)),
          Expanded(child:Text(label,style:titleStyle)),
        ]);
        if(stacked)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          title,const SizedBox(height:4),
          Align(alignment:_desktop||_androidControlDirection==null?AlignmentDirectional.centerEnd:
              _androidControlDirection==TextDirection.rtl?Alignment.centerLeft:Alignment.centerRight,
            child:Wrap(alignment:WrapAlignment.end,crossAxisAlignment:WrapCrossAlignment.center,children:actions)),
        ]);
        return Row(textDirection:_desktop?null:_androidControlDirection,children:[
          Expanded(child:title),Row(mainAxisSize:MainAxisSize.min,children:actions)]);
      }),
      Slider(key:ValueKey('option-slider-$key'),min:range.first.toDouble(),max:range[1].toDouble(),
        divisions:range[1]-range.first,value:value.clamp(range.first,range[1]).toDouble(),
        semanticFormatterCallback:(v)=>'$label ${format(v.round())}',
        onChanged:(v){
          final next=v.round();if(editor.autoLocked||next==editor.values[key])return;
          if(!editor.dragging)editor.beginDrag(false);
          editor.setState(()=>editor.values[key]=next);
          editor.draft(editor.interactiveWidth);refresh();
        },onChangeEnd:(_){finishDrag();refresh();}),
    ]));
  }

  Widget toggle(String key,Map<String,num> base){
    final finish=key=='Edge damping'||key=='Sharpening';
    final on=finish?editor.finishSwitch(key):editor.values[key]==1;
    return SwitchListTile(key:ValueKey('option-control-$key'),contentPadding:EdgeInsets.zero,
      title:Row(children:[changed(key,base),Flexible(child:Text(editor.sectionName(key)))]),
      value:on,onChanged:(enable)=>setToggle(key,enable));
  }
  void setToggle(String key,bool enable){
    change({key:enable?1:0,
        if(enable&&key=='Sharpening'&&editor.values['Sharpness']==0&&editor.values['Adaptive sharpening']==0)
          'Adaptive sharpening':5,
        if(enable&&key=='Edge damping'&&(editor.values['Edges']??-1)<=0)'Edges':70,
      });
  }
  Widget binaryInkPicker(Map<String,num> base){
    const colours=[Color(0xff303030),Color(0xffb04040),Color(0xffe0c040),
      Color(0xff407048),Color(0xff405880)];
    final selected=(editor.values['1-bit ink']??0).round().clamp(0,4);
    return Padding(key:const ValueKey('option-control-1-bit ink'),
      padding:const EdgeInsets.symmetric(vertical:8),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[changed('1-bit ink',base),
          Expanded(child:Text(tr('1-bit ink'),style:Theme.of(context).textTheme.titleSmall))]),
        const SizedBox(height:6),
        Wrap(spacing:8,runSpacing:_desktop?_gap:6,children:[
          for(int i=0;i<_binaryInkNames.length;i++)ChoiceChip(
            key:ValueKey('binary-ink-$i'),selected:selected==i,
            avatar:Container(width:18,height:18,decoration:BoxDecoration(
              color:colours[i],shape:BoxShape.circle,border:Border.all(color:_hairline))),
            label:Text(tr(_binaryInkNames[i])),
            onSelected:(on){if(on)change({'1-bit ink':i});}),
        ]),
        const SizedBox(height:4),
        Text(tr('White paper and one selected physical ink.'),
          style:Theme.of(context).textTheme.bodySmall),
      ]));
  }

  Widget binaryThresholdPicker(Map<String,num> base){
    final selected=(editor.values['1-bit threshold']??0).round().clamp(0,2).toInt();
    return Padding(key:const ValueKey('option-control-1-bit threshold'),
      padding:const EdgeInsets.symmetric(vertical:8),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[changed('1-bit threshold',base),
          Expanded(child:Text(tr('1-bit threshold'),style:Theme.of(context).textTheme.titleSmall))]),
        const SizedBox(height:6),
        Wrap(spacing:8,runSpacing:_desktop?_gap:6,children:[
          for(int i=0;i<_binaryThresholdNames.length;i++)ChoiceChip(
            key:ValueKey('binary-threshold-$i'),selected:selected==i,
            label:Text(tr(_binaryThresholdNames[i])),
            onSelected:(on){if(on)change({'1-bit threshold':i});}),
        ]),
        const SizedBox(height:4),
        Text(tr(_binaryThresholdTips[selected]),style:Theme.of(context).textTheme.bodySmall),
      ]));
  }

  Widget control(String key,Map<String,num> base){
    if(key=='1-bit ink')return binaryInkPicker(base);
    if(key=='1-bit threshold')return binaryThresholdPicker(base);
    if(key=='Filter'||key=='Texture')return Padding(
      padding:const EdgeInsets.symmetric(vertical:4),child:optionChoice(key,base));
    if(key=='Saved looks'||key=='Mixer')return ListTile(contentPadding:EdgeInsets.zero,
      title:Text(tr(key)),trailing:const _StudioIcon(Icons.chevron_right),onTap:()=>action(key));
    if(_finishSwitches.contains(key))return toggle(key,base);
    return slider(key,base);
  }

  Widget disclosure(String label,List<String> keys,Map<String,num> base){
    final memory='$group/$label';
    return Theme(data:Theme.of(context).copyWith(dividerColor:Colors.transparent),
      child:ExpansionTile(key:ValueKey(memory),tilePadding:EdgeInsets.zero,childrenPadding:EdgeInsets.zero,
        title:Text(tr(label),style:Theme.of(context).textTheme.titleSmall),
        initiallyExpanded:editor.optionPanelExpanded[memoryKey(memory)]??false,
        onExpansionChanged:(on)=>editor.optionPanelExpanded[memoryKey(memory)]=on,
        children:[for(final key in keys)control(key,base)]));
  }

  List<String> resetKeys(Map<String,List<String>> controls){
    final keys=controls.values.expand((v)=>v).where(editor.sliders.containsKey).toSet();
    // Also reset dependent amounts when their switches are currently off.
    if(group=='Dither'){
      if(keys.contains('Edge damping'))keys.add('Edges');
      if(keys.contains('Sharpening'))keys.addAll(['Sharpness','Adaptive sharpening']);
    }
    return keys.toList();
  }

  Widget desktopPanel(Map<String,List<String>> groups,Map<String,num> base,Map<String,int> reset){
    final enabled=editor.ready&&!editor.dragging&&!editor.busy&&!opening;
    final primary=_optionPanelGroups.contains(group);
    Widget command(String label,IconData icon,{bool available=true,Key? key})=>
      Align(alignment:AlignmentDirectional.centerStart,child:TextButton.icon(key:key,
        onPressed:enabled&&available?()=>action(label):null,
        icon:_StudioIcon(icon,size:16),label:Text(tr(label))));
    Widget property(String key){
      if(key=='Filter'||key=='Texture')return editor.desktopOptionSelector(key,enabled,showBrowser:widget.docked);
      if(key=='Saved looks'||key=='Mixer')return command(key,key=='Mixer'?Icons.color_lens_outlined:Icons.bookmarks_outlined);
      if(key=='1-bit ink'||key=='1-bit threshold'){
        final ink=key=='1-bit ink';
        return editor.desktopChoiceRow(editor.sectionName(key),DropdownButton<int>(
          isExpanded:true,isDense:true,value:editor.values[key]!.toInt(),
          items:[for(int i=0;i<(ink?5:3);i++)DropdownMenuItem(value:i,
            child:Text(tr(ink?binaryInkName(i):binaryThresholdName(i))))],
          onChanged:(v){if(v!=null)change({key:v});}));
      }
      if(_finishSwitches.contains(key)){
        final finish=key=='Edge damping'||key=='Sharpening';
        return CheckboxListTile(key:ValueKey('option-control-$key'),dense:true,
          contentPadding:_WinSpace.inspectorLabel,title:Text(editor.sectionName(key)),
          value:finish?editor.finishSwitch(key):editor.values[key]==1,
          onChanged:finish&&editor.fixedOfficial?null:(v)=>setToggle(key,v==true));
      }
      return editor.precision(key,desktopInline:true,resetValue:referenceValue(key,base));
    }
    final tabs=Wrap(spacing:4,runSpacing:4,children:[
      for(final name in _optionPanelGroups)Semantics(selected:group==name,child:TextButton(
        key:ValueKey('option-tab-$name'),style:TextButton.styleFrom(
          padding:const EdgeInsets.symmetric(horizontal:8),backgroundColor:group==name?_lilacWash:null),
        onPressed:()=>selectGroup(name),child:Text(editor.railName(name)))),
    ]);
    final header=Row(children:[
      Expanded(child:tabs),
      if(primary)IconButton(tooltip:tr('Try options live'),onPressed:enabled?()=>action('Try options live'):null,
        icon:const _StudioIcon(Icons.slideshow_outlined)),
      if(!widget.docked)IconButton(key:const ValueKey('option-done'),tooltip:tr('Close'),
        onPressed:()=>Navigator.pop(context),icon:const _StudioIcon(Icons.close)),
    ]);
    return LayoutBuilder(builder:(ctx,box){
      final compact=box.maxHeight<320||MediaQuery.textScalerOf(ctx).scale(16)>20.8;
      final list=ListView(key:ValueKey('option-panel-$group'),controller:scrollFor(group),
        padding:_WinSpace.rail,children:[
          if(compact)header,
          if(!primary)...[
            Padding(padding:_WinSpace.inspectorLabel,child:Text(editor.railName(group),
              style:Theme.of(context).textTheme.titleSmall)),
            editor.desktopSectionControls(context,!editor.dragging,inOptions:true),
          ]else editor.desktopOptionSelector(selectionKey(group),enabled,showBrowser:widget.docked),
          if(group=='Color'&&catalogOptionIds('Color',editor.catalog['Color'],catalog:editor.catalog).length>1)
            command('Compare colours',Icons.compare_outlined),
          if(group=='Dither')...[
            command('Compare dithering methods',Icons.compare_outlined,
              key:const ValueKey('windows-compare-dither-option'),
              available:desktopDitherComparisonIds(editor.catalog,editor.values).length>=2),
            if(editor.fixedOfficial)Text(tr('Calibrated Floyd–Steinberg uses 100% strength without damping or sharpening.'))
            else if(editor.method=='No Dithering'&&editor.values['PC-98']!=1)Text(tr('Dithering is off')),
          ],
          for(final entry in groups.entries)if(entry.value.isNotEmpty)
            editor.desktopGroup('Options/$group/${entry.key}',entry.key,
              [for(final key in entry.value)property(key)],
              open:!entry.key.startsWith('Advanced')&&entry.key!='More adjustments'),
          if(primary)TextButton(onPressed:reset.entries.any((e)=>editor.values[e.key]!=e.value)?()=>change(reset):null,
            child:Text(tr('Reset adjustments'))),
        ]);
      return compact?list:Column(children:[header,const Divider(height:1),Expanded(child:list)]);
    });
  }

  @override Widget build(BuildContext context){
    final base=editorProfileReference(editor.catalog,editor.values);
    final groups=editorOptionControls(group,editor.method,proEdit:editor.proEdit,
      pc:editor.values['PC-98']==1,edgeDamping:editor.finishSwitch('Edge damping'),
      sharpening:editor.finishSwitch('Sharpening'),texture:editor.values['Texture']!=0,
      color:editor.values['Color']!.toInt());
    final reset={for(final key in resetKeys(groups))key:referenceValue(key,base)};
    if(_desktop)return desktopPanel(groups,base,reset);
    final contents=<Widget>[
      optionChoice(selectionKey(group),base),
      if(group=='Looks')...[sectionTitle('Colour and dithering'),component('Color',base),component('Dither',base)],
      if(group=='Color'&&catalogOptionIds('Color',editor.catalog['Color'],catalog:editor.catalog).length>1)ListTile(contentPadding:EdgeInsets.zero,title:Text(tr('Compare colours')),
        leading:_StudioIcon(Icons.compare_outlined,color:_accentInk),trailing:const _StudioIcon(Icons.chevron_right),
        onTap:()=>action('Compare colours')),
      if(_desktop&&group=='Dither')ListTile(contentPadding:EdgeInsets.zero,
        key:const ValueKey('windows-compare-dither-option'),
        title:Text(tr('Compare dithering methods')),
        leading:_StudioIcon(Icons.compare_outlined,color:_accentInk),trailing:const _StudioIcon(Icons.chevron_right),
        enabled:editor.ready&&desktopDitherComparisonIds(editor.catalog,editor.values).length>=2,
        onTap:editor.ready&&desktopDitherComparisonIds(editor.catalog,editor.values).length>=2?
          ()=>action('Compare dithering methods'):null),
      if(group=='Dither'&&editor.fixedOfficial)Padding(padding:const EdgeInsets.symmetric(vertical:12),
        child:Text(tr('Calibrated Floyd–Steinberg uses 100% strength without damping or sharpening.'))),
      if(group=='Dither'&&editor.method=='No Dithering'&&editor.values['PC-98']!=1)
        Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Text(tr('Dithering is off'))),
      for(final entry in groups.entries)if(entry.value.isNotEmpty)...[
        if(entry.key.startsWith('Advanced')||entry.key=='More adjustments')disclosure(entry.key,entry.value,base)
        else ...[sectionTitle(entry.key),for(final key in entry.value)control(key,base)],
      ],
    ];
    final tabs=KeyedSubtree(key:tabSurface,child:_optionGroupTabs(
      selected:group,animate:!editor.motionConserve,onSelected:selectGroup));
    final actions=Row(textDirection:_desktop?null:_androidControlDirection,crossAxisAlignment:_desktop?CrossAxisAlignment.center:CrossAxisAlignment.stretch,children:[
      Expanded(child:OutlinedButton(onPressed:reset.entries.any((e)=>editor.values[e.key]!=e.value)?()=>change(reset):null,
        child:Text(tr('Reset adjustments'),textAlign:TextAlign.center))),
      const SizedBox(width:8),Expanded(child:FilledButton(key:const ValueKey('option-done'),
        onPressed:()=>Navigator.pop(context),child:Text(tr('Done')))),
    ]);
    final footer=Padding(padding:const EdgeInsets.symmetric(vertical:_gap),
      child:_desktop?actions:IntrinsicHeight(child:actions));
    final controller=scrollFor(group);
    return FractionallySizedBox(heightFactor:_desktop?1:MediaQuery.sizeOf(context).height<500 ? 0.92 : 0.69,
      child:SafeArea(top:false,child:Padding(padding:const EdgeInsets.symmetric(horizontal:_inset),child:LayoutBuilder(
        builder:(ctx,box){
          final header=Row(textDirection:_desktop?null:_androidControlDirection,children:[Expanded(child:Text('${groupLabel(group)} · ${tr('Options')}',
            style:Theme.of(context).textTheme.titleLarge)),IconButton(tooltip:tr('Try options live'),
              onPressed:()=>action('Try options live'),icon:_StudioIcon(Icons.slideshow_outlined,color:_accentInk))]);
          final compact=box.maxHeight<260||MediaQuery.textScalerOf(ctx).scale(16)>26;
          final list=ListView(key:ValueKey('option-panel-$group'),controller:controller,
            children:[if(compact)...[header,tabs],...contents,if(compact)footer]);
          return compact?list:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            header,tabs,const SizedBox(height:4),Expanded(child:list),Divider(height:1,color:_hairline),footer,
          ]);
        }))));
  }
}


// Use the same single, directional selection surface in the live option
// sheet and its read-only Help crop. The new settings are available in
// the first frame, independent of the highlight's short visual transition.
String _optionGroupLabel(String key)=>tr(switch(key){
  'Looks'=>'Profile','Color'=>'Color table',_=>'Dithering',
});

Widget _optionGroupTabs({required String selected,required bool animate,
  required ValueChanged<String> onSelected})=>LayoutBuilder(builder:(ctx,box){
  final width=box.maxWidth/_optionPanelGroups.length;
  final start=_optionPanelGroups.indexOf(selected)*width;
  return Stack(children:[
    AnimatedPositionedDirectional(
      key:_desktop?null:ValueKey((width,Directionality.of(ctx))),
      duration:animate?_motion(ctx,_Motion.fast):Duration.zero,
      curve:_Motion.settle,start:start+2,width:width-4,top:0,bottom:0,
      child:DecoratedBox(key:const ValueKey('option-tab-highlight'),
        decoration:BoxDecoration(color:_lilacWash,borderRadius:_cardRadius,
          border:highContrast?Border.all(color:_primaryText):null))),
    IntrinsicHeight(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      for(final name in _optionPanelGroups)Expanded(child:Padding(
        padding:const EdgeInsets.symmetric(horizontal:2),
        child:Semantics(selected:selected==name,child:TextButton(key:ValueKey('option-tab-$name'),
          style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:4,vertical:8),
            minimumSize:const Size.square(_target),shape:RoundedRectangleBorder(borderRadius:_desktop?_desktopPanelRadius:_cardRadius),
            backgroundColor:Colors.transparent,foregroundColor:selected==name?_accentInk:_primaryText),
          onPressed:()=>onSelected(name),child:Text(_optionGroupLabel(name),textAlign:TextAlign.center))))),
    ])),
  ]);
});
