part of 'main.dart';


// Keep pointer activation separate from keyboard activation. A desktop
// long press opens diagnostics and must not also start the primary action.
class _DesktopAutoGesture extends StatefulWidget{
  final VoidCallback? run,inspect;
  final Widget Function(VoidCallback?,VoidCallback?) button;
  const _DesktopAutoGesture({required this.run,required this.inspect,required this.button});
  @override State<_DesktopAutoGesture> createState()=>_DesktopAutoGestureState();
}
class _DesktopAutoGestureState extends State<_DesktopAutoGesture>{
  int? pointer;
  Timer? hold;
  bool held=false,requested=false;
  void activatePrimary(){
    if(pointer!=null){requested=true;return;}
    widget.run?.call();
  }
  void inspect(){
    if(pointer!=null){held=true;requested=false;}
    widget.inspect?.call();
  }
  void finish(int id,{bool cancelled=false}){
    if(pointer!=id)return;
    hold?.cancel();
    // The button's tap callback may arrive during pointer-up dispatch.
    // Resolve once after all recognizers have handled that same event.
    scheduleMicrotask((){
      if(!mounted||pointer!=id)return;
      final run=requested&&!held&&!cancelled;
      pointer=null;requested=false;held=false;
      if(run)widget.run?.call();
    });
  }
  @override void dispose(){hold?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>Listener(
    onPointerDown:(event){
      if(pointer!=null||(event.buttons&kPrimaryMouseButton)==0)return;
      pointer=event.pointer;held=false;requested=false;
      if(widget.inspect!=null)hold=Timer(kLongPressTimeout,(){held=true;requested=false;});
    },
    onPointerUp:(event)=>finish(event.pointer),
    onPointerCancel:(event)=>finish(event.pointer,cancelled:true),
    child:widget.button(widget.run==null?null:activatePrimary,widget.inspect==null?null:inspect));
}

// Keep the source draft and sample one nearby point in Adjust space.
// Choose a different in-range integer even when a slider starts at a limit.
Map<String,num> randomAdjustDraft(Map<String,num> draft,List<String> controls,math.Random random){
  final copy={...draft};
  void vary(String key,int low,int high,int radius){
    final original=draft[key];
    if(original==null)return;
    final value=original.round().clamp(low,high).toInt();
    final min=math.max(low,value-radius);
    final max=math.min(high,value+radius);
    final pick=min+random.nextInt(max-min);
    copy[key]=pick>=value?pick+1:pick;
  }
  const radii={'Brightness':14,'Contrast':18,'Saturation':28,'Sharpness':32,
    'Adaptive sharpening':32,'Clarity':26,'Exposure':4,'S-curve':32,'Lab range':28};
  for(final key in controls){
    if(key=='Selective'){
      // Vary existing adjustments without inventing or moving a selection.
      if((draft['@count']??0)>0){
        for(final k in ['@brightness','@contrast','@saturation'])vary(k,-60,60,15);
        vary('@feather',1,100,22);
        if(draft['@tool']==0)vary('@radius',10,320,36);
      }
    }else if(key=='Text protection'){
      copy[key]=random.nextBool()?1:0;
    }else{
      final limits=adjustments[key]??pro[key];
      if(limits!=null)vary(key,limits[0],limits[1],radii[key]??(limits[1]-limits[0]));
    }
  }
  return copy;
}

// One known change per draft. Keep local edits, frame and all other settings fixed.
Map<String,num> controlledAutoDraft(Map<String,num> base,int index,{required bool text}){
  const knobs=[('Brightness',4),('Contrast',6),('Saturation',8)];
  final (key,step)=knobs[text?0:index%knobs.length];
  final limits=adjustments[key]!;
  final value=(base[key]??limits[2]).round().clamp(limits[0],limits[1]).toInt();
  final direction=(index~/(text?1:knobs.length)).isEven?1:-1;
  final next=(value+step*direction).clamp(limits[0],limits[1]);
  final alternate=(value-step*direction).clamp(limits[0],limits[1]);
  return {...base,key:next==value?alternate:next};
}

String autoDraftKey(Map<String,num> settings)=>jsonEncode({
  for(final key in settings.keys.toList()..sort())key:settings[key],
});

// Native scene analysis also recognises historical recipes. Resolve those
// hints only for new suggestions, before applying the user's explicit locks.
Map<String,num> suggestionRecipe(Map catalog,Map<String,num> draft){
  if(catalog['archivedProfiles']==null&&catalog['archivedColors']==null)return draft;
  final profiles=catalog['Profile'] as List;
  final colours=catalog['Color'] as List;
  final name=profiles[draft['Profile']!.toInt()];
  final colour=colours[draft['Color']!.toInt()];
  if(_archived(catalog,'Profile',name)){
    if(name=='Manga'){
      return sceneRecipe(_grayscaleProfile,catalog,draft)??
        {...draft,'Profile':0,'Color':0,'Dither':0};
    }
    final replacement=switch(name){
      'Anime'||'Cel Shade'||_skipperAnime=>_animeOptimized,
      'People'||'Nature'||'Seascape'=>_photosOptimized,
      _=>_skipperRefined,
    };
    draft={...draft,'Profile':math.max(0,profiles.indexOf(replacement))};
  }
  if(_archived(catalog,'Color',colour)){
    draft={...draft,'Color':math.max(0,colours.indexOf(_skipperRefined))};
  }
  return draft;
}

// Compare methods on the exact selected Skipper table. A stale,
// unavailable or incompatible imported calibration is not a Skipper table.
List<Map<String,num>> skipperAutoDrafts(Map catalog,Map<String,num> base){
  final colours=catalog['Color'] as List? ?? const [];
  final selected=(base['Color']??0).toInt();
  if(selected<=0||selected>=colours.length||
      !(colours[selected]=='Skipper'||colours[selected]=='Imported'&&catalog['animeCameraImport']==true)){
    return [];
  }
  final drafts=<Map<String,num>>[];
  for(final name in _skipperMethods.keys){
    if(_archived(catalog,'Profile',name)||name==_skipperNightPortrait||_skipperExperimentalTables.containsKey(name)||_neonProfiles.contains(name)||_pastelProfiles.contains(name))continue; // opt-in corrections, never unsolicited Auto drafts
    final recipe=sceneRecipe(name,catalog,base);
    if(recipe!=null)drafts.add(recipe);
  }
  final official=(catalog['Dither'] as List).indexOf('Official');
  if(drafts.isNotEmpty&&official>0&&!_archived(catalog,'Profile','Anime')){
    // Reuse native Anime with calibrated Floyd–Steinberg.
    final anime=(catalog['Profile'] as List).indexOf('Anime');
    if(anime>0)drafts.add({...drafts.first,'Profile':anime,'Dither':official});
  }
  return drafts;
}

double autoNativeScore(double base,List<double> risk){
  if(risk.length!=4||risk.any((x)=>!x.isFinite))return base;
  // Shadows matter most. The separate crush check stops a solid black tile
  // from earning back all the points simply because it contains no white.
  const weights=[8.0,5.0,4.0,5.0];
  var penalty=0.0;
  for(var i=0;i<4;i++)penalty+=weights[i]*risk[i].clamp(0,1);
  return (base-penalty).clamp(0,100).toDouble();
}

const autoSpeeds=['Fast','Balanced','Thorough'];
const renderBudgets=['Power saving','Balanced','Performance'];

// Spread the limited screening budget across the original ordered pool.
// Always keep the current edit and device-specific reserved candidates.
List<int> autoScreenIds(int count,int limit,List<int> reserve){
  if(count<=limit)return List.generate(count,(i)=>i);
  final selected=reserve.where((i)=>i>=0&&i<count).take(limit).toSet();
  final rest=[for(int i=0;i<count;i++)if(!selected.contains(i))i];
  final slots=limit-selected.length;
  for(int i=0;i<slots;i++)selected.add(rest[i*rest.length~/slots]);
  return selected.toList()..sort();
}

const autoPreferences=['Balanced','Smooth','Detailed','Colourful','Natural','Night','Illustration'];
const autoLockKeys=['Color','Dither','Brightness','Saturation','Framing'];

// Lock the profile with the dither: profile defaults and monochrome indices
// do not mean the same thing across different profiles.
Map<String,num> autoLockedDraft(Map<String,num> draft,Map<String,num> original,Set<String> locks){
  final out={...draft};
  for(final key in locks){
    final keys=key=='Dither'?['Dither','Profile','PC-98','1-bit ink','1-bit threshold','Invert 1-bit']:
      key=='Framing'?_framing:key=='Color'?['Color']: [key];
    for(final k in keys){if(original.containsKey(k))out[k]=original[k]!;}
  }
  if(locks.contains('Color')){
    final key=tableBrightnessKey(original['Color']!.toInt());
    if(original.containsKey(key))out[key]=original[key]!;
  }
  return out;
}

double autoPreferenceScore(String preference,double base,List<double> criteria,{double vivid=0}){
  if(preference=='Balanced'||criteria.length!=6||criteria.any((v)=>!v.isFinite))return base;
  // Colour, gradients, detail, contrast, smoothness, neutral accuracy.
  final weights=switch(preference){
    'Smooth'=>[1,3,1,1,5,2],
    'Detailed'=>[2,1,5,3,1,1],
    'Colourful'=>[5,1,1,3,1,1],
    'Natural'=>[4,2,1,1,2,5],
    'Night'=>[2,4,1,4,3,2],
    'Illustration'=>[3,3,4,2,4,1],
    _=>[1,1,1,1,1,1],
  };
  final weighted=List.generate(6,(i)=>criteria[i].clamp(0,1)*weights[i]).reduce((a,b)=>a+b);
  final weightedScore=.55*base+.45*100*weighted/weights.reduce((a,b)=>a+b);
  // Chroma from the simulated output is normalised by ProofScore.
  if(preference=='Colourful')return .85*weightedScore+.15*100*vivid.clamp(0,1);
  return weightedScore;
}

typedef _AutoRank=({int id,double score,double smooth,double vivid,String family});
const _autoLabels=['Best score','Error diffusion','Ordered','Smoothest','Most vivid'];

// Input is sorted by fidelity. Keep that order as the tie-breaker and reserve
// one candidate from each required family when choosing the visual extremes.
List<_AutoRank> _autoPicks(List<_AutoRank> ranked){
  if(ranked.isEmpty)return [];
  final pool=ranked.skip(1).toList();
  const families=['Error diffusion','Ordered'];
  _AutoRank? extreme(double Function(_AutoRank) metric){
    _AutoRank? pick;
    for(final item in pool){
      if(families.contains(item.family)&&pool.where((v)=>v.family==item.family).length==1)continue;
      if(pick==null||metric(item)>metric(pick))pick=item;
    }
    pool.remove(pick);
    return pick;
  }
  final smooth=extreme((v)=>v.smooth);
  final vivid=extreme((v)=>v.vivid);
  return [ranked.first,
    for(final kind in families)...pool.where((v)=>v.family==kind).take(1),
    if(smooth!=null)smooth,if(vivid!=null)vivid];
}

// Reserve high fidelity, family representatives and visual extremes before
// spending the remaining budget on distinct profile/table/dither combinations.
List<int> _autoShortlist(List<_AutoRank> ranked,int limit,String Function(int) style,{Iterable<int> reserve=const []}){
  final selected=<int>{};
  void add(int id){if(selected.length<limit)selected.add(id);}
  if(ranked.isNotEmpty)add(ranked.first.id);
  // Never let specialist slots evict the current edit.
  if(ranked.any((r)=>r.id==0))add(0);
  for(final r in ranked.take(5))add(r.id);
  for(final r in _autoPicks(ranked))add(r.id);
  final available=ranked.map((r)=>r.id).toSet();
  for(final id in reserve){if(available.contains(id))add(id);}
  for(final family in ['Error diffusion','Ordered']){
    for(final r in ranked.where((r)=>r.family==family).take(2))add(r.id);
  }
  final families=<String>{};
  for(final r in ranked){if(families.add(r.family))add(r.id);}
  final styles=selected.map(style).toSet();
  for(final r in ranked){if(styles.add(style(r.id)))add(r.id);}
  for(final r in ranked)add(r.id);
  return selected.toList();
}

class _AutoResults {
  final List<_Edit> choices;
  final List<double> scores;
  final int drafts,checks;
  final String confidence;
  final List<List<double>> criteria;
  final List<String> labels;
  String scene='',identity='';
  _Edit previous={};
  List<_AutoResults> history=[];
  int selected=0;
  bool undoRecorded=false;
  _AutoResults(this.choices,this.scores,this.drafts,this.checks,{required this.criteria,this.labels=_autoLabels,this.confidence=''});
  String score(int i)=>scores.isEmpty?'—':'${scores[i].toStringAsFixed(1)}/100';
  List<int> get rankedIds=>List.generate(choices.length,(i)=>i)..sort((a,b){
    if(labels.first=='Recommended'&&a!=b){
      if(a==0)return -1;
      if(b==0)return 1;
    }
    if(scores.isEmpty)return a.compareTo(b);
    final compared=scores[b].compareTo(scores[a]);
    return compared==0?a.compareTo(b):compared;
  });
}

// Only explicit comparisons alter the six quality preferences. A bounded
// adjustment keeps a learned preference from overriding a large quality gap.
double personalAutoScore(double base,List<double>? metrics,List<double> bias){
  if(metrics==null||metrics.length!=6||bias.length!=6)return base;
  double shift=0;
  for(int i=0;i<6;i++)shift+=bias[i]*(metrics[i]-.5);
  return (base+(shift*5).clamp(-3.0,3.0)).clamp(0.0,100.0).toDouble();
}

List<double> updatedAutoBias(List<double> bias,List<double> before,List<double> after)=>
  List.generate(6,(i)=>(.85*bias[i]+.6*(after[i]-before[i])).clamp(-1.0,1.0).toDouble());

extension _AutoUI on _StudioState {
  double personalScore(double base,List<double>? metrics)=>
    learnAuto?personalAutoScore(base,metrics,autoBias):base;

