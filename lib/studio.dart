part of 'main.dart';

void notice(BuildContext context,Object text){
  if(context.mounted)ScaffoldMessenger.of(context)
    ..clearSnackBars()..showSnackBar(SnackBar(content:Text(text.toString())));
}

Future<T?> openPage<T>(BuildContext context,Widget child)=>
  Navigator.push<T>(context,PageRouteBuilder<T>(
    transitionDuration:_motion(context,260),reverseTransitionDuration:_motion(context,200),
    pageBuilder:(_,a,b)=>child,transitionsBuilder:(_,a,b,page)=>FadeTransition(
      opacity:a.drive(CurveTween(curve:Curves.easeOut)),child:SlideTransition(position:Tween<Offset>(begin:const Offset(0,.025),end:Offset.zero)
        .animate(a.drive(CurveTween(curve:Curves.easeOutCubic))),child:page))));

Widget rowTile(IconData icon,String label,VoidCallback? action,{String? detail})=>
  ListTile(leading:Icon(icon),title:Text(tr(label)),
    subtitle:detail==null?null:Text(detail),trailing:const Icon(Icons.chevron_right),
    onTap:action);

Widget group(List<Widget> items)=>Padding(padding:const EdgeInsets.only(bottom:18),
  child:Material(borderRadius:_panelRadius,
    clipBehavior:Clip.antiAlias,child:Column(children:items)));

class _TapGuide extends StatefulWidget{
  const _TapGuide();
  @override State<_TapGuide> createState()=>_TapGuideState();
}

class _TapGuideState extends State<_TapGuide> with SingleTickerProviderStateMixin{
  late final AnimationController motion=AnimationController(vsync:this,duration:const Duration(milliseconds:1100));
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(MediaQuery.disableAnimationsOf(context)){motion.stop();motion.value=1;}
    else if(!motion.isAnimating){motion.repeat(reverse:true);}
  }
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:motion,builder:(_,child){
    final v=Curves.easeInOut.transform(motion.value);
    return Stack(children:[
      Positioned(left:3,top:4,child:Container(width:42,height:55,
        decoration:BoxDecoration(border:Border.all(color:_secondaryText,width:2),borderRadius:BorderRadius.circular(5)),
        alignment:Alignment.topRight,child:Icon(Icons.nfc_outlined,size:19,color:_accentInk))),
      Positioned(left:41-16*v,top:25-15*v,child:Container(width:25,height:42,
        decoration:BoxDecoration(color:surface,borderRadius:BorderRadius.circular(6),
          border:Border.all(color:_accentInk,width:2)),
        child:Icon(Icons.contactless_outlined,size:16,color:_accentInk))),
    ]);
  });
}

class Review extends StatefulWidget {
  final Uint8List image;
  final String title;
  final bool extra,autoStart;
  final Widget? summary;
  const Review(this.image,this.title,{this.summary,this.extra=true,this.autoStart=false,super.key});
  @override State<Review> createState()=>_ReviewState();
}

