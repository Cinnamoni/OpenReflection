part of 'main.dart';

// Filter by name, preserving IDs for shared looks, undo and old projects.
const _animeOptimized='Anime Optimized';
const _artProfile='Art';
const _photosOptimized='Photos';
const _grayscaleProfile='Grayscale';
const _oneBitProfile='1-bit Colour';
const _grayDither='Grayscale Diffusion';
const _oneBitDither='1-bit Colour';
const _retroDither='Pocket 1-bit';
const _binaryInkNames=['Black','Red','Yellow','Green','Blue'];
const _binaryThresholdNames=['Photo','Manga threshold','Line art'];
const _binaryThresholdTips=['Preserve smooth photographic tones.','Clean pale paper and retain mid-tone screens.','Keep strokes dark and suppress faint background texture.'];
bool binaryThresholdDither(String method)=>method==_oneBitDither;
String binaryThresholdName(num? value)=>_binaryThresholdNames[(value??0).round().clamp(0,2).toInt()];
bool binaryInkDither(String method)=>method==_oneBitDither||method==_retroDither;
String binaryInkName(num? value)=>_binaryInkNames[(value??0).round().clamp(0,_binaryInkNames.length-1).toInt()];
const _skipperAnime='Skipper Anime';
const _skipperBalanced='Skipper Balanced';
const _skipperStronger='Skipper Stronger Fills';
const _skipperSmooth='Skipper Smooth';
const _skipperVivid='Skipper Vivid';
const _skipperIdeal='Skipper Ideal';
const _skipperRefined='Skipper Refined';
const _skipperExperimentalTables={_skipperIdeal:'Ideal',_skipperVivid:'Ideal',_skipperRefined:'Skipper Refined'};
const _skipperNightPortrait='Skipper Night Portrait';
const _neonProfiles=['Violet Fidelity','Neon Balance','Neon Pop'];
const _pastelProfiles=['Pastel Fidelity','Pastel Balance','Pastel Silk'];
const _skipperMethods={
  _skipperBalanced:_skipperBalanced,
  _skipperIdeal:_skipperBalanced,
  _skipperVivid:'Official',
  _skipperRefined:_skipperBalanced,
  _skipperStronger:_skipperStronger,
  _skipperNightPortrait:_skipperNightPortrait,
  'Violet Fidelity':'Violet Fidelity',
  'Neon Balance':'Neon Balance',
  'Neon Pop':'Neon Pop',
  'Pastel Fidelity':'Pastel Fidelity',
  'Pastel Balance':'Pastel Balance',
  'Pastel Silk':'Pastel Silk',
};
const _profiles=['Default',_photosOptimized,_animeOptimized,_grayscaleProfile,_oneBitProfile,'Anime',_skipperAnime,_skipperBalanced,_skipperIdeal,_skipperVivid,_skipperSmooth,_skipperRefined,_skipperStronger,'Neon Balance','Pastel Balance','Cel Shade','People','Nature','Seascape','Manga',
  'Golden Hour','Woodland','Blossom','Backlight','Graphic Art',_artProfile];

// Both the manual preview and Auto resolve the same preset by catalogue name.
const _sceneRecipes={
  'Golden Hour':(colour:'Amber Light',mode:'Serpentine Jarvis',saturation:110,contrast:105,brightness:2,
    sharpness:10,clarity:12,strength:100,edges:48,adaptive:12),
  'Woodland':(colour:'Leaf Green',mode:'Adaptive',saturation:114,contrast:108,brightness:1,
    sharpness:20,clarity:23,strength:100,edges:72,adaptive:24),
  'Blossom':(colour:'Petal Pink',mode:'Adaptive ordered',saturation:112,contrast:101,brightness:3,
    sharpness:8,clarity:6,strength:98,edges:42,adaptive:8),
  'Backlight':(colour:'Shadow Detail',mode:'Serpentine Sierra',saturation:108,contrast:98,brightness:4,
    sharpness:16,clarity:16,strength:100,edges:52,adaptive:18),
  'City Lights':(colour:'Neon Contrast',mode:'Spectra Ostromoukhov',saturation:118,contrast:109,brightness:0,
    sharpness:18,clarity:15,strength:100,edges:66,adaptive:20),
  'Graphic Art':(colour:'Poster Colour',mode:'Bayer 8 × 8',saturation:116,contrast:112,brightness:0,
    sharpness:12,clarity:5,strength:96,edges:90,adaptive:0),
};