  Future<void> learnSelection(_AutoResults results,int choice)async{
    if(!learnAuto||savingAutoPreferences)return;
    final before=results.criteria[results.selected],after=results.criteria[choice];
    if(before.length!=6||after.length!=6)return;
    // Native preferences store Float32 values. Use the exact persisted
    // precision in memory too, so reloading cannot expire unchanged scores.
    final next=List<double>.of(Float32List.fromList(updatedAutoBias(autoBias,before,after)));
    // The recipe applies immediately, but another analysis/refinement must
    // not mix old and newly acknowledged scoring weights in one ranking.
    setState(()=>savingAutoPreferences=true);
    try{
      if(await bridge.invokeMethod<bool>('learnAuto',{'weights':next})==true&&mounted)autoBias=next;
    }catch(_){/* A preference write must never block editing. */}
    finally{if(mounted)setState(()=>savingAutoPreferences=false);}
  }

  Future<void> configureAuto()async{
    if(autoLocked||savingAutoPreferences)return;
    bool review=reviewAuto,learn=learnAuto,reset=false;
    var preference=autoPreference,speed=autoSpeed;
    final locks={...autoLocks};
    Widget preferences(BuildContext ctx)=>StatefulBuilder(builder:(ctx,update){
      final searchFields=<Widget>[
          const SizedBox(height:12),
          DropdownButtonFormField<String>(value:preference,isExpanded:true,
            decoration:InputDecoration(labelText:tr('Optimise for'),border:const OutlineInputBorder()),
            items:[for(final name in autoPreferences)DropdownMenuItem(value:name,child:Text(tr(name)))],
            onChanged:(v){if(v!=null)update(()=>preference=v);}),
          const SizedBox(height:12),
          DropdownButtonFormField<String>(value:speed,isExpanded:true,
            decoration:InputDecoration(labelText:tr('Search depth'),border:const OutlineInputBorder()),
            items:[for(final name in autoSpeeds)DropdownMenuItem(value:name,child:Text(tr(name)))],
            onChanged:(v){if(v!=null)update(()=>speed=v);}),
          const SizedBox(height:12),
          SwitchListTile(contentPadding:EdgeInsets.zero,value:review,
            title:Text(tr('Review before applying')),
            subtitle:Text(tr('Keep the current edit until you tap Apply.')),
            onChanged:(v)=>update(()=>review=v)),
          SwitchListTile(contentPadding:EdgeInsets.zero,value:learn,
            title:Text(tr('Learn from my choices')),
            subtitle:Text(tr('Use my Auto selections on this device to adjust scores by up to 3 points.')),
            onChanged:(v)=>update(()=>learn=v)),
          if(autoBias.any((v)=>v!=0)&&!reset)
            TextButton(onPressed:()=>update(()=>reset=true),child:Text(tr('Reset learned preferences'))),
      ];
      final lockFields=<Widget>[
          Text(tr('Keep these settings'),style:Theme.of(ctx).textTheme.titleMedium),
          for(final key in autoLockKeys)CheckboxListTile(
            title:Text(tr(key=='Color'?'Colour table':key=='Dither'?'Dithering and profile':key)),
            value:locks.contains(key),onChanged:(v)=>update((){if(v==true){locks.add(key);}else{locks.remove(key);}})),
      ];
      final save=FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Save preferences')));
      final cancel=OutlinedButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel')));
      // Use the actual desktop dialog's available width, not a fixed
      // two-column layout that clips narrow windows or large accessible text.
      final columns=_desktop&&MediaQuery.sizeOf(ctx).width>=800&&
        MediaQuery.textScalerOf(ctx).scale(16)<=20;
      Widget section(Key key,List<Widget> fields)=>Column(key:key,
        crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:fields);
      return _desktop?DesktopFormDialog(title:tr('Auto preferences'),width:780,
        content:columns?Row(key:const ValueKey('windows-auto-preference-columns'),
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            Expanded(child:section(const ValueKey('windows-auto-preference-general'),searchFields)),
            const SizedBox(width:32),
            Expanded(child:Padding(padding:const EdgeInsets.only(top:12),
              child:section(const ValueKey('windows-auto-preference-locks'),lockFields))),
          ]):section(const ValueKey('windows-auto-preference-stacked'),[
            ...searchFields,const SizedBox(height:16),...lockFields]),
        actions:[cancel,save]):SafeArea(child:SingleChildScrollView(
          padding:const EdgeInsets.all(_inset),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(tr('Auto preferences'),style:Theme.of(ctx).textTheme.titleLarge),...searchFields,...lockFields,save,cancel])));
    });
    final accepted=await (_desktop?_motionActionDialog<bool>(context,preferences,conserveMotion:motionConserve):
      showModalBottomSheet<bool>(context:context,
        sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),
        useSafeArea:true,isScrollControlled:true,builder:preferences));
    if(accepted==true&&mounted){
      // Do not start another Auto analysis or a second preference write
      // while its native acknowledgement still owns the previous recipe.
      setState(()=>savingAutoPreferences=true);
      try{
        if(await bridge.invokeMethod<bool>('setAutoPreferences',{'preference':preference,'locks':locks.toList(),'speed':speed,'learn':learn,'review':review,'reset':reset})!=true)
          throw StateError(tr('Could not save preferences'));
        if(mounted)setState((){autoPreference=preference;autoLocks=locks;autoSpeed=speed;reviewAuto=review;learnAuto=learn;if(reset){autoBias=List.filled(6,0.0);frameBias=const [0,0,0];}});
      }catch(e){error(e);}
      finally{if(mounted)setState(()=>savingAutoPreferences=false);}
    }
  }

  void cancelAuto(){
    if(!analysing)return;
    autoProgressTimer?.cancel();
    setState((){autoRun++;analysing=false;autoPresentPending=false;autoRetryPending=false;autoVisualFinishing=false;});
    bridge.invokeMethod<void>('closeOptions',true);
  }

  // Reserve room for the app bar, menus, a separate tab row and body
  // insets. Short windows and hidden inspectors keep the header action.
  bool get desktopAutoDocked {
    final media=MediaQuery.of(context);
    final size=Size(media.size.width-media.padding.horizontal-12,
        media.size.height-media.padding.vertical-media.viewInsets.bottom-112);
    final scale=media.textScaler.scale(16);
    return !desktopFocusMode&&
        (DesktopWorkspaceLayout.fits(size,scale)||DesktopWorkspaceLayout.snapped(size,scale));
  }

  String get desktopAutoSummary {
    final locks=autoLocks.length==1&&currentLanguage.code=='en'?'lock':tr('locks');
    return '${tr(autoPreference)} · ${tr(autoSpeed)} · ${autoLocks.length} $locks · ${tr(reviewAuto?"Review":"Apply")}';
  }

  Widget desktopPinnedAuto(bool locked){
    final enabled=!locked&&ready&&!analysing&&!openingTransfer&&!savingAutoPreferences;
    final summary=desktopAutoSummary;
    final theme=Theme.of(context);
    final colors=theme.colorScheme;
    return Padding(key:const ValueKey('windows-pinned-auto'),
      padding:const EdgeInsets.fromLTRB(12,8,12,8),
      child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          Expanded(child:desktopCommandHint('Auto','auto',SizedBox(width:double.infinity,
            child:_DesktopAutoGesture(run:enabled?smartAuto:null,inspect:locked||autoLocked?null:timing,
              button:(run,inspect)=>TextButton(key:const ValueKey('windows-run-auto'),
                style:TextButton.styleFrom(backgroundColor:colors.primary,foregroundColor:colors.onPrimary,
                  disabledBackgroundColor:colors.onSurface.withAlpha(30)).merge(theme.filledButtonTheme.style),
                onPressed:run,onLongPress:inspect,
                child:Row(mainAxisSize:MainAxisSize.min,children:[
                  const _StudioIcon(Icons.auto_awesome_outlined,size:20),const SizedBox(width:8),
                  Flexible(child:Text(tr('Auto'))),
                ])))),enabled:enabled)),
          const SizedBox(width:8),
          IconButton(key:const ValueKey('windows-pinned-auto-settings'),
            tooltip:'${tr("Auto")} · ${tr("Settings")}',
            onPressed:locked||autoLocked||savingAutoPreferences||openingTransfer?null:configureAuto,
            icon:const _StudioIcon(Icons.settings_outlined,size:20)),
        ]),
        const SizedBox(height:4),
        Tooltip(message:summary,excludeFromSemantics:true,child:Text(summary,
          key:const ValueKey('windows-auto-summary'),maxLines:1,overflow:TextOverflow.ellipsis,
          style:Theme.of(context).textTheme.bodySmall?.copyWith(color:Theme.of(context).colorScheme.onSurfaceVariant))),
      ]));
  }

  Widget desktopAutoButton(bool denseHeader)=>LayoutBuilder(builder:(ctx,box){
    if(desktopAutoDocked&&desktopLayout.inspectorVisible)return Align(alignment:AlignmentDirectional.centerStart,
      child:desktopEditorHeaderButton(key:const ValueKey('windows-auto-preferences'),
        tooltip:tr('Auto preferences'),icon:Icons.tune_rounded,
        onPressed:autoLocked||savingAutoPreferences||openingTransfer?null:configureAuto));
    final summary=desktopAutoSummary;
    return Row(mainAxisSize:MainAxisSize.min,children:[
    Flexible(child:Tooltip(message:'${tr("Optimise for")}: ${tr(autoPreference)} · ${tr("Search depth")}: ${tr(autoSpeed)}',
      child:autoButton(denseHeader:denseHeader))),
    if(box.maxWidth>=400)...[const SizedBox(width:12),Flexible(flex:3,child:Text(summary,key:const ValueKey('windows-auto-summary'),
      style:Theme.of(ctx).textTheme.bodySmall,maxLines:1,overflow:TextOverflow.ellipsis))],
    if(box.maxWidth>=120)const SizedBox(width:8),
    if(denseHeader)desktopEditorHeaderButton(key:const ValueKey('windows-auto-preferences'),
      tooltip:tr('Auto preferences'),icon:Icons.tune_rounded,
      onPressed:autoLocked||savingAutoPreferences||openingTransfer?null:configureAuto)
    else IconButton(key:const ValueKey('windows-auto-preferences'),tooltip:tr('Auto preferences'),
      onPressed:autoLocked||savingAutoPreferences||openingTransfer?null:configureAuto,
      icon:const _StudioIcon(Icons.tune_rounded,size:19)),
  ]);});

  Widget autoButton({bool denseHeader=false})=>LayoutBuilder(builder:(ctx,box){
    if(!_desktop){
      // The editor header has a narrow, changing title slot. Measure the
      // actual translated label rather than estimating English characters.
      final label=tr('Auto');
      final labelStyle=TextButtonTheme.of(ctx).style?.textStyle
          ?.resolve(const <WidgetState>{})??Theme.of(ctx).textTheme.labelLarge!;
      final painter=TextPainter(text:TextSpan(text:label,style:labelStyle),
        textScaler:MediaQuery.textScalerOf(ctx),textDirection:Directionality.of(ctx),
        locale:Localizations.maybeLocaleOf(ctx),maxLines:1)..layout();
      final labelWidth=painter.width.ceilToDouble()+8;
      painter.dispose();
      final showLabel=box.maxWidth>=labelWidth;
      final showIcon=!showLabel||box.maxWidth>=labelWidth+23;
      final button=TextButton(key:const ValueKey('android-editor-auto'),
        onPressed:ready&&!analysing&&!openingTransfer&&!savingAutoPreferences?smartAuto:null,
        onLongPress:autoLocked?null:timing,
        style:TextButton.styleFrom(minimumSize:const Size.square(_target),padding:EdgeInsets.zero),
        child:showLabel?Row(mainAxisSize:MainAxisSize.min,children:[
          if(showIcon)...[const _StudioIcon(Icons.auto_awesome_outlined,size:18),const SizedBox(width:5)],
          Flexible(child:Text(label,style:labelStyle,maxLines:1,softWrap:false)),
        ]):Semantics(label:label,child:const ExcludeSemantics(
          child:_StudioIcon(Icons.auto_awesome_outlined,size:20))));
      return showLabel?button:Tooltip(message:label,excludeFromSemantics:true,child:button);
    }
    final style=TextButton.styleFrom(
      minimumSize:denseHeader?_WinSpace.editorButton:_desktop?null:const Size(42,48),
      visualDensity:denseHeader?VisualDensity.standard:null,padding:EdgeInsets.zero);
    final labelWidth=MediaQuery.textScalerOf(ctx).scale(42)+8;
    final wide=box.maxWidth>=labelWidth+20;
    final enabled=ready&&!analysing&&!openingTransfer&&!savingAutoPreferences;
    Widget button(Widget label)=>_DesktopAutoGesture(run:enabled?smartAuto:null,inspect:autoLocked?null:timing,
      button:(run,inspect)=>TextButton(onPressed:run,onLongPress:inspect,style:style,child:label));
    if(box.maxWidth<labelWidth)return Tooltip(message:desktopCommandTooltip('Auto','auto'),child:button(
      _StudioIcon(Icons.auto_awesome_outlined,size:denseHeader?_WinSpace.editorIcon:20)));
    return desktopCommandHint('Auto','auto',button(
      Row(mainAxisSize:MainAxisSize.min,children:[
        if(wide)...[const _StudioIcon(Icons.auto_awesome_outlined,size:18),const SizedBox(width:5)],
        Flexible(child:Text(tr('Auto'),maxLines:1)),
      ])),enabled:enabled);
  });

  double autoPanelHeight(BuildContext ctx) =>
      math.max(56.0,MediaQuery.textScalerOf(ctx).scale(15)*3.8);

  int get autoProgressPercent => (progress.clamp(0.0,1.0)*100+1e-9).floor();

  Widget autoStatus(AutoProgressVisuals motion){
    final stage=tr(autoWidth==0?'Analysing colours':autoWidth==150?'Comparing profiles':
        autoWidth==300?'Testing ink patterns':autoWidth==600?'Refining results':'Verifying finalists');
    return SizedBox(height:autoPanelHeight(context),child:Row(children:[
      const SizedBox(width:8),
      SizedBox.square(dimension:22,child:_StudioIcon(Icons.auto_awesome_outlined,
          color:_accentInk,size:19)),
      const SizedBox(width:8),
      Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,
        crossAxisAlignment:CrossAxisAlignment.start,children:[
          // As in Transfer, the instruction is readable immediately.
          // The artwork spotlight and progress sweep carry the motion,
          // rather than fading out information when the editor locks.
          Flexible(child:Semantics(key:ValueKey('auto-stage-$autoRun'),liveRegion:true,
            child:Text(stage,maxLines:2,overflow:TextOverflow.ellipsis,
              style:const TextStyle(fontSize:15,height:1.2,fontWeight:FontWeight.w700)))),
          if(_desktop)_DesktopAutoElapsed(key:ValueKey(autoRun),clock:desktopAutoClock,
            count:autoWidth==0?'':'$autoStep / $autoCount · ')
          else if(autoWidth!=0)Text('$autoStep / $autoCount',maxLines:1,
            overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodySmall?.copyWith(height:1.2)),
        ])),
      const SizedBox(width:8),
      // The displayed count follows the same animation as the bar and
      // outline; the bar's semantics still announce the actual report.
      motion.percentage(key:const ValueKey('auto-percent'),
        style:TextStyle(color:_accentInk,
          fontSize:18,fontWeight:FontWeight.w600,
          fontFeatures:const [ui.FontFeature.tabularFigures()])),
      IconButton(tooltip:tr('Cancel Auto'),onPressed:cancelAuto,
        icon:const _StudioIcon(Icons.close_outlined)),
    ]));
  }

  Widget autoBanner(_AutoResults results,AutoProgressVisuals motion){
    final i=results.selected;
    final profile=_recipeTitle(results.labels[i]);
    final animate=motion.animate&&!highContrast;
    final compact=MediaQuery.sizeOf(context).width<350||MediaQuery.textScalerOf(context).scale(16)>22;
    final canCompare=ready&&!openingAutoResults&&!savingAutoPreferences;
    // The final scoring label is replaced by a real render instruction.
    // Keep its text and controls readable; animate only the result surface.
    Widget card(double amount,Widget? child)=>Material(animationDuration:Duration.zero,
      color:highContrast?surface:Color.lerp(surface,_interactive,amount),
      shape:RoundedRectangleBorder(borderRadius:_desktop?_desktopPanelRadius:_cardRadius,
        side:BorderSide(color:highContrast?_primaryText:_accentInk.withAlpha((95*amount).round()))),
      child:child);
    final contents=SizedBox(height:autoPanelHeight(context),
        child:Row(children:[
          SizedBox(width:_desktop?_gap:10),
          SizedBox.square(dimension:22,child:!busy&&!failed&&autoCompletedRun==autoRun
            ?_OperationCheck(key:const ValueKey('auto-complete'),color:_accentInk,
                animate:motion.animate,size:22)
            :_StudioIcon(Icons.auto_awesome_outlined,color:_accentInk,size:18)),
          const SizedBox(width:8),
          Expanded(child:Semantics(liveRegion:true,child:Text(busy?tr('Applying best result'):failed?tr('Preview unavailable'):'$profile · ${results.identity==suggestionIdentity(this)?results.score(i):'—'}',
            maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w600)))),
          if(compact)IconButton(tooltip:tr('Compare'),onPressed:canCompare?()=>compareAuto(results):null,
            icon:const _StudioIcon(Icons.compare_outlined))
          else TextButton(onPressed:canCompare?()=>compareAuto(results):null,child:Text(tr('Compare'))),
          IconButton(tooltip:tr('Dismiss suggestions'),onPressed:autoLocked?null:()=>setState((){autoResults=null;autoVisualFinishing=false;}),
            icon:const _StudioIcon(Icons.close_outlined,size:19)),
        ]));
    final key=ValueKey('auto-results-$autoRun');
    return _OperationEntrance(key:key,animate:animate,child:contents,builder:card);
  }

  // Release the lock and open the ranked results exactly once, only after
  // the winning recipe's final render is ready. A background run waits
  // until the editor becomes visible again instead of pushing a hidden route.
  void presentAutoWhenReady(){
    if(!mounted||!autoPresentPending||analysing||!proofReady||!foreground||!editing)return;
    final results=autoResults,ticket=generation,run=autoRun;
    if(results==null)return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||!autoPresentPending||analysing||!proofReady||!foreground||!editing||
          generation!=ticket||autoRun!=run||!identical(autoResults,results)||
          ModalRoute.isCurrentOf(context)!=true)return;
      setState(()=>autoPresentPending=false);
      unawaited(compareAuto(results));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> compareAuto(_AutoResults results)async{
    if(!mounted||!ready||openingAutoResults||savingAutoPreferences||!editing||!identical(autoResults,results)||
        ModalRoute.isCurrentOf(context)!=true)return;
    final current=_currentSuggestionScores(results,suggestionIdentity(this));
    if(identical(savedSuggestions,results))savedSuggestions=current;
    results=current;
    setState((){autoResults=current;openingAutoResults=true;});
    var ticket=generation;
    var batch=results;
    Future<void> closePreviews()async{
      try{await bridge.invokeMethod<void>('closeOptions');}
      catch(_){/* Route cleanup must not discard a deliberate result choice. */}
    }
    // Both the mobile route return and desktop in-place Apply use the same
    // undo ownership and approved renderer. Keep the ticket current only
    // for our own render, never for an unrelated source or edit.
    bool applyChoice(int choice){
      if(!mounted||ticket!=generation||choice<0||choice>=batch.choices.length)return false;
      if(identical(batch,results)&&choice==results.selected&&mapEquals(values,results.choices[choice]))return true;
      if(!results.undoRecorded&&!mapEquals(values,batch.choices[choice])){
        remember();results.undoRecorded=true;
      }
      if(identical(batch,results))unawaited(learnSelection(results,choice));
      batch.undoRecorded=results.undoRecorded;
      batch.selected=choice;
      savedSuggestions=batch;
      values={...batch.choices[choice]};
      render();ticket=generation;
      setState(()=>autoResults=batch);
      return true;
    }
    Future<bool> applyInPlace(int choice)async{
      if(!_desktop||!mounted||ticket!=generation||!ready||savingAutoPreferences)return false;
      if(!applyChoice(choice))return false;
      // A candidate is not approved until the native final render responds.
      // Keep the workspace visible but prevent a second edit during this wait.
      final appliedTicket=ticket;
      while(mounted&&appliedTicket==generation&&busy){
        await Future<void>.delayed(const Duration(milliseconds:50));
      }
      return mounted&&appliedTicket==generation&&proofReady;
    }
    Future<void>? cleanup;
    try{
      final choice=await _adaptiveTool<int>(context:context,
        sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),useSafeArea:true,
        isScrollControlled:true,backgroundColor:surface,
        constraints:_desktop?BoxConstraints(maxWidth:MediaQuery.sizeOf(context).width):null,
        enableDrag:false,builder:(ctx)=>FractionallySizedBox(heightFactor:.96,
          widthFactor:_desktop?1:null,
          child:SafeArea(child:_Suggestions(this,results,(next)=>batch=next,
            applyInPlace:_desktop?applyInPlace:null))));
      cleanup=closePreviews();
      if(choice!=null)applyChoice(choice);
    }finally{
      await (cleanup??closePreviews());
      if(mounted)setState(()=>openingAutoResults=false);
    }
  }

  Future<void> zoomAuto(BuildContext ctx,Uint8List bytes)=>showDialog<void>(context:ctx,
    builder:(dialog)=>Dialog.fullscreen(backgroundColor:Colors.black,child:SafeArea(child:Stack(
      fit:StackFit.expand,children:[
        InteractiveViewer(maxScale:8,child:Image.memory(bytes,fit:BoxFit.contain,filterQuality:FilterQuality.none)),
        Positioned(top:6,right:6,child:IconButton.filled(tooltip:tr('Close'),
          onPressed:()=>Navigator.pop(dialog),icon:const _StudioIcon(Icons.close_outlined))),
      ]))));
}