class _ReviewState extends State<Review>{
  bool locked=false,preparing=false,done=false;
  @override void initState(){
    super.initState();
    if(widget.autoStart){
      locked=true;preparing=true;
      WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)run('send');});
    }
  }
  String label='Start sending, then tap the frame.',log='';
  int percent=-1;
  Timer? timer;
  int epoch=0;
  final clock=Stopwatch();
  int firstPercent=0;
  String? eta;
  void updateEstimate(){
    if(!locked||percent<0||percent>=100||label!='Sending photo'){
      clock.stop();eta=null;return;
    }
    if(!clock.isRunning){
      firstPercent=percent;clock..reset()..start();
    }
    final delta=percent-firstPercent;
    if(delta<4||clock.elapsedMilliseconds<800)return;
    final remaining=(clock.elapsedMilliseconds*(100-percent)/(1000*delta)).ceil();
    eta=remaining<60?'About $remaining s left':'About ${(remaining/60).ceil()} min left';
  }
  Widget status(){
    final tap=locked&&!preparing&&(label.startsWith('Tap')||label.startsWith('Lift'));
    final sending=locked&&!preparing&&percent>=0;
    return Container(padding:const EdgeInsets.all(_inset),
      decoration:BoxDecoration(color:surface,borderRadius:BorderRadius.circular(24),
        border:Border.all(color:_hairline)),
      child:Row(children:[
        SizedBox.square(dimension:68,child:AnimatedSwitcher(duration:const Duration(milliseconds:240),
          child:done?TweenAnimationBuilder<double>(duration:const Duration(milliseconds:320),
            tween:Tween(begin:.55,end:1.0),builder:(_,v,child)=>Transform.scale(scale:v,child:child),
            child:const CircleAvatar(radius:31,backgroundColor:accent,child:Icon(Icons.check_rounded,size:38,color:Colors.black))):
          tap?const _TapGuide():
          sending?_TransferRing(percent):locked?const Center(child:CircularProgressIndicator()):
            Icon(Icons.nfc_rounded,size:40,color:_accentInk))),
        const SizedBox(width:14),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Semantics(liveRegion:true,child:Text(tr(preparing?'Preparing…':done?'Photo sent':
              tap?'Hold your phone against the frame':label.startsWith('Move your phone')?'Frame detected':label),style:const TextStyle(fontSize:17,fontWeight:FontWeight.w600))),
          if(locked&&!preparing&&label.startsWith('Move your phone'))Text(tr('Move your phone away from the NFC corner')),
          if(!locked&&!done&&epoch>0)Text(tr('Check Bluetooth and NFC, then send again with a fresh tap.')),
          if(tap||eta!=null||done)Padding(padding:const EdgeInsets.only(top:5),
            child:Text(tr(done?(widget.title=='Calibration chart'?
              'Wait for the refresh, then return to Calibration to photograph the chart.':
              'Allow the frame to finish refreshing.'):tap?
              'Hold the back of your phone against the NFC mark until it vibrates.':eta!),
              style:TextStyle(color:_secondaryText,fontSize:14))),
        ])),
      ]));
  }

  @override void dispose(){timer?.cancel();super.dispose();}
  Future<void> run(String action)async{
    timer?.cancel();
    final id=++epoch;
    if(action!='progress'){
      clock.stop();eta=null;
      if(action=='send'){percent=-1;HapticFeedback.selectionClick();}
    }
    if(action!='progress')setState((){locked=true;preparing=true;});
    try{
      final state=(await bridge.invokeMethod<Map>(action,widget.extra))!;
      if(!mounted||id!=epoch)return;
      setState((){
        locked=state['busy'];preparing=false;done=state['accepted'];
        label=state['text'];percent=state['percent'];log=state['log'];
        updateEstimate();
      });
      if(done)HapticFeedback.mediumImpact();
      if(locked)timer=Timer(const Duration(milliseconds:180),()=>run('progress'));
    }catch(e){
      if(mounted&&id==epoch)setState((){locked=false;preparing=false;eta=null;label=e.toString();});
    }
  }
  Future<void> save(String action)async{
    try{
      if(await bridge.invokeMethod(action,widget.extra)==true&&mounted){
        notice(context,action=='star'?'Saved to Favourites':'PNG exported');
      }
    }catch(e){if(mounted)notice(context,e);}
  }
  @override Widget build(BuildContext context)=>PopScope(
    canPop:!locked,child:Scaffold(
      appBar:AppBar(title:Text(tr(widget.title)),actions:[
        if(!locked)PopupMenuButton<String>(
          onSelected:(s){
            if(s!='log'){save(s);return;}
            showModalBottomSheet(context:context,showDragHandle:true,builder:(_)=>
              SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:SelectableText(log))));
          },itemBuilder:(_)=>[
            PopupMenuItem(value:'star',child:Text(tr('Save to Favourites'))),
            PopupMenuItem(value:'export',child:Text(tr('Export PNG'))),
            if(log.isNotEmpty)PopupMenuItem(value:'log',child:Text(tr('Transfer diagnostics'))),
          ]),
      ]),
      body:SafeArea(child:Padding(padding:const EdgeInsets.all(_inset),child:Column(
        crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Expanded(child:InteractiveViewer(maxScale:10,child:Image.memory(widget.image,filterQuality:FilterQuality.none))),
          const SizedBox(height:18),
          ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(context).height*.35),
            child:SingleChildScrollView(child:Column(children:[
              if(!locked&&!done&&!preparing&&widget.summary!=null)widget.summary!,
              status(),
            ]))),
          const SizedBox(height:14),
          FilledButton.icon(icon:Icon(done?Icons.check:locked?Icons.stop:Icons.nfc_outlined),
            onPressed:preparing?null:done?()=>Navigator.pop(context,true):()=>run(locked?'stop':'send'),
            label:Text(tr(done?'Done':locked?'Stop':'Send to frame'))),
        ])))));
}

const _frames={'skipper':'Skipper · 13.3″','ringlet':'Ringlet · 10″'};