Map<String,num>? sceneRecipe(String name,Map catalog,Map<String,num> base,{bool applySceneTable=false}){
  if(name==_skipperSmooth){
    final profile=(catalog['Profile'] as List).indexOf(name);
    final colour=(catalog['Color'] as List).indexOf(name);
    final mode=(catalog['Dither'] as List).indexOf('Serpentine Floyd–Steinberg');
    if(profile<1||colour<1||mode<1)return null;
    return {...base,'Profile':profile,'Color':colour,'Dither':mode,
      'Filter':0,'Texture':0,'PC-98':0,tableBrightnessKey(colour):0,
      'Saturation':100,'Contrast':100,'Brightness':0,'Clarity':0,
      'Strength':100,'Smart strength':0,'Edge damping':0,'Edges':0,
      'Sharpening':0,'Sharpness':0,'Adaptive sharpening':0,'Ideal softening':0};
  }
  if(name==_artProfile){
    final profile=(catalog['Profile'] as List).indexOf(name);
    final colour=(catalog['Color'] as List).indexOf('Skipper Refined');
    final mode=(catalog['Dither'] as List).indexOf('Official');
    final gallery=(catalog['Filter'] as List?)?.indexOf('Gallery')??-1;
    if(profile<1||colour<1||mode<1||gallery<1)return null;
    // The existing Gallery filter supplies a gentle aged-canvas tone.
    // Use the current Balanced LUT without its automatic Hybrid pipeline;
    // Calibrated Floyd–Steinberg is a full-strength serpentine pass.
    return {...base,'Profile':profile,'Color':colour,'Dither':mode,
      'Filter':gallery,'Texture':0,'PC-98':0,tableBrightnessKey(colour):0,
      'Saturation':100,'Contrast':100,'Brightness':0,'Clarity':0,
      'Strength':100,'Smart strength':0,'Edge damping':0,'Edges':0,
      'Sharpening':0,'Sharpness':0,'Adaptive sharpening':0};
  }
  if(name==_grayscaleProfile||name==_oneBitProfile){
    final profile=(catalog['Profile'] as List).indexOf(name);
    final dithers=catalog['Dither'] as List;
    // Older catalogues without Retro can still use the original binary finish.
    final mode=dithers.indexOf(name==_grayscaleProfile?_grayDither:
      dithers.contains(_retroDither)?_retroDither:_oneBitDither);
    if(profile<1||mode<1)return null;
    return {...base,'Profile':profile,'Color':0,'Dither':mode,'PC-98':0,
      'Saturation':0,'Contrast':100,'Brightness':0,'Clarity':0,
      'Strength':100,'Smart strength':0,'Edge damping':0,'Sharpening':0,
      'Sharpness':0,'Adaptive sharpening':0,'Ideal softening':0,
      '1-bit ink':(base['1-bit ink']??0).round().clamp(0,4),
      '1-bit threshold':(base['1-bit threshold']??0).round().clamp(0,2),
      'Invert 1-bit':(base['Invert 1-bit']??0).round().clamp(0,1)};
  }

  if(name==_photosOptimized){
    final profile=(catalog['Profile'] as List).indexOf(name);
    final colour=(catalog['Color'] as List).indexOf('Skipper Refined');
    final mode=(catalog['Dither'] as List).indexOf('Skipper Balanced');
    if(profile<1||colour<1||mode<1)return null;
    return {...base,'Profile':profile,'Color':colour,'Dither':mode,'PC-98':0,
      'Saturation':105,'Contrast':104,'Brightness':0,'Clarity':8,
      'Strength':100,'Smart strength':0,'Edge damping':0,'Sharpening':1,
      'Sharpness':8,'Adaptive sharpening':0,'Ideal softening':0,
      tableBrightnessKey(colour):0};
  }

  if(name==_animeOptimized){
    final profile=(catalog['Profile'] as List).indexOf(name);
    final colour=(catalog['Color'] as List).indexOf('Skipper Refined');
    final mode=(catalog['Dither'] as List).indexOf('Skipper Balanced');
    if(profile<1||colour<1||mode<1)return null;
    return {...base,'Profile':profile,'Color':colour,'Dither':mode,'PC-98':0,
      'Saturation':105,'Contrast':104,'Brightness':0,'Clarity':6,
      'Strength':100,'Smart strength':0,'Edge damping':0,'Sharpening':0,
      'Sharpness':0,'Adaptive sharpening':0,'Ideal softening':0,
      tableBrightnessKey(colour):0};
  }

  if(name==_skipperAnime||_skipperMethods.containsKey(name)){
    final profile=(catalog['Profile'] as List).indexOf(name);
    final colours=catalog['Color'] as List;
    final imported=colours.indexOf('Imported');
    final experimental=_skipperExperimentalTables[name];
    final colour=experimental!=null?colours.indexOf(experimental):
        catalog['animeCameraImport']==true&&imported>0&&base['Color']==imported
        ?imported:colours.indexOf('Skipper');
    final mode=(catalog['Dither'] as List).indexOf(_skipperMethods[name]??'Adaptive');
    if(profile<1||colour<1||mode<1)return null;
    return {...base,'Profile':profile,'Color':colour,'Dither':mode,'PC-98':0,
      'Strength':100,'Smart strength':0,
      if(name!=_skipperAnime)...{
        'Edge damping':0,'Sharpening':0,'Sharpness':0,'Adaptive sharpening':0,
      }};
  }
  final recipe=_sceneRecipes[name];
  if(recipe==null)return null;
  final profile=(catalog['Profile'] as List).indexOf(name);
  // Auto respects disabled calibration. An explicit scene selection owns its table.
  final colour=!applySceneTable&&base['Color']==0?0:(catalog['Color'] as List).indexOf(recipe.colour);
  final mode=(catalog['Dither'] as List).indexOf(recipe.mode);
  if(profile<0||colour<0||mode<0)return null;
  return {...base,'Profile':profile,'Color':colour,'Dither':mode,'PC-98':0,
    'Saturation':recipe.saturation,'Contrast':recipe.contrast,'Brightness':recipe.brightness,
    'Sharpness':recipe.sharpness,'Clarity':recipe.clarity,'Strength':recipe.strength,
    'Edges':recipe.edges,'Adaptive sharpening':recipe.adaptive,
    'Smart strength':(recipe.mode=='Adaptive'||recipe.mode.startsWith('Adaptive '))?1:0};
}
// Freeze the legacy classification at the current generation. Do not
// derive it from _profiles: future registered profiles are active by default.
// The older internal "Skipper Balanced" key is displayed as Skipper Legacy.
const _legacyProfiles={
  'Default','Anime',_skipperAnime,_skipperBalanced,_skipperStronger,
  'Neon Balance','Pastel Balance','Cel Shade','People','Nature','Seascape',
  'Manga','Golden Hour','Woodland','Blossom','Backlight','Graphic Art',
};
// Already hidden renderer slots and consolidated variants are not Legacy
// picker entries. Preserve their existing visibility in both editors.
const _hiddenProfileVariants={
  'Standard','Painting','Night','Architecture','Sunset','Snow','Macro',
  'Food','Watercolour','Comics','Document','Neon','Orchid','RGB full',
  'Lab full','Lab errRGB full','Kuwahara','City Lights',_skipperNightPortrait,
  'Violet Fidelity','Neon Pop','Pastel Fidelity','Pastel Silk',
};
List<int> _profileIds(List names,{bool pro=true}){
  bool eligible(String name)=>name.isNotEmpty&&!_retiredProfiles.contains(name)&&
    !_hiddenProfileVariants.contains(name)&&(pro||!_legacyProfiles.contains(name));
  // Keep familiar ordering and native IDs, then append any newly registered
  // profile automatically, without a second Quick Edit registration.
  final ordered=<String>{
    if(!pro)...[_skipperRefined,_skipperIdeal,_skipperVivid],
    ..._profiles,...names.whereType<String>(),
  };
  return [for(final name in ordered)if(eligible(name)&&names.contains(name))names.indexOf(name)];
}

// Hide redundant variants without changing stable native catalog IDs.
const _hiddenDitherVariants={_skipperNightPortrait,'Violet Fidelity','Neon Pop','Pastel Fidelity','Pastel Silk'};
// The native catalogue also serves project restoration. Filter only choices,
// keeping the same indices even when a saved edit uses an archived recipe.
bool _archived(Map? catalog,String category,Object? name){
  final keys=switch(category){
    'Profile'=>catalog?['archivedProfiles'],
    'Color'=>catalog?['archivedColors'],
    _=>null,
  };
  return keys is List&&keys.contains(name);
}
List<int> catalogOptionIds(String category,List names,{bool pro=true,Map? catalog}){
  final ids=category=='Profile'?_profileIds(names,pro:pro):
    [for(int i=0;i<names.length;i++)if(names[i]!=''&&(category!='Dither'||!_hiddenDitherVariants.contains(names[i])))i];
  return ids.where((i)=>!_archived(catalog,category,names[i])).toList();
}
String consolidatedProfile(String name)=>switch(name){
  _skipperNightPortrait=>_skipperBalanced,
  'Violet Fidelity'||'Neon Pop'||'City Lights'=>'Neon Balance',
  'Pastel Fidelity'||'Pastel Silk'=>'Pastel Balance',
  _=>name,
};