// Comparison works on isolated exact-render proofs, not the committed edit.
class _AutoWorkspace extends StatefulWidget {
  final _AutoResults results;
  final Map catalog;
  final bool pro,conserveMotion;
  final int? initial;
  const _AutoWorkspace(this.results,this.catalog,this.pro,{this.conserveMotion=false,this.initial});
  @override State<_AutoWorkspace> createState()=>_AutoWorkspaceState();
}
class _AutoWorkspaceState extends State<_AutoWorkspace>{
  late int a,b;
  bool simulated=true;
  final textures=_ProofTextures();
  final viewport=_ProofViewport();
  final comparisonFocus=FocusNode(debugLabel:'Auto comparison shortcut focus');
  bool shortcutsRegistered=false;
  void restoreComparisonFocus(){
    if(mounted&&ModalRoute.isCurrentOf(context)==true&&comparisonFocus.context!=null)
      comparisonFocus.requestFocus();
  }
  // The pair has no text entry. Route-gate its commands rather than
  // depending on a control that may be rebuilt beneath a modal on resize.
  bool pairShortcut(KeyEvent event){
    final keys=HardwareKeyboard.instance;
    if(!_desktop||!mounted||event is! KeyDownEvent||keys.isAltPressed||keys.isControlPressed||
        keys.isMetaPressed||keys.isShiftPressed||ModalRoute.isCurrentOf(context)!=true)return false;
    switch(event.logicalKey){
      case LogicalKeyboardKey.keyS:swapPair();return true;
      case LogicalKeyboardKey.keyI:
        setState((){simulated=!simulated;refresh();});return true;
      case LogicalKeyboardKey.keyD:explain(shortcut:true);return true;
      default:return false;
    }
  }
  final slots=<String,({String key,Future<_ProofFrame?> future})>{};
  late Future<List<_ProofFrame?>> pair;
  @override void initState(){
    super.initState();if(_desktop){HardwareKeyboard.instance.addHandler(pairShortcut);shortcutsRegistered=true;}
    a=widget.initial??widget.results.selected;
    b=widget.results.rankedIds.firstWhere((id)=>id!=a);refresh();
  }
  @override void dispose(){if(shortcutsRegistered)HardwareKeyboard.instance.removeHandler(pairShortcut);
    comparisonFocus.dispose();textures.close();super.dispose();}
  Future<_ProofFrame?> proof(String slot,int id){
    final key='$id/$simulated';
    final existing=slots[slot];
    if(existing!=null&&existing.key==key)return existing.future;
    final future=textures.request('inkProof',slot,{
      ...widget.results.choices[id],'paper':simulated?1:0,
      if(simulated)'distanceSim':math.max(1,widget.results.choices[id]['distanceSim']??0)});
    slots[slot]=(key:key,future:future);
    return future;
  }
  void refresh(){pair=Future.wait([proof('a',a),proof('b',b)]);}
  void swapPair()=>setState((){final old=a;a=b;b=old;refresh();});
  String label(int id)=>'${_recipeTitle(widget.results.labels[id])} · ${widget.results.score(id)}';
  Widget selector(bool first)=>Expanded(child:Padding(padding:_desktop?EdgeInsets.zero:const EdgeInsets.symmetric(horizontal:4),
    child:DropdownButtonFormField<int>(isExpanded:true,value:first?a:b,
      itemHeight:_desktop?kMinInteractiveDimension:null,
      selectedItemBuilder:_desktop?null:(_)=>[
        for(final i in widget.results.rankedIds)if(i!=(first?b:a))
          Align(alignment:AlignmentDirectional.centerStart,child:Text(label(i),
            overflow:TextOverflow.ellipsis,maxLines:1))],
      decoration:InputDecoration(labelText:first?'A':'B',isDense:true,border:_desktop?null:const OutlineInputBorder()),
      items:[for(final i in widget.results.rankedIds)if(i!=(first?b:a))
        DropdownMenuItem(value:i,child:_desktop?Text(label(i),overflow:TextOverflow.ellipsis,maxLines:1):
          ConstrainedBox(constraints:const BoxConstraints(minHeight:_target),
            child:Align(alignment:AlignmentDirectional.centerStart,child:Text(label(i)))))],
      onChanged:(value){if(value!=null)setState((){if(first){a=value;}else{b=value;}refresh();});})));
  Widget get header=>Padding(padding:const EdgeInsets.fromLTRB(12,4,12,4),child:Column(children:[
    Row(children:[selector(true),if(_desktop)const SizedBox(width:_gap),selector(false)]),
    Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:_desktop?_gap:0,children:[
      // Keep the mode choices the same width in either state so a check
      // mark cannot reflow the header and resize the inspected artwork.
      ChoiceChip(label:Text(tr('E Ink preview')),selected:simulated,showCheckmark:false,onSelected:(_){
        if(!simulated)setState((){simulated=true;refresh();});}),
      ChoiceChip(label:Text(tr('Ink pixels')),selected:!simulated,showCheckmark:false,onSelected:(_){
        if(simulated)setState((){simulated=false;refresh();});}),
      TextButton.icon(onPressed:swapPair,
        icon:const _StudioIcon(Icons.swap_horiz),label:Text(tr('Swap'))),
    ]),
  ]));
  Future<void> explain({bool shortcut=false})async{
    const labels=['Colour accuracy','Gradients','Detail','Contrast','Smoothness','Neutral accuracy'];
    final result=widget.results;
    if(_desktop){
      // Snapshot the inspected pair. Looking at scores must not request new
      // previews, reorder candidates or mutate the approved image.
      final first=a,second=b;
      final wasPrimary=comparisonFocus.hasPrimaryFocus;
      await _motionActionDialog<void>(context,(ctx){
        final theme=Theme.of(ctx);
        final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
        final available=MediaQuery.sizeOf(ctx).width-2*_WinSpace.panel-2*_WinSpace.group;
        final sideBySide=available>=660&&scale<=1.3;
        Widget candidate(int id,String slot){
          final scores=result.criteria[id];
          return Container(key:ValueKey('windows-auto-score-breakdown-$slot'),
            padding:_WinSpace.panelInsets,
            decoration:BoxDecoration(borderRadius:_desktopPanelRadius,
              border:Border.all(color:theme.colorScheme.outlineVariant)),
            child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Text('$slot · ${label(id)}',style:theme.textTheme.titleMedium),
              const SizedBox(height:_WinSpace.micro),
              Text(_description(id),style:theme.textTheme.bodySmall?.copyWith(color:theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height:_WinSpace.panel),
              if(scores.length==labels.length)...[
                for(int i=0;i<labels.length;i++)Padding(
                  padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),
                  child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    Expanded(child:Text(tr(labels[i]),style:theme.textTheme.bodyMedium)),
                    const SizedBox(width:_WinSpace.related),
                    Text('${(100*scores[i]).round()}/100',key:ValueKey('windows-auto-score-$slot-$i'),
                      textDirection:TextDirection.ltr,style:theme.textTheme.labelMedium?.copyWith(
                        fontFeatures:const [ui.FontFeature.tabularFigures()])),
                  ])),
                const SizedBox(height:_WinSpace.related),
                Text('${tr('Highest criterion')}: ${tr(labels[scores.indexOf(scores.reduce(math.max))])} · ${tr('Lowest criterion')}: ${tr(labels[scores.indexOf(scores.reduce(math.min))])}',
                  style:theme.textTheme.bodySmall),
              ]else if(scores.isEmpty)Text(tr('Detailed scores unavailable')),
            ]));
        }
        return DesktopFormDialog(title:tr('Estimated rendering scores'),width:740,
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            if(result.confidence.isNotEmpty)...[
              Text(tr(result.confidence),style:theme.textTheme.titleSmall),
              const SizedBox(height:_WinSpace.micro),
            ],
            Text(tr('Relative estimates from the same crop, not physical measurements.'),
              style:theme.textTheme.bodyMedium),
            const SizedBox(height:_WinSpace.group),
            if(sideBySide)Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Expanded(child:candidate(first,'A')),const SizedBox(width:_WinSpace.related),
              Expanded(child:candidate(second,'B')),
            ])else...[
              candidate(first,'A'),const SizedBox(height:_WinSpace.related),candidate(second,'B'),
            ],
          ]),
          actions:[TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close')))]);
      },conserveMotion:widget.conserveMotion);
      // A compact resize can rebuild the controls while the modal owns
      // focus. Restore the comparison shortcut scope only if appropriate.
      if(mounted&&(shortcut||wasPrimary||!comparisonFocus.hasFocus)){
        restoreComparisonFocus();
        if(shortcut)WidgetsBinding.instance.addPostFrameCallback((_){
          restoreComparisonFocus();
        });
      }
      return;
    }
    await _adaptiveTool<void>(context:context,sheetAnimationStyle:_sheetMotion(context),useSafeArea:true,isScrollControlled:true,
      builder:(_)=>SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(16),child:Column(
        crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          if(result.confidence.isNotEmpty)Text(tr(result.confidence),style:Theme.of(context).textTheme.titleMedium),
          Text(tr('Estimated rendering scores'),style:Theme.of(context).textTheme.titleLarge),
          Text(tr('Relative estimates from the same crop, not physical measurements.')),
          const SizedBox(height:12),
          for(final id in [a,b])...[
            Text(label(id),style:Theme.of(context).textTheme.titleMedium),
            if(result.criteria[id].length==labels.length)
              for(int i=0;i<labels.length;i++)Padding(padding:const EdgeInsets.symmetric(vertical:4),
                child:Row(children:[Expanded(child:Text(tr(labels[i]))),
                  Text('${(100*result.criteria[id][i]).round()}/100')])),
            if(result.criteria[id].length==labels.length)
              Builder(builder:(_){
                final scores=result.criteria[id];
                final strongest=scores.indexOf(scores.reduce(math.max));
                final weakest=scores.indexOf(scores.reduce(math.min));
                return Text('${tr('Highest criterion')}: ${tr(labels[strongest])} · ${tr('Lowest criterion')}: ${tr(labels[weakest])}',
                  style:Theme.of(context).textTheme.bodySmall);
              }),
            if(result.criteria[id].isEmpty)Text(tr('Detailed scores unavailable')),
            Text(_description(id)),
            const Divider(),
          ],
        ]))));
  }
  String _description(int id){
    final e=widget.results.choices[id],c=widget.catalog;
    final profile=c['Profile'][e['Profile']];
    return [catalogDisplayName('Profile',profile),catalogDisplayName('Color',c['Color'][e['Color']]),
      recipeLabel('Dither',c[profile=='Manga'?'Mono':'Dither'][e['Dither']],c,e)].join(' · ');
  }
  @override Widget build(BuildContext context){
    final displayedPair=pair,first=a,second=b;
    final content=FutureBuilder<List<_ProofFrame?>>(
    future:displayedPair,builder:(_,snapshot){
      final bytes=snapshot.data;
      final done=snapshot.connectionState==ConnectionState.done;
      final ready=done&&bytes!=null&&bytes.every((v)=>v!=null);
      return _ProofPair.frames(ready?bytes[0]:null,ready?bytes[1]:null,label(first),label(second),
        allowSwap:false,viewport:viewport,selectionEnabled:ready,conserveMotion:widget.conserveMotion,
        desktopSideBySide:_desktop,
        stableLabels:widget.results.rankedIds.map(label).toList(),
        onRetry:done&&!ready?()=>setState((){slots.clear();refresh();}):null,
        header:header,details:TextButton.icon(key:_desktop?const ValueKey('windows-auto-pair-scores'):null,
          onPressed:()=>explain(),icon:const _StudioIcon(Icons.analytics_outlined),
          label:Text(tr('Score breakdown'))),onSelect:(i){
            // Select only the completed pair that supplied these pixels,
            // even before a changed selector or display mode repaints.
            if(!ready||!mounted||!identical(pair,displayedPair)||ModalRoute.isCurrentOf(context)!=true)return;
            Navigator.pop(context,i==0?first:second);
          });
    });
    if(!_desktop)return content;
    return Focus(focusNode:comparisonFocus,autofocus:true,skipTraversal:true,child:content);
  }
}