class _FramePicker extends StatefulWidget{
  final String? current;
  final Future<void> Function()? onSaved;
  const _FramePicker({this.current,this.onSaved});
  @override State<_FramePicker> createState()=>_FramePickerState();
}

class _FramePickerState extends State<_FramePicker>{
  late String? selected=widget.current;
  bool saving=false;
  Future<void> save()async{
    if(selected==null||saving)return;
    setState(()=>saving=true);
    try{
      if(selected!=widget.current&&await bridge.invokeMethod<bool>('setHardware',selected)!=true){
        throw StateError(tr('Could not save frame'));
      }
      if(!mounted)return;
      if(widget.onSaved!=null){
        await widget.onSaved!();
      }else{
        Navigator.pop(context,true);
      }
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>saving=false);}
  }
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    final first=widget.onSaved!=null;
    return PopScope(canPop:!saving,child:Scaffold(
      appBar:AppBar(title:Text(first?'OpenReflection':tr('Frame hardware'))),
      body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:520),
        child:ListView(shrinkWrap:true,padding:const EdgeInsets.all(22),children:[
          Text(tr('Choose your frame'),style:theme.textTheme.headlineSmall),
          const SizedBox(height:8),
          Text(tr('Select the screen size. You can change it later in Settings.')),
          const SizedBox(height:20),
          for(final frame in _frames.entries)Padding(padding:const EdgeInsets.only(bottom:12),
            child:Material(
              color:selected==frame.key?theme.colorScheme.secondaryContainer:theme.colorScheme.surfaceContainer,
              shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),
                side:BorderSide(color:selected==frame.key?theme.colorScheme.primary:Colors.transparent,width:2)),
              clipBehavior:Clip.antiAlias,
              child:RadioListTile<String>(
                value:frame.key,groupValue:selected,controlAffinity:ListTileControlAffinity.trailing,
                onChanged:saving?null:(value)=>setState(()=>selected=value),
                secondary:SizedBox(width:36,child:Center(child:Container(
                  width:frame.key=='skipper'?30:23,height:frame.key=='skipper'?40:30,
                  decoration:BoxDecoration(borderRadius:BorderRadius.circular(3),
                    border:Border.all(width:3,color:theme.colorScheme.onSurface))))),
                title:Text(frame.value),subtitle:Text(frame.key=='skipper'?'150 ppi':'200 ppi')))),
          Text('Spectra 6  ·  1200 × 1600',style:theme.textTheme.bodySmall),
          if(selected=='ringlet')Padding(padding:const EdgeInsets.only(top:10),
            child:Text(tr('Ringlet transfers have not been verified on a physical frame.'))),
          const SizedBox(height:24),
          FilledButton(onPressed:selected==null||saving?null:save,
            child:Text(tr(saving?'Saving…':first?'Continue':'Save'))),
        ]))))));
  }
}

