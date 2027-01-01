part of 'main.dart';

// A saved score is valid only for the effective scoring preferences. Raw
// learned weights have no effect when learning is disabled.
String suggestionIdentity(_StudioState s)=>jsonEncode([2,s.hardware,s.catalog['autoIdentity'],
  s.catalog['derivativeBaseIdentity'],s.autoPreference,
  s.learnAuto?[for(final weight in [...s.autoBias,...s.frameBias])weight==0?0.0:weight]:List.filled(9,0.0)]);

// Keep recipes, selection and undo ownership even when the ranking expires.
_AutoResults _currentSuggestionScores(_AutoResults b,String identity){
  final past=[for(final item in b.history)_currentSuggestionScores(item,identity)];
  final valid=b.identity==identity;
  if(listEquals(past,b.history)&&(valid||b.scores.isEmpty&&b.confidence.isEmpty&&b.criteria.every((v)=>v.isEmpty)))return b;
  return _AutoResults(b.choices,valid?b.scores:[],b.drafts,b.checks,
    criteria:valid?b.criteria:[for(final _ in b.choices)<double>[]],
    labels:b.labels,confidence:valid?b.confidence:'')
    ..previous=b.previous..scene=b.scene..identity=b.identity..selected=b.selected
    ..history=past..undoRecorded=b.undoRecorded;
}

// History entries are shallow snapshots, including during a long editing session.
_AutoResults _snapshot(_AutoResults b,int selected,List<_AutoResults> history)=>
  _AutoResults(b.choices,b.scores,b.drafts,b.checks,criteria:b.criteria,labels:b.labels,confidence:b.confidence)
    ..previous=b.previous..scene=b.scene..identity=b.identity..selected=selected..history=history;

String _recipeTitle(String label){
  final split=label.lastIndexOf(' ');
  if(split>0&&int.tryParse(label.substring(split+1))!=null){
    return tr(label.substring(0,split))+label.substring(split);
  }
  return tr(label);
}

Map? suggestionState(_AutoResults? r){
  if(r==null)return null;
  Map pack(_AutoResults b)=>{'recipes':b.choices,'selected':b.selected,'labels':b.labels,
    'previous':b.previous,'scene':b.scene,'identity':b.identity,'scores':b.scores,
    'criteria':b.criteria,'checks':b.checks,'drafts':b.drafts,'confidence':b.confidence};
  return {...pack(r),'history':r.history.take(3).map(pack).toList()};
}

_AutoResults? readSuggestions(dynamic data,_StudioState s){
  if(data is! Map)return null;
  try{
    _Edit read(dynamic raw)=>restoreEdit(raw as Map,s.defaults,s.catalog);
    List<double> numbers(dynamic row)=>(row as List).cast<num>().map((v)=>v.toDouble()).toList();
    _AutoResults unpack(Map m){
      final choices=(m['recipes'] as List).map(read).toList();
      final labels=List<String>.from(m['labels']),id=m['selected'] as int;
      if(choices.isEmpty||choices.length>5||labels.length!=choices.length||id<0||id>=choices.length)throw const FormatException();
      final scores=numbers(m['scores']),metrics=(m['criteria'] as List).map(numbers).toList();
      final valid=suggestionIdentity(s)==m['identity']&&scores.length==choices.length&&
        metrics.length==choices.length&&metrics.every((v)=>v.isEmpty||v.length==6);
      return _AutoResults(choices,valid?scores:[],m['drafts'],m['checks'],labels:labels,
        confidence:valid?m['confidence']:'',criteria:valid?metrics:[for(final _ in choices)<double>[]])
        ..identity=m['identity']..scene=m['scene']..previous=read(m['previous'])..selected=id;
    }
    return unpack(data)..history=(data['history'] as List).take(3).map((m)=>unpack(m)).toList();
  }catch(_){return null;}
}

const _directions={
  'Refine':{'Brightness':4,'Contrast':5,'Saturation':6},
  'Too dark':{'Brightness':6,'Shadows':10},
  'Too bright':{'Brightness':-6,'Highlights':-10},
  'Too grainy':{'Sharpness':-12,'Contrast':-6,'Clarity':-10},
  'Weak colours':{'Saturation':10},
  'Strong colours':{'Saturation':-10},
  'Missing details':{'Sharpness':12,'Clarity':10},
  'Dirty shadows':{'Shadows':12,'Saturation':-6},
  'Skin tones':{'Saturation':-6,'Red':-5,'Yellow':-5},
};

List<Map<String,num>> autoVariations(Map<String,num> base,String goal,Set<String> locks){
  final rows=[base],keys={autoDraftKey(base)};
  final controls=_directions[goal]!;
  for(final step in goal=='Refine'?[1,-1]:[1,2]){
    for(final e in controls.entries){
      final bounds=adjustments[e.key]??details[e.key]!;
      final value=((base[e.key]??bounds[2])+e.value*step).clamp(bounds.first,bounds[1]);
      final edit=autoLockedDraft({...base,e.key:value},base,locks);
      if(keys.add(autoDraftKey(edit)))rows.add(edit);
      if(rows.length==5)return rows;
    }
  }
  return rows;
}

// Average aligned colour differences in a 6 by 8 grid. Avoid adjacent
// cells so one large edge cannot occupy all three inspection targets.
List<Offset> autoRegions(Uint8List a,Uint8List b){
  final totals=List.filled(48,0);
  for(int i=0;i<90*120;i++){
    final cell=i~/1350*6+i%90~/15;
    for(int c=4*i;c<4*i+3;c++)totals[cell]+=(a[c]-b[c]).abs();
  }
  final ids=List.generate(48,(i)=>i)..sort((i,j)=>totals[j].compareTo(totals[i]));
  final points=<Offset>[];
  for(final i in ids){
    if(totals[i]<675)break;
    final p=Offset((i%6+.5)/6,(i~/6+.5)/8);
    if(points.every((q)=>(p-q).distance>.21))points.add(p);
    if(points.length==3)break;
  }
  return points;
}

Future<Uint8List?> _sample(Future<Uint8List?> preview)async{
  try{
    final bytes=await preview;
    if(bytes==null||bytes.isEmpty)return null;
    final codec=await ui.instantiateImageCodec(bytes,targetWidth:90,targetHeight:120);
    try{
      final image=(await codec.getNextFrame()).image;
      try{return (await image.toByteData(format:ui.ImageByteFormat.rawRgba))?.buffer.asUint8List();}
      finally{image.dispose();}
    }finally{codec.dispose();}
  }catch(_){return null;}
}

class _Suggestions extends StatefulWidget{
  final _StudioState studio;
  final _AutoResults initial;
  final ValueChanged<_AutoResults> onBatch;
  final Future<bool> Function(int)? applyInPlace;
  const _Suggestions(this.studio,this.initial,this.onBatch,{this.applyInPlace});
  @override State<_Suggestions> createState()=>_SuggestionsState();
}

