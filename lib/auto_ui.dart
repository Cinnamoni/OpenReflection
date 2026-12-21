part of 'main.dart';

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
List<int> _autoShortlist(List<_AutoRank> ranked,int limit,String Function(int) style){
  final selected=<int>{};
  void add(int id){if(selected.length<limit)selected.add(id);}
  for(final r in ranked.take(5))add(r.id);
  for(final r in _autoPicks(ranked))add(r.id);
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
  int selected=0;
  _AutoResults(this.choices,this.scores,this.drafts,this.checks);
  String score(int i)=>'${scores[i].toStringAsFixed(1)}/100';
}

extension _AutoUI on _StudioState {
  void cancelAuto(){
    if(!analysing)return;
    setState((){autoRun++;analysing=false;});
    bridge.invokeMethod<void>('closeOptions');
  }

  Widget autoButton()=>LayoutBuilder(builder:(ctx,box){
    final wide=box.maxWidth>=MediaQuery.textScalerOf(ctx).scale(42)+28;
    return TextButton(
      onLongPress:timing,onPressed:ready&&!analysing?smartAuto:null,
      style:TextButton.styleFrom(minimumSize:const Size(42,48),padding:EdgeInsets.zero),
      child:Row(mainAxisSize:MainAxisSize.min,children:[
        if(wide)...[const Icon(Icons.auto_awesome_outlined,size:18),const SizedBox(width:5)],
        const Flexible(child:Text('Auto',maxLines:1)),
      ]));
  });