const frameRatings=['Looks right','Too dark','Too bright','Too grainy','Lost detail','Too saturated','Washed out'];

// Both entry points teach the same seven local ratings. Present the same
// compact, scrollable sheet and return only after it has actually exited.
Future<String?> _chooseFrameRating(BuildContext context,{required bool conserveMotion})async{
  if(_desktop)return _motionActionDialog<String>(context,(ctx)=>DesktopFormDialog(
    title:tr('Rate frame result'),width:360,
    content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      for(final label in frameRatings)...[
        if(label!=frameRatings.first)const SizedBox(height:_WinSpace.related),
        OutlinedButton(key:ValueKey('windows-frame-rating-$label'),
          style:OutlinedButton.styleFrom(alignment:AlignmentDirectional.centerStart),
          onPressed:()=>Navigator.pop(ctx,label),child:Text(tr(label))),
      ],
    ]),
    actions:[TextButton(key:const ValueKey('windows-frame-rating-cancel'),autofocus:true,
      onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]),
    conserveMotion:conserveMotion);
  ModalRoute<dynamic>? route;
  final rating=await _adaptiveTool<String>(context:context,showDragHandle:true,
    isScrollControlled:true,
    sheetAnimationStyle:conserveMotion?AnimationStyle.noAnimation:_sheetMotion(context),
    builder:(ctx){
      route=ModalRoute.of(ctx);
      return SafeArea(child:ConstrainedBox(
        constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.78),
        child:ListView(shrinkWrap:true,padding:const EdgeInsets.fromLTRB(14,0,14,12),children:[
          Padding(padding:const EdgeInsets.fromLTRB(16,0,16,8),
            child:Text(tr('Rate frame result'),style:Theme.of(ctx).textTheme.titleMedium)),
          for(final label in frameRatings)ListTile(title:Text(tr(label)),onTap:()=>Navigator.pop(ctx,label)),
        ])));
    });
  await route?.completed;
  return rating;
}