class Workspace extends StatefulWidget{
  final Map<String,num>? edit;
  final Uint8List? proof;
  final Map catalog;
  const Workspace(this.edit,this.proof,{super.key,this.catalog=const {}});
  @override State<Workspace> createState()=>_WorkspaceState();
}
class _WorkspaceState extends State<Workspace>{
  Map settings={},presets={};
  bool loading=false;
  @override void initState(){super.initState();load();}
  Future<void> load()async{
    try{
      final opts=(await bridge.invokeMethod<Map>('settings'))!;
      if(mounted){_readAppearance(opts);contrastMode.value=opts['highContrast']==true;}
      if(mounted)setState((){settings=opts;presets=jsonDecode(opts['presets']);});
    }catch(e){if(mounted)notice(context,e);}
  }
  Future<void> task(Future<void> Function() work)async{
    if(loading)return;
    setState(()=>loading=true);
    try{await work();}catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>loading=false);}
  }
  void reader(String cmd)=>task(()async{
    final data=await bridge.invokeMethod<Map>(cmd);
    if(!mounted||data==null)return;
    try{await openPage(context,Reader(data));}
    finally{await bridge.invokeMethod('closeBook');await load();}
  });
  void sample(String cmd)=>task(()async{
    final scan=await bridge.invokeMethod<Map>(cmd);
    if(!mounted||scan==null)return;
    try{
      if(await openPage<bool>(context,ChartReview(scan,edit:widget.edit))==true){
        await bridge.invokeMethod('apply',true);await load();
      }
    }finally{await bridge.invokeMethod('releaseScan');}
  });
  Future<void> chooseTheme()async{
    final next=await showModalBottomSheet<String>(context:context,useSafeArea:true,
      builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,padding:const EdgeInsets.fromLTRB(16,0,16,20),children:[
        Text(tr('Theme'),style:Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height:12),
        for(final mode in _appearances)ListTile(
          leading:Container(width:42,height:42,decoration:BoxDecoration(
            borderRadius:BorderRadius.circular(12),border:Border.all(color:_hairline),
            color:mode=='Light'?const Color(0xfff6f4fa):mode=='OLED'?Colors.black:const Color(0xff302c3b)),
            child:Icon(mode=='Light'?Icons.light_mode_outlined:mode=='Dark'?Icons.dark_mode_outlined:Icons.contrast,
              color:mode=='Light'?const Color(0xff63329e):accent)),
          title:Text(tr(mode)),selected:appearance.value==mode,
          subtitle:mode=='OLED'?Text(tr('Pure black backgrounds')):null,
          trailing:appearance.value==mode?Icon(Icons.check_rounded,color:_accentInk):null,
          onTap:()=>Navigator.pop(ctx,mode)),
      ])));
    if(!mounted||next==null||next==appearance.value)return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('setAppearance',next)!=true)throw StateError(tr('Could not save theme'));
      appearance.value=next;
    });
  }
  Widget toggle(String key,String title)=>SwitchListTile(title:Text(tr(title)),value:settings[key]==true,
    onChanged:(v)=>task(()async{
      await bridge.invokeMethod('setting',{'key':key,'value':v});
            await load();
    }));
  void storePreset()=>task(()async{
    if(await saveLook(context,presets,widget.edit!) && mounted)await load();
  });
  @override Widget build(BuildContext context)=>PopScope(
    canPop:!loading,child:Scaffold(appBar:AppBar(title:Text(tr('Settings'))),
    body:SafeArea(child:AbsorbPointer(absorbing:loading,child:Column(children:[
      if(loading)const LinearProgressIndicator(),
      Expanded(child:ListView(padding:const EdgeInsets.all(_inset),children:[
        group([
          rowTile(Icons.palette_outlined,'Theme',chooseTheme,detail:tr(appearance.value)),
          rowTile(Icons.devices_outlined,'Frame hardware',()async{
            if(await openPage<bool>(context,_FramePicker(current:settings['hardware']))==true&&mounted)await load();
          },detail:_frames[settings['hardware']]),
          rowTile(Icons.dashboard_outlined,'Create a layout',()async{
            final made=await openPage<bool>(context,const LayoutEditor());
            if(made==true&&mounted)Navigator.pop(context,'layout');
          },detail:'Collage · 2–12 photos'),
          rowTile(Icons.menu_book_outlined,'Open book',()=>reader('book'),detail:'EPUB, CBZ or PDF'),
          if(settings['recent']==true)rowTile(Icons.bookmark_border,'Continue reading',()=>reader('resume')),
        ]),
        group([
          for(final star in [true,false])rowTile(star?Icons.favorite_border:Icons.history_outlined,
            star?'Favourites':'Sent photos',()=>openPage(context,LibraryGrid(star))),
          toggle('keep','Keep sent photos'),
        ]),
        if(widget.edit!=null)group([
          rowTile(Icons.add_circle_outline,'Save current look',storePreset),
          rowTile(Icons.grid_view_outlined,'Six-way test sheet',()=>openPage(context,CropSheet(widget.proof!))),
          for(final name in presets.keys)ListTile(title:Text(name),onTap:()=>Navigator.pop(context,presets[name]),
            trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()=>task(()async{
              presets.remove(name);await bridge.invokeMethod('presets',jsonEncode(presets));await load();
            }))),
        ]),
        group([
          ListTile(title:const Text('Camera calibration'),subtitle:Text(settings['measured']==true?
            settings['mix51']==true?'51 measured colours':'6 measured inks':'Using standard colours')),
          rowTile(Icons.grid_on,'Review calibration chart',()=>task(()async{
            final bytes=await bridge.invokeMethod<Uint8List>('chart');
            if(mounted&&bytes!=null)await openPage(context,Review(bytes,'Calibration chart'));
          })),
          const Padding(padding:EdgeInsets.symmetric(horizontal:16),child:Text(
            'Send the chart and wait for the frame to refresh. Keep all four rings visible in even light. The camera captures automatically when the chart is steady. Open a photo in the editor first to compare Standard and My Frame before applying.')),
          rowTile(Icons.photo_camera_outlined,'Photograph chart',()=>sample('camera')),
          rowTile(Icons.photo_library_outlined,'Choose chart photo',()=>sample('sample')),
          if(settings['measured']==true&&widget.edit!=null)
            rowTile(Icons.photo_outlined,'Use My Frame on this photo',()=>Navigator.pop(context,'myFrame')),
          if(settings['measured']==true)rowTile(Icons.bookmark_add_outlined,'Save calibration profile',()=>task(()async{
            final name=await _nameDialog(context,'Calibration name');
            if(name==null||name.isEmpty)return;
            if((settings['banks']??[]).contains(name))throw StateError('Choose a unique name');
            await bridge.invokeMethod('panelSave',name);await load();
          })),
          for(final bank in settings['banks']??[])ListTile(title:Text(bank),subtitle:const Text('Tap to apply calibration'),
            onTap:()=>task(()async{await bridge.invokeMethod('panelLoad',bank);await load();}),
            trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()=>task(()async{
              await bridge.invokeMethod('panelRemove',bank);await load();
            }))),
          if(settings['measured']==true)rowTile(Icons.restart_alt_outlined,'Reset camera calibration',()=>task(()async{
            final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
              title:const Text('Remove measured colours?'),actions:[
                TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
                TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Reset'))]));
            if(ok==true){await bridge.invokeMethod('apply',false);await load();}
          })),
        ]),
        group([
          rowTile(Icons.file_open_outlined,'Import .orlook',()=>task(importLook)),
          if(presets.isNotEmpty)rowTile(Icons.ios_share,'Export .orlook',()=>task(exportLook)),
          toggle('highContrast','High contrast'),
          toggle('confirmSend','Confirm editor sends'),
          toggle('fast','Fast Bluetooth transfer'),
          toggle('advanced','Advanced adjustments'),
          if(settings['privatePlus']==true)
            rowTile(Icons.delete_outline,'Remove imported LUT',()=>task(()async{
              await bridge.invokeMethod('removePlus');
              await load();
            }),detail:tr('Imported table available')),
          rowTile(Icons.file_open_outlined,'Import .bin LUT',()=>task(()async{
              if(await bridge.invokeMethod<bool>('importPlus')==true)await load();
            }),detail:'Imported · EI41 v1 · 64³'),
          toggle('officialSupport','Official support'),
          if(settings['officialSupport']==true&&settings['officialAvailable']!=true)
            ListTile(title:Text(tr('Install a compatible Reflection Frame app to use Official.'))),
          if(settings['officialSupport']==true&&settings['officialAvailable']==true&&settings['calibrationOff']!=true)
            toggle('startOfficial','Start with Official'),
          toggle('calibrationOff','Start with calibration Off'),
          rowTile(Icons.school_outlined,tr('Getting started'),()=>playTour(context)),
          rowTile(Icons.more_horiz_outlined,'Classic Studio',()=>bridge.invokeMethod('studio'),
            detail:'Legacy presets and specialist tools'),
        ]),
      ])),
    ])))));
}