// Store names per category so sorting and filtered lists never change renderer IDs.
class _Shelf {
  final entries=<String,List<String>>{};
  void restore(String? data){
    if(data==null)return;
    try{
      final saved=jsonDecode(data);
      if(saved is Map){
        for(final e in saved.entries){
          if(e.value is List){
            final key=e.key as String;
            entries[key]=(e.value as List).whereType<String>().map((n)=>
                key.endsWith('/Dither')&&n=='Adaptive regional'?'Adaptive':
                key.endsWith('/Color')&&const ['Prism 6','Standard','Standard+','Official','Enhanced Official','Paperlesspaper DKE 13.3','PhotoPainter','ESP32 Spectra E6'].contains(n)?'Skipper':
                key.endsWith('/Profile')?_retiredProfiles.contains(n)?_skipperBalanced:consolidatedProfile(n):
                key.endsWith('/Dither')&&_hiddenDitherVariants.contains(n)?consolidatedProfile(n):n=='Balanced'?'Reduced':n).toSet().toList();
          }
        }
      }
    }on FormatException{entries.clear();}
  }
  List<String> read(String key)=>entries.putIfAbsent(key,()=>[]);
  Future<void> save() => bridge.invokeMethod<void>('optionShelf',jsonEncode(entries));
  Future<void> used(String category,String name){
    final names=read('recent/$category')..remove(name)..insert(0,name);
    if(names.length>8)names.removeRange(8,names.length);
    return save();
  }
}

const experimentalDithers=['Riemersma','Heckbert','Burkes','Sierra-2','Arithmetic ADD',
  'Arithmetic XOR','Interleaved Gradient Noise','Dot Diffusion','Direct Search','TPDF'];

String _family(String name){
  final n=name.toLowerCase();
  if(['adaptive','adaptive ordered','profile default','default'].contains(n))return 'Recommended';
  if(RegExp('bayer|ordered|checker|triple|matrix|coarse|cluster').hasMatch(n))return 'Ordered';
  if(n=='official'||name==_oneBitDither||_skipperMethods.containsKey(name))return 'Error diffusion';
  if(RegExp('sierra|stucki|floyd|atkinson|gradient|diffusion|serpentine|ostromoukhov|jarvis|burkes').hasMatch(n))return 'Error diffusion';
  if(RegExp('fractal|fingerprint|honeycomb|sakura|star|stippl|tone|pocket|dot|rosette|truchet|diagonal').hasMatch(n))return 'Artistic';
  return 'Other';
}

// Browsing state belongs to the editor, not the render recipe or modal route.
// Keep the order when returning mid-list: promoting the newly selected item
// to the first row would otherwise move it away from the previous viewport.
class _CataloguePosition{
  String group='All';
  int? view;
  double offset=0;
  List<String> order=const [];
  List<dynamic> names=const [];
}

// A browser can replace its Scrollable when switching grid/list or when a
// search temporarily has no results. New positions must use the current
// viewport, not the immutable offset from the original route opening.
class _CatalogueScrollController extends ScrollController{
  double nextOffset;
  _CatalogueScrollController(this.nextOffset):super(keepScrollOffset:false);
  @override double get initialScrollOffset=>nextOffset;
}

class _OptionBrowser extends StatefulWidget {
  final String category;
  final List names;
  final int selected;
  final Map<String,num> Function(int) settings;
  final _Shelf? shelf;
  final bool pro;
  final Map<String,Uint8List>? shared;
  final int? recommendation;
  final Map? catalog;
  String label(int id){
    final name=names[id] as String;
    if(category=='Dither'&&name==_skipperBalanced&&catalog!=null){
      return recipeLabel(category,name,catalog!,settings(id));
    }
    return optionName(category,name,pro);
  }
  final bool allowAudition;
  final bool conserveMotion;
  final VoidCallback? onInspectedSelection;
  final String? derivativeBase;
  final Set<int>? marked;
  final _CataloguePosition? position;
  final ValueChanged<int>? dockSelect;
  const _OptionBrowser(this.category,this.names,this.selected,this.settings,{super.key,this.catalog,this.dockSelect,this.marked,this.shelf,this.pro=true,this.shared,this.recommendation,this.allowAudition=false,this.conserveMotion=false,this.onInspectedSelection,this.derivativeBase,this.position});
  bool get quickProfile=>category=='Profile'&&!pro;
  List<int> get availableIds=>catalogOptionIds(category,names,pro:pro,catalog:catalog);
  @override State<_OptionBrowser> createState()=>_OptionBrowserState();
}

class _OptionBrowserState extends State<_OptionBrowser> with SingleTickerProviderStateMixin{
  String label(int id)=>widget.label(id);
  String note(int id){
    final name=widget.names[id] as String;
    final hybrid=widget.category=='Dither'&&name==_skipperBalanced;
    return optionDescription(widget.category,name,derivativeBase:widget.derivativeBase,
      catalog:widget.catalog,edit:hybrid?widget.settings(id):null);
  }
  String query='';
  static final _viewPreferences=<String,int>{};
  late int view=widget.marked!=null?0:_viewPreferences[widget.category]??
    (const ['Profile','Color','Dither'].contains(widget.category)?0:1);
  bool get listTiles=>view==0;
  bool get compactTiles=>view==2;
  late final viewArrival=AnimationController(vsync:this,value:1,
    duration:const Duration(milliseconds:_Motion.fast));
  bool get animateView=>!widget.conserveMotion&&_decorativeMotionEnabled(context);
  void finishView(){if(viewArrival.value!=1){viewArrival.stop();viewArrival.value=1;}}
  @override void didChangeDependencies(){super.didChangeDependencies();if(!animateView)finishView();}
  @override void didUpdateWidget(covariant _OptionBrowser old){
    super.didUpdateWidget(old);if(!animateView)finishView();
  }
  void changeView(int next){
    final changed=view!=next;
    setState((){view=next;_viewPreferences[widget.category]=next;});
    resetPosition();
    if(changed&&scroll.hasClients&&animateView)viewArrival.forward(from:0);else finishView();
  }
  final search=TextEditingController();
  final cache=<int,Uint8List>{};
  final visible=<int,int>{};
  final queue=<int>[];
  final failed=<int>{};
  bool running=false,inspecting=false;
  Timer? schedule;
  late final _CatalogueScrollController scroll;
  List<String> restoredOrder=const [],currentOrder=const [];

  @override void initState(){
    super.initState();
    final saved=widget.position;
    double offset=0;
    if(saved!=null){
      // At the top, retain the normal selected-first All catalogue on reopen.
      // Only resume a collection when there is an actual scrolled viewport.
      if(saved.offset>0&&saved.view==view&&listEquals(saved.names,widget.names)&&
          (saved.group!='Recommended'||widget.recommendation!=null)){
        group=saved.group;
        offset=saved.offset;
        if(offset>0)restoredOrder=List.of(saved.order);
      }else{
        saved.group='All';saved.offset=0;saved.order=const [];
      }
      saved.names=List.of(widget.names);
    }
    scroll=_CatalogueScrollController(offset);
    scroll.addListener(rememberPosition);
  }