// Brightness, chroma and smoothness versus detail. A single vote is
// deliberately weak. Good results and opposite votes damp past corrections.
List<double> frameCorrections(String json){
  final bias=List.filled(3,0.0);
  double total=2,weight=1;
  try{
    final votes=jsonDecode(json) as List;
    for(final row in votes.take(24)){
      final i=frameRatings.indexOf(row['rating']);
      if(i<0)continue;
      if(i!=0){
        final axis=i<=2?0:i<=4?2:1;
        bias[axis]+=weight*((i==1||i==3||i==6)?1:-1);
      }
      total+=weight;weight*=.9;
    }
  }catch(_){return const [0,0,0];}
  return [for(final value in bias)value/total];
}

double framePreferenceShift(List<double> bias,Map<String,num> recipe,List<double>? criteria){
  if(bias.length!=3)return 0;
  final light=((recipe['Brightness']??0)/12).clamp(-1,1);
  final colour=(((recipe['Saturation']??100)-100)/20).clamp(-1,1);
  final texture=criteria!=null&&criteria.length==6?criteria[4]-criteria[2]:0;
  return (3*(light*bias[0]+colour*bias[1]+texture*bias[2])).clamp(-3,3).toDouble();
}

// These are conservative search thresholds, not calibrated probabilities.
bool autoClearLead(List<double> scores,double margin)=>
  scores.length>=3&&scores.first>=70&&scores[0]-scores[1]>=margin;