class LibraryGrid extends StatefulWidget{
  final bool stars;
  const LibraryGrid(this.stars,{super.key});
  @override State<LibraryGrid> createState()=>_LibraryGridState();
}
class _LibraryGridState extends State<LibraryGrid>{
  List? files;
  bool loading=false;
  final previews=<String,Future<Uint8List?>>{};
  @override void initState(){super.initState();load();}
  Future<void> load()async{
    try{final result=await bridge.invokeMethod<List>('list',widget.stars);
      if(mounted)setState(()=>files=result);}
    catch(e){if(mounted)notice(context,e);}
  }
  Future<void> view(Map args)async{
    if(loading)return;
    setState(()=>loading=true);
    try{
      final bytes=await bridge.invokeMethod<Uint8List>('saved',args);
      if(mounted&&bytes!=null)await openPage(context,Review(bytes,'Saved photo'));
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>loading=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.stars?'Favourites':'Sent photos')),
    body:files==null?const Center(child:CircularProgressIndicator()):files!.isEmpty?
      const Center(child:Text('No saved photos yet')):GridView.builder(
      padding:const EdgeInsets.all(_inset),itemCount:files!.length,
      gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:170,
        crossAxisSpacing:10,mainAxisSpacing:10,childAspectRatio:.75),
      itemBuilder:(_,i){
        final name=files![i] as String;
        final args={'name':name,'stars':widget.stars};
        return GestureDetector(onTap:()=>view(args),onLongPress:()async{
          final remove=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
            title:const Text('Delete this saved photo?'),actions:[
              TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
              TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));
          if(remove==true){await bridge.invokeMethod('remove',args);await load();}
        },child:ClipRRect(borderRadius:BorderRadius.circular(12),
          child:FutureBuilder<Uint8List?>(future:previews.putIfAbsent(name,()=>bridge.invokeMethod<Uint8List>('thumb',args)),
            builder:(_,s)=>s.hasData?Image.memory(s.data!,fit:BoxFit.cover):ColoredBox(color:surface,
              child:Icon(s.hasError?Icons.broken_image_outlined:Icons.image_outlined)))));
      }));
}