  void rememberPosition(){
    final offset=scroll.hasClients&&scroll.position.hasContentDimensions?
      scroll.offset.clamp(0.0,scroll.position.maxScrollExtent).toDouble():0.0;
    scroll.nextOffset=offset;
    final saved=widget.position;
    // Search results are temporary; never replace the unfiltered position
    // with an offset in a different, usually much shorter list.
    if(saved==null||query.isNotEmpty)return;
    saved.group=group;
    saved.view=view;
    saved.offset=offset;
    saved.order=currentOrder;
  }

  void resetPosition(){
    restoredOrder=const [];
    scroll.nextOffset=0;
    if(scroll.hasClients)scroll.jumpTo(0);
    if(query.isEmpty){
      final saved=widget.position;
      if(saved!=null){
        saved.group=group;saved.view=view;saved.offset=0;saved.order=const [];
      }
    }
  }

  void select(int id){
    rememberPosition();
    if(widget.dockSelect!=null){widget.dockSelect!(id);return;}
    Navigator.pop(context,id);
  }

  @override void dispose(){
    schedule?.cancel();
    viewArrival.dispose();
    search.dispose();
    scroll.dispose();
    // Disposal is best-effort; active catalogue transitions still await cleanup.
    bridge.invokeMethod<void>('closeOptions').catchError((_){});
    super.dispose();
  }