class _SuggestionsState extends State<_Suggestions> with SingleTickerProviderStateMixin,WidgetsBindingObserver{
  _StudioState get studio=>widget.studio;
  late _AutoResults batch;
  late int index;
  late List<Future<Uint8List?>> tiles;
  final transform=TransformationController();
  int gestureEpoch=0,resetTicket=0;
  Matrix4Tween? resetTween;
  late final AnimationController resetMotion=AnimationController(vsync:this)..addListener((){
    final value=resetMotion.value;
    transform.value=value>=1?Matrix4.identity():resetTween!.transform(_Motion.settle.transform(value));
    if(value>=1&&mounted)setState((){});
  });
  void stopReset(){
    resetTicket++;
    if(resetMotion.isAnimating)resetMotion.stop();
  }
  void resetZoom(){
    stopReset();
    final duration=studio.motionConserve?Duration.zero:_motion(context,_Motion.normal);
    final start=Matrix4.copy(transform.value),ticket=resetTicket;
    // Replace only the gesture surface, not the decoded artwork. This
    // removes old InteractiveViewer inertia before we drive the transform.
    setState((){
      gestureEpoch++;
      if(duration==Duration.zero||start.isIdentity())transform.value=Matrix4.identity();
    });
    if(duration==Duration.zero||start.isIdentity())return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||ticket!=resetTicket)return;
      if(studio.motionConserve||!_motionEnabled(context)){
        setState(()=>transform.value=Matrix4.identity());
        return;
      }
      resetTween=Matrix4Tween(begin:start,end:Matrix4.identity());
      resetMotion.duration=duration;
      resetMotion.forward(from:0);
    });
  }
  final frame=GlobalKey();
  Size? previewSize;
  // Keep the resolved proof and decoded image when the gesture surface
  // is replaced to cancel inertia during a resize.
  final previewImageKey=GlobalKey();
  final roll=ScrollController();
  final duplicates=<int>{};
  final saturation=<int,double>{};
  String desktopSort='Quality';
  double gridFraction=.60;
  bool showDetails=false;

  final candidateKeys=<int,GlobalKey>{};
  int gridColumns=1;
  bool gridActive=false;
  bool get canBrowse=>!working&&!applying&&!comparing&&!menuActionPending&&
    referencePointer==null&&currentMenuVisit;

  void revealCandidate(){
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||!gridActive||!currentMenuVisit)return;
      final card=candidateKeys[index]?.currentContext;
      if(card==null)return;
      final scroll=Scrollable.maybeOf(card,axis:Axis.vertical);
      final render=card.findRenderObject();
      if(scroll==null||render is! RenderBox||!render.hasSize)return;
      final viewport=scroll.context.findRenderObject();
      if(viewport is! RenderBox||!viewport.hasSize)return;
      final top=render.localToGlobal(Offset.zero,ancestor:viewport).dy;
      final bottom=top+render.size.height-viewport.size.height;
      final delta=top<0||render.size.height>viewport.size.height?top:math.max(0.0,bottom);
      final position=scroll.position;
      if(delta.abs()>.5)position.jumpTo((position.pixels+delta).clamp(0.0,position.maxScrollExtent).toDouble());
    });
  }

  void navigateTo(int position){
    if(!canBrowse)return;
    final ids=gridActive?desktopIds:batch.rankedIds;
    if(position>=0&&position<ids.length)pick(ids[position]);
  }

  KeyEventResult suggestionKey(KeyEvent event){
    const ignored=KeyEventResult.ignored,handled=KeyEventResult.handled;
    if(event is KeyUpEvent||!canBrowse||studio.desktopTextInputFocused())return ignored;
    final keys=HardwareKeyboard.instance,key=event.logicalKey;
    if(keys.isAltPressed||keys.isMetaPressed||keys.isShiftPressed)return ignored;
    if(keys.isControlPressed){
      if(key==LogicalKeyboardKey.enter||key==LogicalKeyboardKey.numpadEnter){
        if(event is KeyDownEvent)applyHere(index);
        return handled;
      }
      if(key==LogicalKeyboardKey.digit0){
        if(event is KeyDownEvent)resetZoom();
        return handled;
      }
      return ignored;
    }
    final ids=gridActive?desktopIds:batch.rankedIds;
    final at=ids.indexOf(index);
    final direction=Directionality.of(context)==TextDirection.rtl?-1:1;
    final target=switch(key){
      LogicalKeyboardKey.arrowLeft=>at-direction,LogicalKeyboardKey.arrowRight=>at+direction,
      LogicalKeyboardKey.arrowUp=>at-gridColumns,LogicalKeyboardKey.arrowDown=>at+gridColumns,
      LogicalKeyboardKey.home=>0,LogicalKeyboardKey.end=>ids.length-1,
      _=>null,
    };
    if(target!=null){navigateTo(target);return handled;}
    if(event is! KeyDownEvent)return ignored;
    final digit=int.tryParse(key.keyLabel);
    if(digit!=null&&digit>0&&digit<=ids.length){navigateTo(digit-1);return handled;}
    if(key==LogicalKeyboardKey.keyC&&ids.length>1){comparePair(index);return handled;}
    if(key==LogicalKeyboardKey.keyR){toggleReference();return handled;}
    if(gridActive&&key==LogicalKeyboardKey.keyP){pin(index);return handled;}
    if(gridActive&&key==LogicalKeyboardKey.keyD){
      setState(()=>showDetails=!showDetails);revealCandidate();return handled;
    }
    return ignored;
  }

  Widget candidateNavigation(){
    final ids=desktopIds,at=ids.indexOf(index);
    return Row(mainAxisSize:MainAxisSize.min,children:[
      IconButton(key:const ValueKey('windows-auto-previous'),tooltip:tr('Previous'),
        icon:const _StudioIcon(Icons.chevron_left),onPressed:working||at<=0?null:()=>navigateTo(at-1)),
      Semantics(liveRegion:true,child:Text('${at+1} / ${ids.length}',
        key:const ValueKey('windows-auto-position'),style:Theme.of(context).textTheme.labelMedium)),
      IconButton(key:const ValueKey('windows-auto-next'),tooltip:tr('Next'),
        icon:const _StudioIcon(Icons.chevron_right),onPressed:working||at>=ids.length-1?null:()=>navigateTo(at+1)),
    ]);
  }

  Widget desktopCandidate(int i,double height,double width,double artwork)=>KeyedSubtree(
    key:candidateKeys.putIfAbsent(i,()=>GlobalKey()),
    child:_desktopActions(card(i,height,width:width,desktop:true,artwork:artwork),{
      if(!working)...{
        (isPinned(i)?'Unpin candidate':'Pin candidate'):(){if(canBrowse)pin(i);},
        'Score breakdown':(){if(canBrowse)scoresFor(i);},
        if(batch.choices.length>1)'Compare':(){if(canBrowse)comparePair(i);},
        'Apply':(){if(canBrowse)applyHere(i);},
      },
    }));

  Widget desktopDetails(){
    const names=['Colour accuracy','Gradients','Detail','Contrast','Smoothness','Neutral accuracy'];
    final scores=batch.criteria[index],before=studio.values;
    final changes=[for(final key in edit.keys)if(before[key]!=edit[key])key];
    final theme=Theme.of(context).textTheme;
    final numbers=theme.labelMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()]);
    return SingleChildScrollView(key:ValueKey('windows-auto-details-$index'),
      padding:_WinSpace.panelInsets,child:LayoutBuilder(builder:(ctx,box){
        // This inspector can be a narrow side rail or a wider lower pane.
        // Use its measured width, not the overall window's breakpoint.
        final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
        final stacked=box.maxWidth<220*scale;
        Widget metric(String id,String name,String value,{bool quality=false}){
          final label=Text(name,key:ValueKey('windows-auto-detail-label-$id'),
            style:quality?theme.titleSmall:theme.bodyMedium);
          final amount=Text(value,key:ValueKey('windows-auto-detail-value-$id'),
            style:quality?theme.titleSmall?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()]):numbers,
            textDirection:TextDirection.ltr,textAlign:TextAlign.end);
          return Padding(key:ValueKey('windows-auto-detail-row-$id'),
            padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),
            child:stacked?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              label,const SizedBox(height:_WinSpace.micro),
              Align(alignment:AlignmentDirectional.centerEnd,child:amount),
            ]):Row(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
              Expanded(flex:3,child:label),const SizedBox(width:_WinSpace.related),
              Flexible(flex:2,child:amount),
            ]));
        }
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(_recipeTitle(batch.labels[index]),style:theme.titleMedium),
          const SizedBox(height:_WinSpace.related),
          metric('quality',tr('Quality'),batch.score(index),quality:true),
          const SizedBox(height:_WinSpace.micro),const Divider(height:1),
          const SizedBox(height:_WinSpace.micro),
          if(scores.length==6)
            for(int i=0;i<6;i++)metric('score-$i',tr(names[i]),'${(scores[i]*100).round()}/100')
          else Text(tr('Detailed scores unavailable'),style:theme.bodyMedium),
          const SizedBox(height:_WinSpace.related),const Divider(height:1),
          const SizedBox(height:_WinSpace.related),
          if(changes.isEmpty)Text(tr('Current edit'),style:theme.bodyMedium)
          else ...[
            Text(tr('Adjustments'),style:theme.titleSmall),
            for(final key in changes)metric('change-$key',tr(key),'${before[key]} → ${edit[key]}'),
          ],
        ]);
      }));
  }
  final pinned=<String>{};
  final refinementStages=<String>[];
  bool applying=false;
  bool isPinned(int i)=>pinned.contains(autoDraftKey(batch.choices[i]));
  void pin(int i)=>setState((){
    final key=autoDraftKey(batch.choices[i]);
    if(!pinned.remove(key))pinned.add(key);
    if(index==i)revealCandidate();
  });
  Future<void> applyHere(int choice)async{
    final apply=widget.applyInPlace;
    if(apply==null){Navigator.pop(context,choice);return;}
    if(working||applying||comparing||menuActionPending||!currentMenuVisit)return;
    setState((){applying=true;working=true;clearReference();index=choice;});
    try{
      final success=await apply(choice);
      if(!mounted)return;
      if(!success){notice(context,tr('Preview unavailable'));return;}
      // Apply and both comparison choices already committed the edit.
      // Return no recipe so the editor does not apply it a second time.
      if(ModalRoute.isCurrentOf(context)==true)Navigator.pop(context);
    }finally{if(mounted)setState((){working=false;applying=false;});}
  }
  List<int> get desktopIds{
    final ids=batch.rankedIds;
    double? metric(int i){
      if(desktopSort=='Saturation')return saturation[i];
      final scores=batch.criteria[i];
      if(scores.length!=6)return null;
      return desktopSort=='Detail'?scores[2]:scores[4];
    }
    final order={for(int i=0;i<ids.length;i++)ids[i]:i};
    return ids..sort((a,b){
      final pinOrder=(isPinned(b)?1:0)-(isPinned(a)?1:0);
      if(pinOrder!=0)return pinOrder;
      if(desktopSort=='Quality')return order[a]!.compareTo(order[b]!);
      final x=metric(a),y=metric(b);
      if(x==null||y==null)return x==null&&y==null?order[a]!.compareTo(order[b]!):x==null?1:-1;
      final result=y.compareTo(x);
      return result==0?order[a]!.compareTo(order[b]!):result;
    });
  }
  Future<void> scoresFor(int id)async{
    const names=['Colour accuracy','Gradients','Detail','Contrast','Smoothness','Neutral accuracy'];
    final scores=batch.criteria[id],value=saturation[id];
    if(_desktop){
      await _motionActionDialog<void>(context,(ctx){
        final theme=Theme.of(ctx).textTheme;
        final stacked=MediaQuery.sizeOf(ctx).width<400||MediaQuery.textScalerOf(ctx).scale(16)>20.8;
        final numberStyle=theme.labelMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()]);
        Widget metric(String name,String amount,{int? index,bool quality=false}){
          final label=Text(name,key:ValueKey('windows-auto-single-score-label-${index??"quality"}'),
            style:quality?theme.titleMedium:theme.bodyMedium);
          final number=Text(amount,key:ValueKey('windows-auto-single-score-value-${index??"quality"}'),
            style:quality?theme.titleMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()]):numberStyle,
            textDirection:TextDirection.ltr,textAlign:TextAlign.end);
          return Padding(key:ValueKey('windows-auto-single-score-row-${index??"quality"}'),
            padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),child:stacked?
              Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,
                spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[label,number]):
              Row(children:[Expanded(child:label),const SizedBox(width:_WinSpace.related),number]));
        }
        return DesktopFormDialog(title:_recipeTitle(batch.labels[id]),width:420,
          content:Column(key:const ValueKey('windows-auto-single-score-dialog'),
            mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              metric(tr('Quality'),batch.score(id),quality:true),
              const SizedBox(height:_WinSpace.related),const Divider(height:1),
              const SizedBox(height:_WinSpace.related),
              if(scores.length==6)
                for(int i=0;i<6;i++)metric(tr(names[i]),'${(scores[i]*100).round()}/100',index:i)
              else Text(tr('Detailed scores unavailable'),style:theme.bodyMedium),
              if(value!=null)...[
                const SizedBox(height:_WinSpace.related),
                Text('${tr('Saturation')} (${tr('Preview')}): ${(value*100).round()}%',style:theme.bodyMedium),
              ],
              const SizedBox(height:_WinSpace.panel),
              Text(tr('Relative estimates from the same crop, not physical measurements.'),style:theme.bodySmall),
            ]),actions:[
              TextButton(key:const ValueKey('windows-auto-single-scores-close'),autofocus:true,
                onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close'))),
            ]);
      },conserveMotion:studio.motionConserve);
      return;
    }
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(_recipeTitle(batch.labels[id])),
      scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${tr('Quality')}: ${batch.score(id)}'),
        if(scores.length==6)for(int i=0;i<6;i++)ListTile(dense:true,contentPadding:EdgeInsets.zero,
          title:Text(tr(names[i])),trailing:Text('${(scores[i]*100).round()}/100')),
        if(scores.length!=6)Text(tr('Detailed scores unavailable')),
        if(value!=null)Text('${tr('Saturation')} (preview): ${(value*100).round()}%'),
        Text(tr('Relative estimates from the same crop, not physical measurements.')),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close')))]));
  }
  List<Offset> regions=[];
  bool working=false,holding=false,comparing=false,menuActionPending=false;
  bool referenceFocused=false,referenceFocusHighlight=false;
  int? referencePointer;
  String reference='Previous edit';
  final refs=<String,Future<Uint8List?>>{};
  final failedRefs=<String>{};
  int revision=0;
  _Edit get edit=>batch.choices[index];
  Future<Uint8List?> preview(_Edit row,{bool original=false})=>
    bridge.invokeMethod<Uint8List>('optionPreview',{...row,'previewWidth':600,
      'previewPriority':'tile',if(original)'originalCrop':true}).catchError((_)=>null);

  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);load(widget.initial);}
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(resetMotion.isAnimating&&(studio.motionConserve||!_motionEnabled(context))){
      stopReset();transform.value=Matrix4.identity();
    }
  }
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);resetMotion.dispose();transform.dispose();roll.dispose();super.dispose();}
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    if(state!=AppLifecycleState.resumed&&holding&&mounted)setState(clearReference);
  }

  // Pointer users retain immediate press/release. Keyboard and accessible
  // activation toggle the same cached reference without needing a hold.
  void clearReference(){holding=false;referencePointer=null;}
  void toggleReference(){
    if(!currentMenuVisit||comparing||applying||menuActionPending||referencePointer!=null)return;
    if(!holding)before(retry:true);
    setState(()=>holding=!holding);
  }
  void startReference(PointerDownEvent event){
    if(!currentMenuVisit||comparing||applying||menuActionPending||referencePointer!=null)return;
    before(retry:true);
    setState((){referencePointer=event.pointer;holding=true;});
  }
  void endReference(PointerEvent event){
    if(referencePointer==event.pointer)setState(clearReference);
  }
  Widget referenceControl(BuildContext context)=>Semantics(
    container:true,label:tr('Hold to compare'),button:true,toggled:holding,
    focusable:true,focused:referenceFocused,onTap:toggleReference,
    child:ExcludeSemantics(child:FocusableActionDetector(
      onFocusChange:(focused){if(mounted)setState((){
        referenceFocused=focused;
        if(!focused&&referencePointer==null)holding=false;
      });},
      onShowFocusHighlight:(visible){if(mounted)setState(()=>referenceFocusHighlight=visible);},
      shortcuts:const {
        SingleActivator(LogicalKeyboardKey.enter,includeRepeats:false):ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space,includeRepeats:false):ActivateIntent(),
      },
      actions:{ActivateIntent:CallbackAction<ActivateIntent>(onInvoke:(_){toggleReference();return null;})},
      child:Listener(onPointerDown:startReference,onPointerUp:endReference,onPointerCancel:endReference,
        child:DecoratedBox(key:const ValueKey('auto-reference-focus-outline'),position:DecorationPosition.foreground,
          decoration:BoxDecoration(borderRadius:BorderRadius.circular(22),
            border:Border.all(color:referenceFocusHighlight?_accentInk:Colors.transparent,width:2)),
          child:Container(height:44,alignment:Alignment.center,
            decoration:BoxDecoration(color:holding?_lilacWash:_interactive,borderRadius:BorderRadius.circular(22)),
            child:Text(tr('Hold to compare'),textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,
              style:Theme.of(context).textTheme.labelMedium)))))));

  void load(_AutoResults next){
    stopReset();clearReference();
    batch=next;index=batch.selected;
    revision++;refs.clear();failedRefs.clear();duplicates.clear();saturation.clear();regions=[];
    tiles=batch.choices.map((row)=>preview(row)).toList();
    unawaited(findSimilar(tiles));
    widget.onBatch(next);
    WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)reveal();});
  }

  Future<void> findSimilar(List<Future<Uint8List?>> list)async{
    final unique=<Uint8List>[];
    for(final i in batch.rankedIds){
      final pixels=await _sample(list[i]);
      if(!mounted||tiles!=list)return;
      if(pixels==null)continue;
      if(_desktop){
        double chroma=0;
        for(int p=0;p<pixels.length;p+=4){
          final r=pixels[p],g=pixels[p+1],b=pixels[p+2];
          final max=math.max(r,math.max(g,b)),min=math.min(r,math.min(g,b));
          if(max>0)chroma+=(max-min)/max;
        }
        setState(()=>saturation[i]=chroma/(pixels.length/4));
      }
      if(unique.any((p)=>autoRegions(p,pixels).isEmpty)){
        setState(()=>duplicates.add(i));
      }else{unique.add(pixels);}
    }
  }

  void retryTile(int i,Future<Uint8List?> failed){
    if(!currentMenuVisit||working||comparing||menuActionPending||i>=tiles.length||!identical(tiles[i],failed))return;
    // Replace only the failed native request. Old duplicate detection must
    // not mark the new list; the other successful futures remain warm.
    setState((){
      tiles=List.of(tiles)..[i]=preview(batch.choices[i]);
      duplicates.clear();saturation.remove(i);regions=[];revision++;
    });
    unawaited(findSimilar(tiles));
  }

  Future<Uint8List?> before({bool retry=false}){
    final name=reference;
    if(name=='Recommended')return tiles[batch.rankedIds.first];
    if(retry&&failedRefs.remove(name))refs.remove(name);
    return refs.putIfAbsent(name,(){
      late Future<Uint8List?> request;
      request=preview(batch.previous,original:name=='Original').then((bytes){
        // The native comparison preview is PNG. Do not cache a failed
        // reference forever, and do not automatically retry on rebuild.
        if(studio._comparisonPngIntact(bytes))return bytes;
        markReferenceFailed(name,request);
        return null;
      });
      return request;
    });
  }

  void markReferenceFailed(String name,Future<Uint8List?> request){
    if(mounted&&identical(refs[name],request))failedRefs.add(name);
  }

  Future<void> inspect()async{
    final ticket=++revision,name=reference,request=before(retry:true);
    final pair=await Future.wait([_sample(request),_sample(tiles[index])]);
    if(!mounted||ticket!=revision)return;
    final a=pair.first,b=pair.last;
    if(a==null)markReferenceFailed(name,request);
    if(a==null||b==null){notice(context,tr('Preview unavailable'));return;}
    setState(()=>regions=autoRegions(a,b));
    if(regions.isEmpty){notice(context,tr('Similar results'));return;}
    focusRegion(regions.first);
  }

  void resizePreview(Size size){
    final previous=previewSize;
    previewSize=size;
    if(previous==null||previous==size||previous.isEmpty||size.isEmpty)return;
    stopReset();
    final scale=transform.value.getMaxScaleOnAxis();
    if(scale<=1){transform.value=Matrix4.identity();return;}
    // The portrait proof fills this viewport. Rebase its normalized
    // inspected point instead of retaining translation in old pixels.
    final focus=transform.toScene(previous.center(Offset.zero));
    final target=Offset(focus.dx/previous.width*size.width,focus.dy/previous.height*size.height);
    final shift=size.center(Offset.zero)-target*scale;
    transform.value=Matrix4.identity()
      ..translate(shift.dx.clamp(size.width*(1-scale),0.0),
          shift.dy.clamp(size.height*(1-scale),0.0))
      ..scale(scale);
  }

  // Accessibility zoom shares the gesture viewport. Keep the inspected
  // source point centred and remove any old gesture inertia before moving.
  void accessibleZoom(double factor){
    final size=previewSize;
    if(_desktop||!canBrowse||size==null||size.isEmpty)return;
    final old=transform.value.getMaxScaleOnAxis();
    final scale=(old*factor).clamp(1.0,8.0).toDouble();
    if((old-scale).abs()<.001)return;
    stopReset();
    final focus=transform.toScene(size.center(Offset.zero));
    final shift=size.center(Offset.zero)-focus*scale;
    setState((){
      gestureEpoch++;
      transform.value=Matrix4.identity()
        ..translate(shift.dx.clamp(size.width*(1-scale),0.0),
            shift.dy.clamp(size.height*(1-scale),0.0))
        ..scale(scale);
    });
  }

  Map<semantics.CustomSemanticsAction,VoidCallback>? accessibleZoomActions(){
    if(_desktop||!canBrowse)return null;
    final scale=transform.value.getMaxScaleOnAxis();
    return {
      if(scale<7.999)semantics.CustomSemanticsAction(label:tr('Zoom in')):()=>accessibleZoom(2),
      if(scale>1.001)semantics.CustomSemanticsAction(label:tr('Zoom out')):()=>accessibleZoom(.5),
      if(scale>1.001)semantics.CustomSemanticsAction(label:tr('Reset zoom')):(){
        if(canBrowse)resetZoom();
      },
    };
  }

  void focusRegion(Offset p){
    stopReset();
    final size=frame.currentContext!.size!;
    transform.value=Matrix4.diagonal3Values(3,3,1)
      ..setTranslationRaw((.5-3*p.dx).clamp(-2,0)*size.width,
        (.5-3*p.dy).clamp(-2,0)*size.height,0);
  }

  void reveal({bool animate=false}){
    if(_desktop&&gridActive){revealCandidate();return;}
    if(!roll.hasClients||!roll.position.hasContentDimensions)return;
    final position=roll.position;
    final start=batch.rankedIds.indexOf(index)*136.0;
    var target=position.pixels;
    if(position.viewportDimension<136||start<target)target=start;
    else if(start+136>target+position.viewportDimension)
      target=start+136-position.viewportDimension;
    target=target.clamp(position.minScrollExtent,position.maxScrollExtent).toDouble();
    // Leave already visible comparisons in place. Only reveal the portion
    // that is outside the filmstrip, not a whole card's worth of neighbours.
    if((target-position.pixels).abs()<=.01){
      if(position.isScrollingNotifier.value)roll.jumpTo(target);
      return;
    }
    final duration=animate&&!studio.motionConserve?_motion(context,_Motion.normal):Duration.zero;
    if(duration==Duration.zero)roll.jumpTo(target);
    else unawaited(roll.animateTo(target,duration:duration,curve:_Motion.settle));
  }
  void pick(int i){
    if(applying)return;
    stopReset();
    setState((){if(referencePointer==null)holding=false;index=i;regions=[];revision++;});
    reveal(animate:true);
  }
  void swipe(double speed){
    if(speed.abs()<120||transform.value.getMaxScaleOnAxis()>1.01)return;
    final ids=_desktop&&gridActive?desktopIds:batch.rankedIds;
    for(int n=1;n<ids.length;n++){
      final i=ids[(ids.indexOf(index)+(speed<0?n:-n))%ids.length];
      if(!duplicates.contains(i)){pick(i);return;}
    }
    pick(ids[(ids.indexOf(index)+(speed<0?1:-1))%ids.length]);
  }

  Future<void> evaluate(List<_Edit> rows,String goal)async{
    if(working)return;
    if(rows.length<2&&goal!='Refresh scores'){notice(context,tr('No changes'));return;}
    setState((){clearReference();working=true;
      if(_desktop){refinementStages..clear()..addAll(List.filled(rows.length,'Queued'));}});
    final scores=<double>[],criteria=<List<double>>[];
    final s=studio;
    try{
      for(final row in rows){
        final candidate=scores.length;
        if(_desktop)setState(()=>refinementStages[candidate]='Scoring preview');
        Future<List<double>> metrics(int width)async{
          final raw=await bridge.invokeListMethod<num>('scorePreview',{...row,
            'previewWidth':width,'autoScene':batch.scene,'autoMetrics':true,
            if(width==1200)'autoNative':true else 'autoDetails':true});
          if(raw==null||!raw.every((v)=>v.isFinite)||!(width==1200?[4,5]:[3,9]).contains(raw.length))throw const FormatException();
          return raw.map((v)=>v.toDouble()).toList();
        }
        final m=await metrics(600);
        if(!mounted||ModalRoute.isCurrentOf(context)!=true)return;
        if(_desktop)setState(()=>refinementStages[candidate]='Checking detailed preview');
        final risk=await metrics(1200);
        if(!mounted||ModalRoute.isCurrentOf(context)!=true)return;
        final detail=m.skip(3).toList();
        criteria.add(detail);
        final quality=autoPreferenceScore(s.autoPreference,m[0],detail,vivid:m[2]);
        final shift=s.learnAuto?framePreferenceShift(s.frameBias,row,detail):0.0;
        scores.add(autoVerifiedScore((s.personalScore(quality,detail)+shift).clamp(0,100).toDouble(),risk));
        if(_desktop)setState(()=>refinementStages[candidate]='Scored');
      }
      final refresh=goal=='Refresh scores';
      final next=_AutoResults(rows,scores,rows.length,rows.length,criteria:criteria,
        labels:refresh?batch.labels:['Starting point',for(int i=1;i<rows.length;i++)'$goal $i'])
        ..scene=batch.scene..identity=suggestionIdentity(s)..previous=batch.previous
        ..selected=refresh?index:1
        ..history=refresh?batch.history:[_snapshot(batch,index,[]),...batch.history.take(2)];
      if(!refresh){
        for(int i=2;i<rows.length;i++){if(scores[i]>scores[next.selected])next.selected=i;}
      }
      setState(()=>load(next));
    }catch(_){if(mounted)notice(context,tr('Could not render suggestions. Try Auto again.'));}
    finally{if(mounted)setState((){working=false;refinementStages.clear();});}
  }

  bool get currentMenuVisit=>mounted&&studio.foreground&&ModalRoute.isCurrentOf(context)==true;
  Future<void> menuAction(String choice,Future<dynamic>? exit)async{
    if(working||comparing||menuActionPending)return;
    setState((){clearReference();menuActionPending=true;});
    _Edit? recipe;
    try{
      // A dialog needs its own clear surface after the popup departs.
      await exit;
      if(!currentMenuVisit)return;
      if(choice=='Combine')recipe=await combine();
      if(choice=='Save as Profile')await save();
    }finally{if(mounted)setState(()=>menuActionPending=false);}
    // Release the short menu lock before refinement, so its existing
    // cancellation and old-result Apply guards continue to work.
    if(recipe!=null&&currentMenuVisit&&!mapEquals(recipe,edit))await evaluate([edit,recipe],'Combine');
  }

  Future<_Edit?> combine()async{
    final ids={for(final k in ['Profile','Color','Dither'])k:index};
    return _motionActionDialog<_Edit>(context,(ctx)=>StatefulBuilder(builder:(ctx,update){
      final mixed={...edit,for(final k in ids.keys)k:batch.choices[ids[k]!][k]!};
      final profiles=studio.catalog['Profile'];
      final compatible=(profiles[mixed['Profile']]=='Manga')==
        (profiles[batch.choices[ids['Dither']!]['Profile']]=='Manga');
      ValueChanged<int?>? select(String key)=>studio.autoLocks.contains(key)||
        key=='Profile'&&studio.autoLocks.contains('Dither')?null:
        (value){if(value!=null)update(()=>ids[key]=value);};
      if(_desktop)return DesktopFormDialog(title:tr('Combine'),width:520,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          for(final key in ids.keys)...[
            if(key!='Profile')const SizedBox(height:_WinSpace.panel),
            DropdownButtonFormField<int>(key:ValueKey('windows-auto-combine-$key'),
              isExpanded:true,isDense:false,itemHeight:null,value:ids[key],
              decoration:InputDecoration(labelText:tr(key)),
              items:[for(final i in batch.rankedIds)DropdownMenuItem(value:i,
                key:ValueKey('windows-auto-combine-$key-choice-$i'),
                child:Text(_recipeTitle(batch.labels[i])))],
              onChanged:select(key)),
          ],
          if(!compatible)...[
            const SizedBox(height:_WinSpace.related),
            Text(tr('Incompatible dithering'),style:Theme.of(ctx).textTheme.bodyMedium?.copyWith(
              color:Theme.of(ctx).colorScheme.error)),
          ],
        ]),
        actions:[
          TextButton(key:const ValueKey('windows-auto-combine-cancel'),autofocus:true,
            onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(key:const ValueKey('windows-auto-combine-preview'),
            onPressed:compatible?()=>Navigator.pop(ctx,autoLockedDraft(mixed,edit,studio.autoLocks)):null,
            child:Text(tr('Preview'))),
        ]);
      return AlertDialog(title:Text(tr('Combine')),scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,children:[
        for(final k in ids.keys)DropdownButton<int>(isExpanded:true,value:ids[k],
          items:[for(final i in batch.rankedIds)DropdownMenuItem(value:i,
            child:Text('${tr(k)} · ${_recipeTitle(batch.labels[i])}',overflow:TextOverflow.ellipsis))],
          onChanged:studio.autoLocks.contains(k)||k=='Profile'&&studio.autoLocks.contains('Dither')?null:
            (v)=>update(()=>ids[k]=v!)),
        if(!compatible)Text(tr('Incompatible dithering')),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
        FilledButton(onPressed:compatible?()=>Navigator.pop(ctx,autoLockedDraft(mixed,edit,studio.autoLocks)):null,
          child:Text(tr('Preview')))]);
    }),conserveMotion:studio.motionConserve);
  }

  Future<void> save()async{
    final recipe=edit;
    try{
      final data=await bridge.invokeMapMethod<String,dynamic>('settings');
      if(!currentMenuVisit)return;
      final saved=jsonDecode(data?['presets']??'{}') as Map;
      if(await saveLook(context,saved,recipe,title:'Save as Profile',
          conserveMotion:studio.motionConserve,waitForExit:true)&&mounted)studio.looksBank=saved;
    }catch(_){if(currentMenuVisit)notice(context,tr('Could not save profile'));}
  }

  String explanation(){
    final row=batch.criteria[index];

    const names=['Colour accuracy','Gradients','Detail','Contrast','Smoothness','Neutral accuracy'];

    final initial=batch.choices.first;
    if(batch.labels.first=='Starting point'&&index!=0){
      final changes=[for(final k in edit.keys)if(initial[k]!=edit[k])'${tr(k)} ${initial[k]} → ${edit[k]}'];
      if(changes.isNotEmpty)return changes.join(' · ');
    }
    if(row.isEmpty)return tr('Detailed scores unavailable');
    final best=List.generate(6,(i)=>i)..sort((a,b)=>row[b].compareTo(row[a]));
    return best.take(2).map((i)=>'${tr(names[i])} ${(row[i]*100).round()}/100').join('  ·  ');
  }

  Widget imageFor(Future<Uint8List?> source,{bool small=false,Key? key,VoidCallback? onRetry,VoidCallback? onFailure})=>FutureBuilder<Uint8List?>(
    key:key,future:source,builder:(ctx,snapshot){
      final bytes=snapshot.data;
      Widget failed(IconData icon){
        onFailure?.call();
        return Center(child:onRetry==null?_StudioIcon(icon):
          IconButton(tooltip:tr('Retry preview'),onPressed:working?null:onRetry,icon:_StudioIcon(icon)));
      }
      if(small){
        // The candidate's native bytes and its first decoded frame arrive
        // separately. Keep the same quiet plate (and no Zoom action) until
        // actual pixels can paint; a new future must not show an old recipe.
        Widget waiting()=>ColoredBox(color:highContrast?surface:Color.lerp(_interactive,_lilacWash,.5)!,
          child:Center(child:_StudioIcon(Icons.hourglass_empty_rounded,color:_primaryText)));
        if(snapshot.connectionState!=ConnectionState.done)return waiting();
        if(bytes==null||bytes.isEmpty)return failed(Icons.broken_image_outlined);
        return Image.memory(bytes,fit:BoxFit.contain,
          errorBuilder:(_,__,___)=>failed(Icons.broken_image_outlined),
          frameBuilder:(_,child,frame,synchronous)=>frame==null?waiting():
            Stack(fit:StackFit.expand,children:[child,Positioned(right:0,bottom:0,
              child:IconButton.filledTonal(tooltip:tr('Zoom preview'),onPressed:()=>studio.zoomAuto(ctx,bytes),
                icon:const _StudioIcon(Icons.zoom_in_outlined)))]));
      }
      if(bytes==null||bytes.isEmpty)return snapshot.connectionState==ConnectionState.done?
        failed(Icons.hide_image_outlined):const Center(child:CircularProgressIndicator());
      return Image.memory(bytes,fit:BoxFit.contain,gaplessPlayback:true,
        errorBuilder:(_,__,___)=>snapshot.connectionState==ConnectionState.done?
          failed(Icons.hide_image_outlined):const Center(child:CircularProgressIndicator()));
    });

  String category(int i){
    final label=batch.labels[i];
    if(i==0&&label=='Best score')return 'Recommended';
    if(label=='Smoothest')return 'Smooth';
    if(label=='Most vivid')return 'Vivid';
    if(batch.labels.length==5&&batch.labels[1]=='Error diffusion'&&
        (i==1||i==2)&&batch.criteria[1].length==6&&batch.criteria[2].length==6){
      double natural(List<double> m)=>(m[0]+m[5])/2-m[2];
      final first=natural(batch.criteria[1])>=natural(batch.criteria[2]);
      return (i==1)==first?'Natural':'Detailed';
    }
    return label;
  }

  Widget compactCandidate(int i){
    final selected=index==i,source=tiles[i],label=batch.labels[i],style=category(i);
    final applied=mapEquals(studio.values,batch.choices[i])&&
        i==batch.choices.indexWhere((row)=>mapEquals(studio.values,row));
    final caption=Text(_recipeTitle(style),maxLines:1,overflow:TextOverflow.ellipsis,
        style:_autoCardTitleStyle(context));
    return SizedBox(width:136,child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),
      child:Material(key:ValueKey('auto-result-card-$i'),clipBehavior:Clip.antiAlias,
        color:selected?_lilacWash:_interactive,
        animationDuration:studio.motionConserve?Duration.zero:_motion(context,_Motion.fast),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),
          side:BorderSide(color:selected?_accentInk:_hairline,width:selected?2:1)),
        child:Semantics(selected:selected,child:InkWell(onTap:()=>pick(i),child:Column(children:[
          SizedBox(height:82,width:120,child:Stack(fit:StackFit.expand,children:[
            imageFor(source,small:true,onRetry:()=>retryTile(i,source)),
            PositionedDirectional(start:0,bottom:0,child:DecoratedBox(
              decoration:BoxDecoration(color:_interactive,borderRadius:BorderRadius.circular(8)),
              child:Padding(padding:const EdgeInsets.symmetric(horizontal:3,vertical:2),
                child:Text(batch.score(i),style:Theme.of(context).textTheme.labelSmall)))),
          ])),
          Expanded(child:Center(child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:caption))),
          if(style!=label)SizedBox(height:48,child:TextButton(
              style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:4)),
              onPressed:working?null:()=>applyHere(i),child:Text(tr(label),maxLines:1,overflow:TextOverflow.ellipsis))),
          if(applied||duplicates.contains(i))Text(tr(applied?'Applied':'Similar results'),
              style:Theme.of(context).textTheme.labelSmall,maxLines:1,overflow:TextOverflow.ellipsis),
        ]))))));
  }

  Widget card(int i,double titleHeight,{double width=136,bool desktop=false,double artwork=120}){
    final selected=index==i;
    final label=batch.labels[i];
    final style=category(i),source=tiles[i];
    return _autoResultCard(context,materialKey:ValueKey('auto-result-card-$i'),
      selected:selected,title:_recipeTitle(style),score:batch.score(i),titleHeight:titleHeight,
      width:width,artworkHeight:desktop?artwork:82,footerHeight:desktop?90:48,
      duration:studio.motionConserve?Duration.zero:_motion(context,_Motion.fast),
      artwork:imageFor(source,small:true,onRetry:()=>retryTile(i,source)),onPick:()=>pick(i),footer:[
        if(desktop)FutureBuilder<Uint8List?>(future:source,builder:(_,snapshot){
          final status=snapshot.connectionState!=ConnectionState.done?'Rendering preview':
            snapshot.data?.isNotEmpty==true?'Preview received':'Preview unavailable';
          return Text(tr(status),key:ValueKey('windows-auto-status-$i'),maxLines:1,overflow:TextOverflow.ellipsis);
        }),
        if(desktop)Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton(key:ValueKey('windows-auto-pin-$i'),tooltip:tr(isPinned(i)?'Unpin candidate':'Pin candidate'),
            onPressed:working?null:()=>pin(i),icon:_StudioIcon(isPinned(i)?Icons.push_pin:Icons.push_pin_outlined)),
          IconButton(key:ValueKey('windows-auto-score-$i'),tooltip:tr('Score breakdown'),
            onPressed:working?null:()=>scoresFor(i),icon:const _StudioIcon(Icons.analytics_outlined)),
          if(batch.choices.length>1)IconButton(key:ValueKey('windows-auto-expand-$i'),
            tooltip:tr('Compare'),onPressed:working?null:()=>comparePair(i),
            icon:const _StudioIcon(Icons.compare_outlined)),
        ]),
        if(style!=label&&!desktop)TextButton(
          // The card shortcut is another Apply control. Do not let the
          // previous result dismiss the sheet during native refinement.
          onPressed:working?null:()=>applyHere(i),child:Text(tr(label),textAlign:TextAlign.center)),
        if(mapEquals(studio.values,batch.choices[i])&&i==batch.choices.indexWhere((row)=>mapEquals(studio.values,row)))Text(tr('Applied')),
        if(duplicates.contains(i))Text(tr('Similar results'),maxLines:1,overflow:TextOverflow.ellipsis),
      ]);
  }

  Future<void> comparePair([int? candidate])async{
    if(working||comparing)return;
    stopReset();
    setState((){clearReference();comparing=true;});
    int? selected;
    try{
      // Keep dense nested controls separated by a clear navigation edge.
      selected=await openPage<int>(context,_AutoWorkspace(batch,studio.catalog,studio.proEdit,conserveMotion:studio.motionConserve,initial:_desktop?candidate??index:null),
        waitForExit:true,conserveMotion:studio.motionConserve,sideTransition:true);
    }finally{
      if(mounted)setState(()=>comparing=false);
    }
    // Let the comparison page finish before the results sheet exits.
    // Keep the sheet inert during the handoff so Back or another tap
    // cannot discard the verified choice while its route is closing.
    if(mounted&&selected!=null&&ModalRoute.isCurrentOf(context)==true)await applyHere(selected);
  }

  @override Widget build(BuildContext context){
    final s=studio,titleHeight=_autoCardTitleHeight(context,
      batch.rankedIds.map((i)=>_recipeTitle(category(i))));
    final artwork=Center(child:AspectRatio(aspectRatio:.75,child:LayoutBuilder(key:frame,builder:(_,box){
            final size=box.biggest;
            resizePreview(size);
            // Cancel the old viewport's gesture inertia when its size changes.
            final selected=index,name=reference,source=holding?before():tiles[selected];
            final viewer=Listener(onPointerDown:(_)=>stopReset(),child:InteractiveViewer(key:ValueKey((size,gestureEpoch)),transformationController:transform,
              maxScale:8,panEnabled:transform.value.getMaxScaleOnAxis()>1.01,
              onInteractionEnd:(d){swipe(d.velocity.pixelsPerSecond.dx);setState((){});},
              child:imageFor(source,key:previewImageKey,onRetry:holding?null:()=>retryTile(selected,source),
                onFailure:holding?()=>markReferenceFailed(name,source):null)));
            if(_desktop)return viewer;
            return Semantics(key:const ValueKey('android-auto-preview-semantics'),
              container:true,label:tr('Preview'),customSemanticsActions:accessibleZoomActions(),child:viewer);
          })));
    // Start on the preview so the shortcut scope never impersonates a
    // focused descendant. Tab still moves to the actual controls.
    final preview=_desktop?Focus(autofocus:true,skipTraversal:true,child:artwork):artwork;
    final heading=Row(children:[
      IconButton(tooltip:tr('Close'),onPressed:menuActionPending||applying?null:()=>Navigator.pop(context),icon:const _StudioIcon(Icons.close_rounded)),
      Expanded(child:Text(tr('Auto suggestions'),textAlign:TextAlign.center,maxLines:1,overflow:TextOverflow.ellipsis,
        style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700))),
      if(!_desktop)IconButton(tooltip:tr('Score breakdown'),onPressed:working?null:()=>scoresFor(index),
        icon:const _StudioIcon(Icons.analytics_outlined)),
      if(batch.history.isNotEmpty)IconButton(tooltip:tr('Previous suggestions'),
        onPressed:working?null:()=>setState((){
          final prior=batch.history.first;
          load(_snapshot(prior,prior.selected,batch.history.skip(1).toList()));
        }),icon:const _StudioIcon(Icons.history)),
      _PhotoActionMenu(tooltip:tr('More options'),enabled:!working&&!menuActionPending,
        conserveMotion:studio.motionConserve,icon:const _StudioIcon(Icons.more_horiz_rounded),
        onSelected:menuAction,leadingEntries:(_)=>[
          PopupMenuItem<String>(enabled:false,child:Text([
            explanation(),if(batch.confidence.isNotEmpty)tr(batch.confidence),
            '${batch.drafts} ${tr("drafts")} · ${batch.checks} ${tr("detailed checks")}'
          ].join('\n'))),
        ],dividerBefore:const {'Combine'},items:const [('Combine','Combine'),('Save as Profile','Save as Profile')]),
    ]);
    final tools=Row(children:[
      Expanded(child:PopupMenuButton<String>(initialValue:reference,onSelected:(v)=>setState((){
        clearReference();reference=v;regions=[];revision++;
      }),itemBuilder:(_)=>[for(final name in ['Previous edit','Original','Recommended'])
        PopupMenuItem(value:name,child:Text(tr(name)))],
        child:SizedBox(height:48,child:Center(child:Text('${tr(reference)} ▾',maxLines:1,overflow:TextOverflow.ellipsis))))),
      Expanded(child:referenceControl(context)),
      IconButton(tooltip:tr('Inspect changes'),onPressed:inspect,icon:const _StudioIcon(Icons.center_focus_strong)),
      IconButton(tooltip:tr('Reset zoom'),onPressed:resetZoom,icon:const _StudioIcon(Icons.fit_screen)),
    ]);
    Widget action(String label,VoidCallback? onTap)=>Expanded(child:TextButton(onPressed:onTap,
      child:Text(tr(label),maxLines:1,overflow:TextOverflow.ellipsis)));
    final utilities=Row(children:[
      if(batch.choices.length>1)action('Compare any two',working?null:comparePair),
      if(batch.scores.isEmpty)action('Refresh scores',working?null:()=>evaluate(batch.choices,'Refresh scores'))
      else if(regions.isEmpty)Expanded(child:Text(explanation(),maxLines:2,overflow:TextOverflow.ellipsis,
        textAlign:TextAlign.end,style:Theme.of(context).textTheme.bodySmall)),
      for(int i=0;i<regions.length;i++)action('#${i+1}',()=>setState(()=>focusRegion(regions[i]))),
    ]);
    Widget variationMenu({bool roomy=false})=>PopupMenuButton<String>(enabled:!working,itemBuilder:(_)=>[
        for(final goal in _directions.keys)PopupMenuItem(value:goal,child:Text(tr(goal)))],
      onSelected:(goal)=>evaluate(autoVariations(edit,goal,s.autoLocks),goal),
      child:Container(height:roomy?null:48,constraints:const BoxConstraints(minHeight:48),
        padding:roomy?const EdgeInsets.symmetric(horizontal:12,vertical:8):EdgeInsets.zero,
        alignment:Alignment.center,decoration:BoxDecoration(color:_interactive,
          borderRadius:_desktop?_desktopControlRadius:BorderRadius.circular(24)),child:Text('${tr(_desktop?"Generate variations":"Refine")} ▾',
          textAlign:TextAlign.center,maxLines:roomy?2:1,overflow:TextOverflow.ellipsis)));
    Widget applyButton({bool roomy=false})=>FilledButton(style:FilledButton.styleFrom(minimumSize:const Size(0,48)),
      onPressed:working?null:()=>applyHere(index),child:Text(tr('Apply'),
        textAlign:TextAlign.center,maxLines:roomy?2:1,overflow:TextOverflow.ellipsis));
    final dock=Row(children:[
      if(s.reviewAuto)action('Keep current edit',working?null:()=>Navigator.pop(context)),
      Expanded(child:variationMenu()),
      const SizedBox(width:10),
      Expanded(child:applyButton()),
    ]);
    Widget desktopDock()=>LayoutBuilder(builder:(ctx,bar){
      final minAction=MediaQuery.textScalerOf(ctx).scale(16)*11;
      final actions=<Widget>[
        if(s.reviewAuto)TextButton(style:TextButton.styleFrom(minimumSize:const Size(0,48)),
          onPressed:working?null:()=>Navigator.pop(context),
          child:Text(tr('Keep current edit'),textAlign:TextAlign.center)),
        variationMenu(roomy:true),applyButton(roomy:true),
      ];
      final columns=math.min(actions.length,math.max(1,((bar.maxWidth+12)/(minAction+12)).floor()));
      final width=(bar.maxWidth-12*(columns-1))/columns;
      return Wrap(key:const ValueKey('windows-auto-actions'),alignment:WrapAlignment.end,
        spacing:12,runSpacing:8,children:[
          for(final action in actions)SizedBox(width:width,child:action),
        ]);
    });
    final content=PopScope(canPop:!comparing&&!menuActionPending&&!applying,child:ExcludeFocus(excluding:menuActionPending,child:AbsorbPointer(absorbing:comparing||menuActionPending,child:LayoutBuilder(builder:(ctx,box){
      final wide=box.maxWidth>=500&&box.maxWidth>box.maxHeight;
      final desktopGrid=_desktop&&box.maxWidth>=800;
      final spacious=desktopGrid&&wide&&box.maxWidth>=1080&&box.maxHeight>=520;
      final splitWidth=math.max(0.0,box.maxWidth-36);
      final resultWidth=desktopGrid?math.min(splitWidth*gridFraction,
        math.max(0.0,splitWidth-(spacious?300:240))):box.maxWidth*.55;
      final sideDetails=spacious&&showDetails&&resultWidth>=748;
      gridActive=desktopGrid;
      if(!desktopGrid)gridColumns=1;
      final compactStrip=!_desktop&&!wide&&box.maxHeight>=550&&MediaQuery.textScalerOf(ctx).scale(14)<=18;
      final strip=desktopGrid?LayoutBuilder(builder:(ctx,grid){
        final ids=desktopIds;
        final gap=spacious?_WinSpace.panel:_WinSpace.related;
        final minimum=math.max(204.0,MediaQuery.textScalerOf(ctx).scale(16)*12.75);
        final available=math.max(1.0,grid.maxWidth-16);
        final columns=math.min(ids.length,math.max(1,((available+gap)/(minimum+gap)).floor()));
        if(gridColumns!=columns){gridColumns=columns;revealCandidate();}
        final width=math.min(320.0,(available-gap*(columns-1))/columns);
        final height=_autoCardTitleHeight(context,ids.map((i)=>_recipeTitle(category(i))),width:width-18);
        final rows=(ids.length/columns).ceil();
        final artwork=(grid.maxHeight/rows-height-144).clamp(120.0,math.max(120.0,width*1.25)).toDouble();
        return SingleChildScrollView(key:const ValueKey('windows-auto-grid'),
          padding:const EdgeInsets.fromLTRB(8,8,8,12),child:Wrap(
          spacing:gap,runSpacing:gap,alignment:WrapAlignment.center,children:[for(final i in ids)desktopCandidate(i,height,width,artwork)]));
      }):SingleChildScrollView(key:const ValueKey('auto-result-strip'),controller:roll,
        scrollDirection:Axis.horizontal,child:compactStrip?
          Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            for(final i in batch.rankedIds)compactCandidate(i)]):
          IntrinsicHeight(child:Row(
          crossAxisAlignment:CrossAxisAlignment.stretch,children:[for(final i in batch.rankedIds)card(i,titleHeight)])));
      final panel=Column(mainAxisSize:MainAxisSize.min,children:[
        if(!spacious)...[
          SizedBox(height:48,child:tools),
          SizedBox(height:48,child:utilities),
        ],
        if(desktopGrid)LayoutBuilder(builder:(ctx,bar){
          final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
          final sort=LayoutBuilder(builder:(ctx,space)=>Row(children:[
            // Leave room for the dropdown arrow even when the translated
            // label or system text scale increases in a narrow result pane.
            ConstrainedBox(constraints:BoxConstraints(maxWidth:space.maxWidth*.45),
              child:Text('${tr('Sort')}: ',maxLines:1,overflow:TextOverflow.ellipsis)),
            Expanded(child:DropdownButton<String>(key:const ValueKey('windows-auto-sort'),isExpanded:true,
              value:desktopSort,items:[for(final mode in ['Quality','Saturation','Detail','Smoothness'])
                DropdownMenuItem(value:mode,child:Text(tr(mode),overflow:TextOverflow.ellipsis))],
              onChanged:(v){if(v!=null){setState(()=>desktopSort=v);revealCandidate();}})),
          ]));
          final details=IconButton(key:const ValueKey('windows-auto-details-toggle'),tooltip:tr('Inspect scores'),
            isSelected:showDetails,onPressed:(){setState(()=>showDetails=!showDetails);revealCandidate();},
            icon:const _StudioIcon(Icons.info_outline));
          if(!spacious)return Row(children:[Expanded(child:sort),details]);
          return Padding(padding:const EdgeInsets.fromLTRB(8,0,8,8),child:Wrap(
            spacing:_WinSpace.group,runSpacing:_gap,crossAxisAlignment:WrapCrossAlignment.center,children:[
              SizedBox(width:math.min(260.0*scale,bar.maxWidth-16),child:sort),
              if(spacious)candidateNavigation(),details,
            ]));
        }),
        if(desktopGrid&&refinementStages.isNotEmpty)SizedBox(height:34,
          child:ListView(scrollDirection:Axis.horizontal,children:[
            for(int i=0;i<refinementStages.length;i++)Padding(padding:const EdgeInsets.symmetric(horizontal:4),
              child:Chip(label:Text('${i+1}: ${tr(refinementStages[i])}'))),
          ])),
        if(desktopGrid&&applying)Text(tr('Applying result')),
        if(desktopGrid&&showDetails&&!sideDetails)Flexible(flex:2,child:desktopDetails()),
        Flexible(flex:3,fit:spacious?FlexFit.tight:FlexFit.loose,child:sideDetails?
          Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Expanded(child:strip),const VerticalDivider(width:12),
            SizedBox(width:280,child:desktopDetails()),
          ]):strip),
        SizedBox(height:6,child:working?const Center(child:LinearProgressIndicator()):null),
        if(spacious)Padding(padding:const EdgeInsets.fromLTRB(8,8,8,0),child:desktopDock())
        else SizedBox(height:50,child:dock),
      ]);
      return Padding(padding:const EdgeInsets.fromLTRB(12,0,12,8),child:Flex(
        direction:wide?Axis.horizontal:Axis.vertical,children:[
          if(!wide)SizedBox(height:48,child:heading),
          Expanded(child:spacious?Column(children:[
            Expanded(child:preview),
            SizedBox(height:48,child:tools),
            SizedBox(height:48,child:utilities),
          ]):preview),
          if(wide&&desktopGrid)Semantics(label:tr('Results width'),value:'${(resultWidth/splitWidth*100).round()}%',
            increasedValue:'${math.min(70,(gridFraction*100).round()+5)}%',
            decreasedValue:'${math.max(45,(gridFraction*100).round()-5)}%',
            onIncrease:()=>setState(()=>gridFraction=math.min(.70,gridFraction+.05)),
            onDecrease:()=>setState(()=>gridFraction=math.max(.45,gridFraction-.05)),
            child:MouseRegion(cursor:SystemMouseCursors.resizeColumn,child:GestureDetector(
              key:const ValueKey('windows-auto-divider'),behavior:HitTestBehavior.opaque,
              onDoubleTap:()=>setState(()=>gridFraction=.60),
              onHorizontalDragUpdate:(d)=>setState((){
                final direction=Directionality.of(ctx)==TextDirection.rtl?-1:1;
                gridFraction=(gridFraction-direction*d.delta.dx/splitWidth).clamp(.45,.70).toDouble();
              }),child:const VerticalDivider(width:12))))
          else if(wide)const SizedBox(width:12),
          SizedBox(width:wide?resultWidth:null,
            height:wide?null:compactStrip?326.0:math.min(box.maxHeight*.57,MediaQuery.textScalerOf(ctx).scale(14)>18?460.0:392.0),
            child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[
              if(wide)SizedBox(height:48,child:heading),
              Flexible(child:spacious?Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:panel):panel),
            ])),
        ]));
    }))));
    if(!_desktop)return content;
    return Focus(canRequestFocus:false,skipTraversal:true,onKeyEvent:(_,event)=>suggestionKey(event),child:content);
  }
}