class Reader extends StatefulWidget{
  final Map data;
  const Reader(this.data,{super.key});
  @override State<Reader> createState()=>_ReaderState();
}
class _ReaderState extends State<Reader>{
  late Map data=widget.data;
  bool loading=false;
  Future<void> page(int index,[Map changes=const {}])async{
    if(loading||index<0||index>=data['count'])return;
    setState(()=>loading=true);
    try{
      final next=await bridge.invokeMethod<Map>('page',{
        for(final k in ['mono','manga','size','margin'])k:data[k],'page':index,...changes});
      if(mounted&&next!=null)setState(()=>data=next);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> jump()async{
    int? at;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text('Page 1–${data['count']}'),
      content:TextField(keyboardType:TextInputType.number,autofocus:true,onChanged:(s)=>at=int.tryParse(s)),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Go'))]));
    if(ok==true&&at!=null)await page(at!-1);
  }
  @override Widget build(BuildContext context){
    final int n=data['page'];
    return PopScope(canPop:!loading,child:Scaffold(
      appBar:AppBar(title:Text(data['type']),actions:[
        PopupMenuButton<String>(enabled:!loading,onSelected:(k){
          if(k=='mono'||k=='manga'){page(n,{k:!data[k]});return;}
          final size=k.startsWith('size');
          final field=size?'size':'margin';
          page(n,{field:(data[field]+(k.endsWith('+')?1:-1)*(size?4:12)).clamp(size?24:0,size?90:132)});
        },itemBuilder:(_)=>[
          for(final k in ['mono','manga'])CheckedPopupMenuItem(value:k,checked:data[k],
            child:Text(k=='mono'?'Monochrome':'Manga')),
          if(data['type']=='EPUB')...[
            const PopupMenuItem(value:'size+',child:Text('Larger text')),
            const PopupMenuItem(value:'size-',child:Text('Smaller text'))],
          const PopupMenuItem(value:'margin+',child:Text('Wider margins')),
          const PopupMenuItem(value:'margin-',child:Text('Narrower margins')),
        ])]),
      body:SafeArea(child:Padding(padding:const EdgeInsets.all(_inset),child:Column(
        crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Expanded(child:InteractiveViewer(key:ValueKey(n),maxScale:8,child:Image.memory(data['preview']))),
          if(loading)const LinearProgressIndicator(),
          Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
            IconButton(onPressed:loading||n==0?null:()=>page(n-1),icon:const Icon(Icons.chevron_left)),
            TextButton(onPressed:loading?null:jump,child:Text('${n+1} of ${data['count']}')),
            IconButton(onPressed:loading||n+1>=data['count']?null:()=>page(n+1),icon:const Icon(Icons.chevron_right)),
          ]),
          FilledButton(onPressed:loading?null:()async{
            final sent=await openPage<bool>(context,Review(data['preview'],'Page ${n+1}'));
            if(sent==true&&mounted)await page(n+1);
          },child:const Text('Review page')),
        ])))));
  }
}

class _Split extends CustomClipper<Path>{
  final double fraction;
  _Split(this.fraction);
  @override Path getClip(Size size)=>Path()..addRect(Rect.fromLTWH(0,0,size.width*fraction,size.height));
  @override bool shouldReclip(_Split old)=>fraction!=old.fraction;
}