  // Only mounted tiles can enqueue work. Rapid scrolling drops unseen rows.
  void appear(int id){
    visible[id]=(visible[id]??0)+1;
    if(cache.containsKey(id)||failed.contains(id)||queue.contains(id))return;
    if(id==widget.selected){queue.insert(0,id);}else{queue.add(id);}
    schedule??=Timer(Duration.zero,(){schedule=null;pump();});
  }
  void disappear(int id){
    if((visible[id]??0)>1){visible[id]=visible[id]!-1;return;}
    visible.remove(id);
    queue.remove(id);
  }
  Future<Uint8List?> request(int id,int width)async{
    try{
      final args={...widget.settings(id),'previewWidth':width};
      final pool=width==120?widget.shared:null;
      final key=pool==null?'':jsonEncode(args);
      final hit=pool?[key];
      if(hit!=null&&hit.isNotEmpty)return hit;
      if(hit!=null)pool?.remove(key);
      final bytes=await bridge.invokeMethod<Uint8List>('optionPreview',args);
      // A failed encoder may reply with empty bytes. Never hand those to
      // Image.memory or poison the reusable catalogue thumbnail cache.
      if(bytes==null||bytes.isEmpty)return null;
      if(mounted&&pool!=null){
        if(pool.length>=64)pool.remove(pool.keys.first);
        pool[key]=bytes;
      }
      return bytes;
    }catch(_){return null;}
  }
  Future<void> pump()async{
    if(running||inspecting||!mounted)return;
    running=true;
    try{
      while(mounted&&!inspecting&&queue.isNotEmpty){
        final id=queue.removeAt(0);
        if(!visible.containsKey(id)||cache.containsKey(id))continue;
        final bytes=await request(id,120);
        if(!mounted)return;
        setState((){
          if(bytes==null){failed.add(id);}else{cache[id]=bytes;}
        });
      }
    }finally{running=false;}
  }
  Future<void> inspect(int id)async{
    if(inspecting)return;
    inspecting=true;
    FocusScope.of(context).unfocus();
    var image=request(id,600);
    Future<Uint8List?>? reportedAttempt;
    bool painted=false,decodeFailed=false;
    ModalRoute<dynamic>? inspectionRoute;
    Widget inspection(BuildContext ctx){
      inspectionRoute=ModalRoute.of(ctx);
      return StatefulBuilder(
      builder:(inner,update)=>FutureBuilder<Uint8List?>(future:image,builder:(_,snapshot){
        final attempt=image;
        final awaitingReply=snapshot.connectionState!=ConnectionState.done;
        final received=!awaitingReply&&!decodeFailed&&snapshot.data?.isNotEmpty==true;
        final valid=received&&painted;
        final loading=awaitingReply||received&&!painted;
        final bytes=received?snapshot.data:null;
        final thumbnail=loading?cache[id]:null;
        final move=!widget.conserveMotion&&_decorativeMotionEnabled(ctx);
        void reportFrame({required bool failed}){
          if(identical(reportedAttempt,attempt))return;
          reportedAttempt=attempt;
          // The native reply is only encoded bytes. A fresh frame must
          // paint before the badge disappears or Apply becomes actionable.
          WidgetsBinding.instance.addPostFrameCallback((_){
            if(!inner.mounted||!identical(image,attempt))return;
            update((){painted=!failed;decodeFailed=failed;});
          });
        }
        void retry()=>update((){
          painted=false;decodeFailed=false;reportedAttempt=null;image=request(id,600);
        });
        final details=catalogDetails(widget.category,widget.names[id]);
        final theme=Theme.of(ctx);
        final titleStyle=_desktop?theme.textTheme.titleLarge:theme.textTheme.titleMedium;
        final titleAlign=_desktop?TextAlign.start:TextAlign.center;
        final title=Semantics(header:true,child:Text(label(id),textAlign:titleAlign,style:titleStyle));
        final description=Column(mainAxisSize:MainAxisSize.min,
          crossAxisAlignment:_desktop?CrossAxisAlignment.stretch:CrossAxisAlignment.center,children:[
          if(note(id).isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:Text(
            note(id),textAlign:titleAlign,style:_desktop?theme.textTheme.bodyMedium?.copyWith(color:theme.colorScheme.onSurfaceVariant):TextStyle(color:_secondaryText))),
          if(widget.category=='Profile'&&widget.catalog!=null)
            _ProfileRecipe(widget.catalog!,widget.settings(id)),
          if(details!=null)...[
            const SizedBox(height:12),
            for(final (heading,body) in [('Key features',details.features),('Best for',details.bestFor),
              ('Strengths',details.strengths),('Trade-offs',details.tradeOffs)])
              Padding(padding:const EdgeInsets.only(bottom:8),child:Column(
                crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                  Text(tr(heading),style:Theme.of(ctx).textTheme.titleSmall),
                  Text(tr(body),style:_desktop?theme.textTheme.bodyMedium?.copyWith(color:theme.colorScheme.onSurfaceVariant):TextStyle(color:_secondaryText)),
                ])),
          ],
        ]);
        final header=Column(mainAxisSize:MainAxisSize.min,
          crossAxisAlignment:_desktop?CrossAxisAlignment.stretch:CrossAxisAlignment.center,children:[title,description]);
        final frame=AspectRatio(aspectRatio:.75,child:ClipRRect(
          borderRadius:_cardRadius,child:ColoredBox(color:Color.lerp(_interactive,_lilacWash,.5)!,
            child:Stack(fit:StackFit.expand,children:[
              if(thumbnail!=null||bytes!=null)InteractiveViewer(maxScale:8,child:Stack(
                fit:StackFit.expand,children:[
                  if(thumbnail!=null&&!identical(thumbnail,bytes))Image.memory(thumbnail,
                    fit:BoxFit.fill,filterQuality:FilterQuality.none,excludeFromSemantics:true),
                  if(bytes!=null)Image.memory(bytes,key:ObjectKey(bytes),
                    fit:BoxFit.fill,filterQuality:FilterQuality.none,
                    frameBuilder:(_,child,frame,synchronous){
                      if(frame==null)return const SizedBox.expand();
                      reportFrame(failed:false);return child;
                    },errorBuilder:(_,error,stack){
                      reportFrame(failed:true);return const SizedBox.expand();
                    }),
                ])),
              if(!_desktop&&!loading&&!valid)Center(child:TextButton(
                onPressed:retry,
                child:Column(mainAxisSize:MainAxisSize.min,children:[
                  const _StudioIcon(Icons.refresh),Text(tr('Retry preview'),textAlign:TextAlign.center),
                ]))),
              Align(alignment:Alignment.center,child:IgnorePointer(child:AnimatedOpacity(
                key:const ValueKey('catalogue-proof-busy'),opacity:loading?1:0,
                duration:move?_motion(ctx,_Motion.fast):Duration.zero,curve:_Motion.settle,
                child:ExcludeSemantics(excluding:!loading,child:Semantics(
                  label:tr('Rendering preview'),child:DecoratedBox(
                    decoration:BoxDecoration(color:surface.withAlpha(235),shape:BoxShape.circle),
                    child:Padding(padding:const EdgeInsets.all(12),child:SizedBox(width:24,height:24,
                      child:move?TickerMode(enabled:loading,child:const CircularProgressIndicator(strokeWidth:2.5)):
                        const _StudioIcon(Icons.hourglass_top,size:24))))))))),
            ]))));
        // The desktop proof is often a narrow portrait inside a much wider
        // pane. Keep recovery in the pane, not inside the artwork's aspect
        // ratio, so long translated labels can wrap without clipping.
        Widget proofPane()=>_desktop?Stack(alignment:Alignment.center,children:[
          Center(child:frame),
          if(!loading&&!valid)Positioned.fill(child:Center(child:TextButton.icon(
            key:const ValueKey('catalogue-proof-retry'),onPressed:retry,icon:const _StudioIcon(Icons.refresh),
            label:Text(tr('Retry preview'),textAlign:TextAlign.center),
          ))),
        ]):Center(child:frame);
        final back=TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Back')));
        // The enlarged proof must finish before it can be applied.
        final apply=FilledButton(onPressed:valid?()=>Navigator.pop(ctx,true):null,child:Text(tr('Apply')));
        final actions=_desktop?SizedBox(width:double.infinity,child:OverflowBar(
          alignment:MainAxisAlignment.end,overflowAlignment:OverflowBarAlignment.end,
          spacing:_WinSpace.related,overflowSpacing:_WinSpace.related,
          children:[back,apply],
        )):IntrinsicHeight(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Expanded(child:back),const SizedBox(width:8),Expanded(child:apply),
        ]));
        return Dialog(
          insetPadding:_desktop?_WinSpace.pageInsets:const EdgeInsets.symmetric(horizontal:14,vertical:30),
          backgroundColor:surface,child:Padding(padding:_desktop?_WinSpace.panelInsets:const EdgeInsets.all(14),
            child:LayoutBuilder(builder:(context,box){
              final compact=details!=null||box.maxHeight<430||MediaQuery.textScalerOf(context).scale(14)>20;
              if(!compact)return Column(mainAxisSize:MainAxisSize.min,children:[
                header,const SizedBox(height:12),Flexible(child:_desktop?proofPane():frame),
                const SizedBox(height:14),actions,
              ]);
              // Keep the inspected recipe's name in view while its longer
              // description scrolls. On very short viewports, retain the
              // original single scroll area rather than shrinking the text
              // or hiding the artwork and both actions.
              final scaler=MediaQuery.textScalerOf(context);
              final minimumReading=math.max(36.0,scaler.scale(15)*1.3);
              double headingHeight(double width){
                final measure=TextPainter(text:TextSpan(text:label(id),style:titleStyle),
                  textDirection:Directionality.of(context),textScaler:scaler,textAlign:titleAlign)
                  ..layout(maxWidth:width);
                final height=measure.height;measure.dispose();return height;
              }
              Widget scrollDescription(Widget child)=>Scrollbar(thumbVisibility:true,
                child:SingleChildScrollView(primary:true,child:child));
              Widget reading()=>LayoutBuilder(builder:(_,space){
                final pin=details!=null&&space.maxHeight>=headingHeight(space.maxWidth)+minimumReading+4;
                if(!pin)return scrollDescription(header);
                return Column(mainAxisSize:MainAxisSize.min,
                  crossAxisAlignment:_desktop?CrossAxisAlignment.stretch:CrossAxisAlignment.center,children:[
                  title,Divider(height:4,thickness:1,color:_hairline),
                  Flexible(child:scrollDescription(description)),
                ]);
              });
              // A desktop window can fit the details and artwork side by
              // side even at ordinary 4:3 window proportions.
              final wide=(_desktop&&box.maxWidth>=720)||
                (box.maxWidth>=480&&box.maxWidth>box.maxHeight*1.5);
              return SizedBox(width:box.maxWidth,height:box.maxHeight,child:Column(children:[
                Expanded(child:wide?Row(children:[
                  Expanded(child:Center(child:reading())),const SizedBox(width:12),
                  Expanded(child:proofPane()),
                ]):LayoutBuilder(builder:(_,body)=>Column(children:[
                  ConstrainedBox(constraints:BoxConstraints(maxHeight:body.maxHeight*.37),child:reading()),
                  const SizedBox(height:8),Expanded(child:proofPane()),
                ]))),
                const SizedBox(height:10),actions,
              ]));
            })));
      }));
    }
    final navigator=Navigator.of(context,rootNavigator:true);
    final apply=await (widget.conserveMotion||!_decorativeMotionEnabled(context)?
      navigator.push<bool>(_InstantDialogRoute<bool>(context:context,builder:inspection,
        themes:InheritedTheme.capture(from:context,to:navigator.context),
        barrierColor:Theme.of(context).dialogTheme.barrierColor??Colors.black54)):
      showDialog<bool>(context:context,builder:inspection));
    // The enlarged proof and catalogue are separate surfaces. Allow the
    // dialog to leave completely before applying its recipe or closing the
    // catalogue, otherwise the edited artwork changes under two moving layers.
    await inspectionRoute?.completed;
    inspecting=false;
    if(!mounted)return;
    if(apply==true&&ModalRoute.isCurrentOf(context)==true){
      widget.onInspectedSelection?.call();select(id);
    }else{pump();}
  }

  String group='All';
  bool get personal=>widget.shelf!=null;
  List<String> get stars=>widget.shelf?.read('stars/${widget.category}')??const [];
  List<String> get recent=>widget.shelf?.read('recent/${widget.category}')??const [];
  // Keep a browsing session's order stable while a heart is toggled.
  // The saved priority is still used on a new search, collection or opening.
  late List<String> orderingStars=List.of(stars);
  bool starred(int id)=>stars.contains(widget.names[id]);
  Future<void> toggle(int id)async{
    final name=widget.names[id] as String;
    setState((){if(!stars.remove(name))stars.insert(0,name);});
    try{
      await widget.shelf!.save();
    }on PlatformException{
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr('Could not save favourites'))));
    }
  }
  void filter(String value){
    finishView();
    setState((){if(group!=value)orderingStars=List.of(stars);group=value;});
    resetPosition();
  }
  @override Widget build(BuildContext context){
    final list=widget.names;
    final profiles=widget.category=='Profile';
    final curated=['Profile','Color','Dither'].contains(widget.category);
    final available=widget.availableIds;
    final groups=['All','Favourites','Recent',
      if(widget.recommendation!=null&&available.contains(widget.recommendation))'Recommended',
      if(curated)for(final g in (profiles?['Everyday','Skipper','Photography','Illustration','External calibrations']:['Everyday','Photography','Illustration','Error diffusion','Ordered','Artistic','Technical','Other','Experimental']))
        if(available.any((i)=>collectionFor(widget.category,list[i])==g))g];
    if(!groups.contains(group)){group='All';restoredOrder=const [];}
    bool include(int i){
      final name=list[i] as String;
      if(name.isEmpty)return false;
      if(!optionMatches(widget.category,name,query)&&
          !(widget.category=='Dither'&&name==_skipperBalanced&&optionMatches('Dither',label(i),query)))return false;
      if(group=='Favourites')return starred(i);
      if(group=='Recent')return recent.contains(name);
      if(group=='Recommended')return widget.recommendation==i;
      return group=='All'||collectionFor(widget.category,name)==group;
    }
    final ids=available.where(include).toList();
    int rank(int id){
      final name=list[id] as String;
      if(group=='Recent')return recent.indexOf(name);
      if(group=='All'&&curated){
        if(id==widget.selected)return -30000;
        if(id==widget.recommendation)return -20000;
      }
      final ordered=group=='Favourites'?stars:orderingStars;
      if(ordered.contains(name))return -10000+ordered.indexOf(name);
      if(profiles){
        final order=_profiles.indexOf(name);
        return order<0?_profiles.length+id:order;
      }
      if(widget.category=='Dither')return finishRank(name,id);
      if(widget.category=='Color'&&name=='Skipper')return -2;
      if(widget.category=='Color'&&name=='Adaptive')return -1;
      return id*2;
    }
    ids.sort((a,b)=>rank(a).compareTo(rank(b)));
    if(query.isEmpty&&restoredOrder.length==ids.length&&restoredOrder.isNotEmpty){
      final previous={for(int i=0;i<restoredOrder.length;i++)restoredOrder[i]:i};
      if(ids.every((id)=>previous.containsKey(list[id]))){
        ids.sort((a,b)=>previous[list[a]]!.compareTo(previous[list[b]]!));
      }
    }
    if(query.isEmpty)currentOrder=[for(final id in ids)list[id] as String];
    // Stable legacy keys remain searchable, but a unique exact current
    // name should not be hidden below an alias-only selected or starred
    // option. Keep collection eligibility and all other ordering intact.
    String normalized(String value)=>value.toLowerCase().trim().replaceAll(RegExp(r'\s+'),' ');
    final exactQuery=normalized(query);
    if(curated&&exactQuery.isNotEmpty){
      final visible=ids.where((id)=>normalized(label(id))==exactQuery).toList();
      // Accept the canonical current English name in other app languages
      // as well, but never override an exact visible localized match.
      final exact=visible.isNotEmpty?visible:ids.where((id)=>
        normalized(_catalogNames[widget.category]?[list[id]]??list[id] as String)==exactQuery).toList();
      if(exact.length==1){
        ids.remove(exact.single);
        ids.insert(0,exact.single);
      }
    }
    final looks=widget.category=='Looks';
    final title=widget.pro?(widget.category=='Color'?'Color calibration':widget.category):
      (_simpleTitles[widget.category]??widget.category);
    final keyboard=MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight=MediaQuery.sizeOf(context).height-keyboard;
    final large=MediaQuery.textScalerOf(context).scale(14)>20;
    final compact=availableHeight<480||large&&availableHeight<660;
    return Padding(padding:EdgeInsets.only(bottom:keyboard),
      child:FractionallySizedBox(key:_desktop&&widget.dockSelect!=null?const ValueKey('windows-docked-catalogue'):null,
        heightFactor:compact||_desktop&&widget.dockSelect!=null?1:.92,child:Column(children:[
        if(!compact||keyboard==0)Row(children:[
          const SizedBox(width:_inset),
          Expanded(child:Text(tr(title),maxLines:compact?1:null,
            overflow:compact?TextOverflow.ellipsis:null,style:Theme.of(context).textTheme.titleLarge)),
          if(compact&&personal)PopupMenuButton<String>(tooltip:tr('Filter'),initialValue:group,
            icon:const _StudioIcon(Icons.filter_list),onSelected:filter,
            itemBuilder:(_)=>[for(final g in groups)CheckedPopupMenuItem(value:g,checked:group==g,child:Text(tr(g)))]),
          if(profiles&&widget.allowAudition)IconButton(tooltip:tr('Saved looks'),
            icon:const _StudioIcon(Icons.bookmarks_outlined),onPressed:()=>Navigator.pop(context,-3)),
          if(widget.allowAudition&&available.isNotEmpty)IconButton(tooltip:tr('Try options live'),
            icon:const _StudioIcon(Icons.slideshow_outlined),onPressed:()=>Navigator.pop(context,-2)),
          PopupMenuButton<int>(tooltip:tr('Thumbnail size'),initialValue:view,
            icon:_StudioIcon(listTiles?Icons.view_list_outlined:compactTiles?Icons.grid_view_outlined:Icons.apps),
            onSelected:changeView,itemBuilder:(_)=>[
              PopupMenuItem(value:0,child:Text(tr('List view'))),
              PopupMenuItem(value:1,child:Text(tr('Large thumbnails'))),
              PopupMenuItem(value:2,child:Text(tr('Compact thumbnails'))),
            ]),
        ]),
        if(looks)TextButton.icon(onPressed:()=>Navigator.pop(context,-1),
          icon:const _StudioIcon(Icons.add_circle_outline),label:Text(tr('Save current look'))),
        if(!compact&&list.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:_inset),
          child:Align(alignment:_desktop?AlignmentDirectional.centerStart:Alignment.centerLeft,child:Text(tr(widget.marked!=null?'Tap a version for actions · Hold to enlarge':'Tap to apply · Hold to enlarge'),
            style:Theme.of(context).textTheme.bodySmall))),
        // Keep the same field element when keyboard insets hide the header and
        // collections. Otherwise Flutter may dispose its focused EditableText.
        if(list.length>9||personal)Padding(key:const ValueKey('option-search'),
          padding:const EdgeInsets.fromLTRB(16,8,16,4),child:TextField(controller:search,
          decoration:InputDecoration(prefixIcon:const _StudioIcon(Icons.search_outlined),hintText:tr('Search options'),
            suffixIcon:query.isEmpty?null:IconButton(tooltip:tr('Clear search'),icon:const _StudioIcon(Icons.clear),
              onPressed:(){finishView();search.clear();setState((){query='';orderingStars=List.of(stars);});resetPosition();}),
            filled:!_desktop,fillColor:_desktop?null:_primaryText.withAlpha(20),isDense:true,
            border:_desktop?null:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)),
          onChanged:(s){
            finishView();
            setState((){
               final next=s.toLowerCase().trim();
               // A new search starts across the catalogue; a hidden collection
               // (especially empty Favourites) must not silently limit it.
               if(query.isEmpty&&next.isNotEmpty)group='All';
               if(query!=next)orderingStars=List.of(stars);
               query=next;
             });
            resetPosition();
          })),
        if(personal&&!compact)SizedBox(height:48,child:ListView(
          padding:const EdgeInsets.symmetric(horizontal:12),scrollDirection:Axis.horizontal,
          children:[for(final g in groups)Padding(padding:const EdgeInsets.symmetric(horizontal:3),
            child:ChoiceChip(label:Text(tr(g)),showCheckmark:false,selected:group==g,
              selectedColor:_accentInk,labelStyle:TextStyle(color:group==g?_onAccent:_primaryText),
              onSelected:(_)=>filter(g)))])),
        // Only the new list/grid moves; keep the search, collection chips
        // and native preview cache stationary. No duplicate tiles or fade.
        Expanded(child:ClipRect(child:Listener(
          onPointerDown:(_)=>finishView(),onPointerSignal:(_)=>finishView(),
          child:AnimatedBuilder(animation:viewArrival,
            builder:(_,child)=>Transform.translate(key:const ValueKey('catalogue-view-arrival'),
              transformHitTests:false,offset:Offset(0,10*(1-_Motion.settle.transform(viewArrival.value))),child:child),
            child:ids.isEmpty?Center(child:Padding(padding:const EdgeInsets.all(16),
          child:Text(tr(looks&&list.isEmpty?'Save your first look to preview it on any photo.':
            query.isNotEmpty||available.isEmpty?'No matching options':group=='Favourites'?'Tap the heart on an option to save it here.':'No recent choices yet.'),
            textAlign:TextAlign.center))):
          listTiles?ListView.separated(key:const ValueKey('option-list'),controller:scroll,
            padding:const EdgeInsets.fromLTRB(12,8,12,24),
            keyboardDismissBehavior:ScrollViewKeyboardDismissBehavior.onDrag,cacheExtent:100,
            itemCount:ids.length,separatorBuilder:(_,__)=>const SizedBox(height:8),
            itemBuilder:(_,i){final id=ids[i];return _OptionTile(key:ValueKey(id),owner:this,id:id);}) :
          LayoutBuilder(builder:(_,box){
            final scale=MediaQuery.textScalerOf(context).scale(13)/13;
            final visual=const ['Profile','Color','Dither'].contains(widget.category);
            final n=scale>1.4||box.maxWidth<300?1:_desktop&&box.maxWidth>=620?(box.maxWidth/(200*scale)).floor().clamp(2,6).toInt():compactTiles?3:2;
            final w=(box.maxWidth-24-(n-1)*8)/n;
            // Allow a final word to wrap at the painted font's line height.
            final spareLine=visual&&!compactTiles
                ?math.max(16.0,_linesHeight(context,'Ag',_cardDetail,w-26).ceilToDouble()+4)
                :16.0;
            double caption=0;
            for(final id in ids){
              final detail=visual&&!compactTiles?note(id):'';
              caption=math.max(caption,_linesHeight(context,label(id),_cardTitle,w-26)+
                _linesHeight(context,detail,_cardDetail,w-26));
            }
            return GridView.builder(key:const ValueKey('option-grid'),controller:scroll,
              keyboardDismissBehavior:ScrollViewKeyboardDismissBehavior.onDrag,
              cacheExtent:145,padding:const EdgeInsets.fromLTRB(12,10,12,26),
              gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:n,
                crossAxisSpacing:8,mainAxisSpacing:12,mainAxisExtent:w*4/3+caption.ceil()+18+spareLine),
              itemCount:ids.length,itemBuilder:(_,i){
                final id=ids[i];
                return _OptionTile(key:ValueKey(id),owner:this,id:id);
              });
          }))))),
      ])));
  }
}
// The native PNG reply is not a decoded frame. Keep a quiet, stable
// placeholder until Flutter can paint it and reveal only fresh decoded images.
class _OptionThumbnail extends StatelessWidget{
  final Uint8List? bytes;
  final bool failed,conserveMotion;
  const _OptionThumbnail({required this.bytes,required this.failed,required this.conserveMotion});
  @override Widget build(BuildContext context){
    if(failed)return const Center(child:_StudioIcon(Icons.broken_image_outlined));
    final data=bytes;
    final duration=conserveMotion?Duration.zero:_motion(context,_Motion.fast);
    return ColoredBox(color:Color.lerp(_interactive,_lilacWash,.5)!,
      child:data==null?const SizedBox.expand():Image.memory(data,
        fit:BoxFit.fill,filterQuality:FilterQuality.low,excludeFromSemantics:true,
        frameBuilder:(_,child,frame,synchronous){
          if(frame==null)return const SizedBox.expand();
          if(synchronous||duration==Duration.zero)return child;
          return TweenAnimationBuilder<double>(tween:Tween(begin:0,end:1),
            duration:duration,curve:_Motion.settle,
            builder:(_,opacity,image)=>Opacity(opacity:opacity,child:image),child:child);
        }));
  }
}
class _OptionTile extends StatefulWidget{
  final _OptionBrowserState owner;
  final int id;
  const _OptionTile({super.key,required this.owner,required this.id});
  @override State<_OptionTile> createState()=>_OptionTileState();
}
class _OptionTileState extends State<_OptionTile>{
  @override void initState(){super.initState();widget.owner.appear(widget.id);}
  @override void dispose(){widget.owner.disappear(widget.id);super.dispose();}
  @override Widget build(BuildContext context){
    final sheet=widget.owner,id=widget.id;
    final selected=sheet.widget.selected==id;
    final bytes=sheet.cache[id];
    final name=sheet.label(id);
    final favouriteLabel=trFormat(sheet.starred(id)?'Remove {name} from favourites':'Favourite {name}',{'name':name});
    final note=sheet.compactTiles?'':sheet.note(id);
    if(sheet.listTiles)return _CatalogueListCard(name:name,note:note,selected:selected,
      recommended:sheet.widget.recommendation==id,
      preview:_OptionThumbnail(bytes:bytes,failed:sheet.failed.contains(id),conserveMotion:sheet.widget.conserveMotion),
      onTap:()=>sheet.select(id),onLongPress:()=>sheet.inspect(id),trailing:[
        if(sheet.widget.marked!=null)_StudioIcon(
          sheet.widget.marked!.contains(id)?Icons.bookmark: selected?Icons.radio_button_checked:Icons.radio_button_unchecked,
          color:_accentInk,semanticLabel:sheet.widget.marked!.contains(id)?tr('Bookmark'):null),
        if(sheet.personal)IconButton(tooltip:favouriteLabel,
          onPressed:(){if(!MediaQuery.disableAnimationsOf(context))_studioHaptic();sheet.toggle(id);},
          icon:_CatalogueFavouriteGlyph(starred:sheet.starred(id),animate:!sheet.widget.conserveMotion,color:_accentInk)),
      ]);
    return Semantics(selected:selected,button:true,
      child:Material(clipBehavior:Clip.antiAlias,color:selected?_lilacWash:highContrast?surface:_interactive,
        shape:RoundedRectangleBorder(borderRadius:_cardRadius,
          side:BorderSide(color:selected?_accentInk:highContrast?_primaryText:_hairline,width:selected||highContrast?2.5:1)),
        child:InkWell(onTap:()=>sheet.select(id),onLongPress:()=>sheet.inspect(id),
          child:Column(children:[
            AspectRatio(aspectRatio:.75,child:Stack(fit:StackFit.expand,children:[
              _OptionThumbnail(bytes:bytes,failed:sheet.failed.contains(id),conserveMotion:sheet.widget.conserveMotion),
              if(sheet.personal)Positioned(left:4,top:4,child:IconButton(
                tooltip:favouriteLabel,
                style:IconButton.styleFrom(backgroundColor:Colors.black54,foregroundColor:sheet.starred(id)?accent:Colors.white),
                onPressed:(){
                  if(!MediaQuery.disableAnimationsOf(context))_studioHaptic();
                  sheet.toggle(id);
                },icon:_CatalogueFavouriteGlyph(starred:sheet.starred(id),animate:!sheet.widget.conserveMotion,
                  color:sheet.starred(id)?accent:Colors.white))),
              if(sheet.widget.recommendation==id)Positioned(bottom:6,left:6,
                child:Tooltip(message:tr('Recommended'),child:const CircleAvatar(radius:12,
                  backgroundColor:Colors.black87,child:_StudioIcon(Icons.star_rounded,color:accent,size:19)))),
              if(selected)const Positioned(right:8,top:8,child:CircleAvatar(radius:14,backgroundColor:accent,
                child:_StudioIcon(Icons.check,size:19,color:Colors.black))),
            ])),
            Expanded(child:Padding(padding:const EdgeInsets.fromLTRB(9,8,9,6),
              child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Text(name,style:_cardTitle.copyWith(color:selected?_accentInk:_primaryText)),
                if(note.isNotEmpty)...[
                  const SizedBox(height:4),
                  Text(note,style:_cardDetail.copyWith(color:highContrast?_primaryText:_secondaryText)),
                ],
              ]))),
          ]))));
  }
}