double autoVerifiedScore(double base,List<double> metrics){
  if(metrics.length==4)return autoNativeScore(base,metrics);
  if(metrics.length!=5||metrics.any((x)=>!x.isFinite))return base;
  return autoNativeScore(.75*base+.25*metrics.last.clamp(0,100),metrics.take(4).toList());
}

List<int> autoNativeCandidates(List<int> ordered,List<int> specialists,int budget){
  if(ordered.isEmpty||budget<=0)return [];
  return {ordered.first,if(ordered.contains(0))0,...ordered.take(2),
    ...specialists.where(ordered.contains),...ordered}.take(budget).toList();
}

class _DesktopAutoElapsed extends StatefulWidget{
  final Stopwatch clock;
  final String count;
  const _DesktopAutoElapsed({super.key,required this.clock,required this.count});
  @override State<_DesktopAutoElapsed> createState()=>_DesktopAutoElapsedState();
}
class _DesktopAutoElapsedState extends State<_DesktopAutoElapsed>{
  late final Timer timer;
  @override void initState(){
    super.initState();
    timer=Timer.periodic(const Duration(seconds:1),(_)=>setState((){}));
  }
  @override void dispose(){timer.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>Text('${widget.count}${widget.clock.elapsed.inSeconds} s',
    maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodySmall?.copyWith(height:1.2));
}