  Widget autoStatus(){
    final stage=tr(autoWidth==0?'Reading image':autoWidth==150?'Scoring drafts':autoWidth==300?'Checking shortlist':'Checking detail');
    return SizedBox(height:math.max(48.0,MediaQuery.textScalerOf(context).scale(15)*2.5),
      child:Row(children:[
        const SizedBox(width:8),
        Icon(Icons.auto_awesome_outlined,color:_accentInk,size:19),
        const SizedBox(width:8),
        Expanded(child:Semantics(liveRegion:true,child:Text(stage,maxLines:2,
          overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:15,fontWeight:FontWeight.w600)))),
        if(autoWidth!=0)Text('$autoStep / $autoCount',style:TextStyle(color:_accentInk,fontSize:14)),
        IconButton(tooltip:tr('Cancel Auto'),onPressed:cancelAuto,icon:const Icon(Icons.close_outlined)),
      ]));
  }

  Widget autoBanner(_AutoResults results){
    final i=results.selected;
    final profile=tr(_autoLabels[i]);
    return Material(color:highContrast?surface:_interactive,
      shape:RoundedRectangleBorder(borderRadius:_cardRadius,
        side:BorderSide(color:highContrast?_primaryText:_accentInk.withAlpha(95))),
      child:SizedBox(height:math.max(48.0,MediaQuery.textScalerOf(context).scale(14)*2.5),
        child:Row(children:[
          const SizedBox(width:10),
          Icon(Icons.auto_awesome_outlined,color:_accentInk,size:18),
          const SizedBox(width:8),
          Expanded(child:Semantics(liveRegion:true,child:Text('$profile · ${results.score(i)}',
            maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w600)))),
          TextButton(onPressed:()=>compareAuto(results),child:Text(tr('Compare'))),
          IconButton(tooltip:tr('Dismiss suggestions'),onPressed:()=>setState(()=>autoResults=null),
            icon:const Icon(Icons.close_outlined,size:19)),
        ])));
  }

  Future<void> compareAuto(_AutoResults results)async{
    final ticket=generation;
    final previews=[for(final c in results.choices)
      bridge.invokeMethod<Uint8List>('optionPreview',{...c,'previewWidth':600}).catchError((_)=>null)];
    int? choice;
    try{
      choice=await showModalBottomSheet<int>(context:context,useSafeArea:true,
        isScrollControlled:true,backgroundColor:surface,
        showDragHandle:true,builder:(ctx)=>SafeArea(child:SingleChildScrollView(
          padding:const EdgeInsets.fromLTRB(_inset,0,_inset,_inset),
          child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Row(children:[
              Expanded(child:Text(tr('Auto suggestions'),style:Theme.of(ctx).textTheme.titleLarge)),
              IconButton(tooltip:tr('Close'),onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close_outlined)),
            ]),
            Text('${results.drafts} ${tr("drafts")} · ${results.checks} ${tr("detailed checks")}',
              style:TextStyle(color:_accentInk,fontSize:15,fontWeight:FontWeight.w600)),
            const SizedBox(height:6),
            Text(tr('Auto screens small drafts, checks a diverse shortlist, then ranks detailed previews using scene-adaptive colour, gradients, detail, contrast, grain and neutral accuracy. Tap to zoom.'),
              style:Theme.of(ctx).textTheme.bodyMedium),
            for(int i=0;i<results.choices.length;i++)
              autoCard(ctx,results,i,previews[i]),
          ]))));
    }finally{
      await bridge.invokeMethod<void>('closeOptions');
    }
    if(!mounted||ticket!=generation||choice==null||choice==results.selected)return;
    // Switching suggestions stays within a single Auto undo step.
    results.selected=choice;
    values={...results.choices[choice]};
    render();
    setState(()=>autoResults=results);
  }

  Widget autoCard(BuildContext ctx,_AutoResults results,int i,Future<Uint8List?> preview){
    final edit=results.choices[i],selected=i==results.selected;
    final profile=catalog['Profile'][edit['Profile']];
    final colour=catalog['Color'][edit['Color']];
    final mode=catalog[profile=='Manga'?'Mono':'Dither'][edit['Dither']];
    final caption=optionName('Dither',mode,proEdit);
    return Padding(padding:const EdgeInsets.only(top:12),child:Semantics(selected:selected,
      child:Material(clipBehavior:Clip.antiAlias,
        color:selected?_lilacWash:highContrast?surface:_interactive,
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20),
          side:BorderSide(color:selected?_accentInk:highContrast?_primaryText:_hairline,width:selected?2:1)),
        child:InkWell(onTap:()=>Navigator.pop(ctx,i),child:Padding(
          padding:const EdgeInsets.all(12),child:Row(children:[
            SizedBox(width:MediaQuery.sizeOf(ctx).width<360?72:92,
              child:AspectRatio(aspectRatio:.75,child:ClipRRect(borderRadius:BorderRadius.circular(12),
                child:FutureBuilder<Uint8List?>(future:preview,builder:(_,s){
                  final bytes=s.data;
                  if(bytes==null)return Center(child:s.connectionState==ConnectionState.done?
                    const Icon(Icons.broken_image_outlined):const CircularProgressIndicator());
                  return Tooltip(message:tr('Zoom preview'),child:InkWell(onTap:()=>zoomAuto(ctx,bytes),
                    child:Stack(fit:StackFit.expand,children:[
                      Image.memory(bytes,fit:BoxFit.cover),
                      const Positioned(bottom:4,right:4,child:CircleAvatar(radius:14,
                        backgroundColor:Colors.black87,child:Icon(Icons.zoom_in_outlined,color:Colors.white,size:18))),
                    ])));
                })))),
            const SizedBox(width:12),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Wrap(spacing:6,runSpacing:4,crossAxisAlignment:WrapCrossAlignment.center,children:[
                Text(results.score(i),style:TextStyle(color:_accentInk,fontSize:16,fontWeight:FontWeight.w700)),
                Text(tr(_autoLabels[i]),style:TextStyle(fontSize:13,color:_accentInk)),
              ]),
              const SizedBox(height:4),
              Text(profile,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w600)),
              Text('$colour · $caption',style:Theme.of(ctx).textTheme.bodyMedium),
              const SizedBox(height:6),
              Text('${tr("Saturation")} ${edit["Saturation"]}% · ${tr("Strength")} ${edit["Strength"]}%',
                style:TextStyle(fontSize:13,color:_primaryText)),
              const SizedBox(height:6),
              Wrap(spacing:5,crossAxisAlignment:WrapCrossAlignment.center,children:[
                Icon(selected?Icons.check_circle_outlined:Icons.arrow_forward,size:17,color:_accentInk),
                Text(tr(selected?'Applied':'Apply'),style:TextStyle(color:_accentInk,fontWeight:FontWeight.w600)),
              ]),
            ])),
          ]))))));
  }

  Future<void> zoomAuto(BuildContext ctx,Uint8List bytes)=>showDialog<void>(context:ctx,
    builder:(dialog)=>Dialog.fullscreen(backgroundColor:Colors.black,child:SafeArea(child:Stack(
      fit:StackFit.expand,children:[
        InteractiveViewer(maxScale:8,child:Image.memory(bytes,fit:BoxFit.contain,filterQuality:FilterQuality.none)),
        Positioned(top:6,right:6,child:IconButton.filled(tooltip:tr('Close'),
          onPressed:()=>Navigator.pop(dialog),icon:const Icon(Icons.close_outlined))),
      ]))));
}