// List and thumbnail views share one bounded acknowledgement. On remount,
// reduced motion or Power saving the glyph is already in its final state.
class _CatalogueFavouriteGlyph extends StatefulWidget{
  final bool starred,animate;
  final Color color;
  const _CatalogueFavouriteGlyph({required this.starred,required this.animate,required this.color});
  @override State<_CatalogueFavouriteGlyph> createState()=>_CatalogueFavouriteGlyphState();
}
class _CatalogueFavouriteGlyphState extends State<_CatalogueFavouriteGlyph> with SingleTickerProviderStateMixin{
  late final controller=AnimationController(vsync:this,value:1,duration:const Duration(milliseconds:_Motion.fast));
  bool get moving=>widget.animate&&_decorativeMotionEnabled(context);
  void settle(){controller.stop();controller.value=1;}
  @override void didChangeDependencies(){super.didChangeDependencies();if(!moving)settle();}
  @override void didUpdateWidget(covariant _CatalogueFavouriteGlyph old){
    super.didUpdateWidget(old);
    if(!moving)settle();
    else if(old.starred!=widget.starred)controller.forward(from:0);
  }
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:controller,
    child:_StudioIcon(widget.starred?Icons.favorite:Icons.favorite_border,color:widget.color),
    builder:(_,child)=>Transform.scale(key:const ValueKey('catalogue-favourite-motion'),
      scale:.90+.10*_Motion.settle.transform(controller.value),child:child));
}