class ChartReview extends StatefulWidget{
  final Map data;
  final Map<String,num>? edit;
  const ChartReview(this.data,{super.key,this.edit});
  @override State<ChartReview> createState()=>_ChartReviewState();
}
class _ChartReviewState extends State<ChartReview>{
  late Int32List? colors=widget.data['colors'];
  final taps=<Offset>[];
  bool direct=false,working=false;
  List<String> get names=>direct?['black','white','yellow','red','blue','green']:
    ['top left','top right','bottom right','bottom left'];
  Future<void> compare()async{
    final samples=colors!;
    setState(()=>working=true);
    try{
      Future<Uint8List> proof(int id)async{
        final bytes=await bridge.invokeMethod<Uint8List>('optionPreview',{
          ...widget.edit!,'Color':id,'paper':1,'previewWidth':600,'chartSamples':samples,
        });
        if(bytes==null)throw StateError('Could not render the photo. Check the chart lighting and try again.');
        return bytes;
      }
      final standard=await proof(1);
      if(!mounted)return;
      final custom=await proof(39);
      if(!mounted)return;
      final apply=await openPage<bool>(context,_CameraComparison(standard,custom));
      if(mounted&&apply==true)Navigator.pop(context,true);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>working=false);}
  }
  void reset(bool six)=>setState((){taps.clear();colors=null;direct=six;});
  Future<void> sample(Offset p)async{
    if(working||taps.length>=names.length)return;
    setState((){colors=null;taps.add(p);});
    if(taps.length!=names.length)return;
    setState(()=>working=true);
    try{
      final result=await bridge.invokeMethod<Int32List>('manual',[for(final t in taps)...[t.dx,t.dy]]);
      if(mounted)setState(()=>colors=result);
    }catch(e){if(mounted){taps.removeLast();notice(context,e);}}
    finally{if(mounted)setState(()=>working=false);}
  }
  @override Widget build(BuildContext context){
    final valid=(colors?.length??0)>=6;
    final contrast=valid&&[0,8,16].every((s)=>
      ((colors![1]>>s)&255)-((colors![0]>>s)&255)>=40);
    return Scaffold(appBar:AppBar(title:const Text('Check colours'),actions:[
        if(widget.edit!=null)TextButton(onPressed:contrast&&!working?compare:null,child:const Text('Preview photo')),
      ]),body:SafeArea(
      child:Padding(padding:const EdgeInsets.all(_inset),child:Column(children:[
        Expanded(child:Center(child:AspectRatio(aspectRatio:widget.data['ratio'],
          child:LayoutBuilder(builder:(_,box)=>GestureDetector(onTapUp:(d)=>sample(
            Offset(d.localPosition.dx/box.maxWidth,d.localPosition.dy/box.maxHeight)),
            child:Stack(fit:StackFit.expand,children:[
              Image.memory(widget.data['photo'],fit:BoxFit.fill),
              for(final p in taps)Positioned(left:p.dx*box.maxWidth-8,top:p.dy*box.maxHeight-8,
                child:const Icon(Icons.adjust,size:16,color:Colors.cyan)),
            ])))))),
        const SizedBox(height:12),
        Text(working?'Checking…':valid&&!contrast?'Too little contrast. Retake the chart or mark the rings again.':valid?'${colors!.length} colours detected. Verify the six inks before applying.':
          direct?'Tap the ${names[taps.length]} square in the first row':
          'Tap the centre of the ${names[taps.length]} ring',textAlign:TextAlign.center),
        if(valid)Row(children:[for(final c in colors!.take(6))Expanded(child:Container(height:36,color:Color(c)))]),
        if(valid)_PanelReport(colors!),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          TextButton(onPressed:working?null:()=>reset(false),child:const Text('4 rings')),
          TextButton(onPressed:working?null:()=>reset(true),child:const Text('6 inks')),
          IconButton(onPressed:working||taps.isEmpty?null:()=>setState((){taps.removeLast();colors=null;}),
            icon:const Icon(Icons.undo_outlined)),
        ]),
        FilledButton(onPressed:contrast&&!working?()=>Navigator.pop(context,true):null,child:const Text('Apply calibration')),
      ]))));
  }
}

class _CameraComparison extends StatefulWidget{
  final Uint8List standard,custom;
  const _CameraComparison(this.standard,this.custom);
  @override State<_CameraComparison> createState()=>_CameraComparisonState();
}
class _CameraComparisonState extends State<_CameraComparison>{
  double split=.5;
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Compare colour tables')),
    body:SafeArea(child:Column(children:[
      const Text('Standard   /   My Frame',textAlign:TextAlign.center),
      Expanded(child:Center(child:AspectRatio(aspectRatio:3/4,child:LayoutBuilder(
        builder:(_,box)=>GestureDetector(
          onHorizontalDragUpdate:(d)=>setState(()=>split=(d.localPosition.dx/box.maxWidth).clamp(0.0,1.0).toDouble()),
          child:Stack(fit:StackFit.expand,children:[
            Image.memory(widget.custom,fit:BoxFit.fill),
            ClipPath(clipper:_Split(split),child:Image.memory(widget.standard,fit:BoxFit.fill)),
            Positioned(left:box.maxWidth*split,top:0,bottom:0,width:1,child:const ColoredBox(color:Colors.white)),
          ]),
        ),
      )))),
      Slider(value:split,onChanged:(v)=>setState(()=>split=v),
        semanticFormatterCallback:(v)=>'${(100*v).round()} percent Standard'),
      const Text('Both previews simulate the photographed inks.',textAlign:TextAlign.center),
      FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Apply calibration')),
    ])),
  );
}