// The live result filmstrip and offline Help use the same card surface,
// caption sizing, selection border and typography. Help supplies its own
// illustrated artwork and inert actions; this helper never renders a proof.
TextStyle _autoCardTitleStyle(BuildContext context)=>Theme.of(context).textTheme.bodyMedium!
  .copyWith(fontWeight:FontWeight.w700,color:_primaryText);

double _autoCardTitleHeight(BuildContext context,Iterable<String> titles,{double width=118}){
  var height=0.0;
  for(final title in titles){
    final painter=TextPainter(text:TextSpan(text:title,style:_autoCardTitleStyle(context)),
      textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context),
      maxLines:2,ellipsis:'…')..layout(maxWidth:width);
    height=math.max(height,painter.height);painter.dispose();
  }
  return height;
}

Widget _autoResultCard(BuildContext context,{
  required Key materialKey,required bool selected,required String title,required String score,
  required double titleHeight,required Duration duration,required Widget artwork,
  required VoidCallback onPick,required List<Widget> footer,double width=136,double artworkHeight=82,double footerHeight=48,
})=>SizedBox(width:width,child:Padding(padding:const EdgeInsets.all(3),child:Material(
  key:materialKey,animationDuration:duration,clipBehavior:Clip.antiAlias,
  color:selected?_lilacWash:_interactive,
  shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),
    side:BorderSide(color:selected?_accentInk:_hairline,width:selected?2:1)),
  child:Padding(padding:const EdgeInsets.symmetric(vertical:6),child:FittedBox(alignment:Alignment.topCenter,fit:BoxFit.scaleDown,child:SizedBox(width:width-10,child:Column(
    mainAxisSize:MainAxisSize.min,children:[
    Semantics(selected:selected,child:InkWell(onTap:onPick,child:Column(children:[
      SizedBox(height:artworkHeight,width:width-16,child:artwork),
      const SizedBox(height:4),
      SizedBox(width:width-18,height:titleHeight,child:Center(child:Text(title,
        maxLines:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,style:_autoCardTitleStyle(context)))),
      Text(score),
    ]))),
    SizedBox(height:footerHeight,child:footer.isEmpty?null:FittedBox(fit:BoxFit.scaleDown,child:SizedBox(width:width-12,
      child:Column(mainAxisSize:MainAxisSize.min,children:footer)))),
  ])))))));