// The list view's native artwork, typography and selected state are also
// used in the inactive Help example. No modal or native request is shared.
class _CatalogueListCard extends StatelessWidget{
  final String name,note;
  final bool selected,recommended;
  final Widget preview;
  final List<Widget> trailing;
  final VoidCallback onTap,onLongPress;
  const _CatalogueListCard({required this.name,required this.note,required this.selected,
    required this.recommended,required this.preview,required this.trailing,required this.onTap,required this.onLongPress});
  @override Widget build(BuildContext context)=>Semantics(selected:selected,button:true,
    child:Material(color:selected?_lilacWash:highContrast?surface:_interactive,
      shape:RoundedRectangleBorder(borderRadius:_cardRadius,
        side:BorderSide(color:selected?_accentInk:_hairline,width:selected||highContrast?2:1)),
      clipBehavior:Clip.antiAlias,child:InkWell(onTap:onTap,onLongPress:onLongPress,
        child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[
          SizedBox(width:72,height:96,child:ClipRRect(borderRadius:BorderRadius.circular(10),child:preview)),
          const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(name,style:_cardTitle.copyWith(color:selected?_accentInk:_primaryText)),
            if(selected||recommended)Padding(padding:const EdgeInsets.only(top:3),
              child:Text(tr(selected?'Selected':'Recommended'),style:TextStyle(color:_accentInk,fontSize:13))),
            if(note.isNotEmpty)Padding(padding:const EdgeInsets.only(top:4),
              child:Text(note,style:_cardDetail.copyWith(color:_secondaryText))),
          ])),
          ...trailing,
        ])))));
}