class CropSheet extends StatefulWidget{
  final Uint8List image;
  const CropSheet(this.image,{super.key});
  @override State<CropSheet> createState()=>_CropSheetState();
}
class _CropSheetState extends State<CropSheet>{
  double x=304,y=560;
  bool busy=false;
  Future<void> buildSheet()async{
    setState(()=>busy=true);
    try{
      final b=await bridge.invokeMethod<Uint8List>('sheet',{'x':x.round(),'y':y.round()});
      if(mounted&&b!=null)await openPage(context,Review(b,'Test sheet'));
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>PopScope(canPop:!busy,child:Scaffold(
    appBar:AppBar(title:const Text('Test sheet')),body:SafeArea(child:Padding(
      padding:const EdgeInsets.all(_inset),child:Column(children:[
        const Text('Drag to compare the same crop across six rendering settings.'),
        Expanded(child:Center(child:AspectRatio(aspectRatio:.75,child:LayoutBuilder(builder:(_,box){
          final scale=box.maxWidth/1200;
          void move(Offset p)=>setState((){
            x=(p.dx/scale-296).clamp(0.0,608.0);y=(p.dy/scale-240).clamp(0.0,1120.0);
          });
          return GestureDetector(onPanUpdate:(d)=>move(d.localPosition),onTapUp:(d)=>move(d.localPosition),
            child:Stack(fit:StackFit.expand,children:[
              Image.memory(widget.image),
              Positioned(left:x*scale,top:y*scale,width:592*scale,height:480*scale,
                child:DecoratedBox(decoration:BoxDecoration(border:Border.all(color:accent,width:3),
                  boxShadow:const [BoxShadow(color:Colors.black54,spreadRadius:500,blurStyle:BlurStyle.outer)]))),
            ]));
        })))),
        FilledButton(onPressed:busy?null:buildSheet,child:Text(busy?'Rendering six tiles…':'Build sheet')),
      ])))));
}


const _framing={'x','y','zoom','flip','rotation','fill','paper','light','distanceSim','Border'};

Future<bool> saveLook(BuildContext context,Map presets,Map<String,num> edit)async{
    String name='';
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Save current look'),content:TextField(autofocus:true,maxLength:40,
        onChanged:(v)=>name=v.trim(),decoration:const InputDecoration(hintText:'Preset name')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))]));
    if(ok!=true||name.isEmpty)return false;
    if(presets.containsKey(name))throw Exception('Choose a different name');
    final look={...edit}..removeWhere((key,_)=>_framing.contains(key)||key.startsWith('@'));
    await bridge.invokeMethod('presets',jsonEncode({...presets,name:look}));
    return true;
}

Future<String?> _nameDialog(BuildContext context,String title,{String initial=''})async{
  var name=initial;
  return showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
    title:Text(title),content:TextFormField(initialValue:initial,autofocus:true,maxLength:48,
      onChanged:(v)=>name=v,onFieldSubmitted:(v)=>Navigator.pop(ctx,v.trim())),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
      FilledButton(onPressed:()=>Navigator.pop(ctx,name.trim()),child:const Text('Save'))]));
}

class _PanelReport extends StatelessWidget{
  final Int32List samples;
  const _PanelReport(this.samples);
  @override Widget build(BuildContext context){
    const reference=[0xff303030,0xffe0e0e0,0xffe0c040,0xffb04040,0xff405880,0xff407048];
    int channel(int c,int s)=>(c>>s)&255;
    double residual=0;
    int n=6;
    if(samples.length==51){
      for(int a=0;a<6;a++)for(int b=a+1;b<6;b++)for(int k=1;k<4;k++){
        for(final s in [0,8,16]){
          residual+=(channel(samples[n],s)-(channel(samples[a],s)*(4-k)+channel(samples[b],s)*k)/4).abs();
        }
        n++;
      }
    }
    final span=channel(samples[1],8)-channel(samples[0],8);
    final score=(100-(samples.length==6?25:residual/135)-math.max(0,135-span)*.4).round().clamp(0,100);
    return Column(children:[
      Text('Estimated consistency $score/100 · Measured above reference',textAlign:TextAlign.center),
      Row(children:[for(final c in reference)Expanded(child:Container(height:15,color:Color(c)))])
    ]);
  }
}
