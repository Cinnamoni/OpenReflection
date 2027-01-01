part of 'main.dart';

void notice(BuildContext context,Object text,{bool failure=false,VoidCallback? retry}){
  if(!context.mounted)return;
  final messenger=ScaffoldMessenger.of(context);
  if(!_desktop){
    messenger..clearSnackBars()..showSnackBar(SnackBar(content:Text(text.toString())));
    return;
  }
  final error=failure||retry!=null||text is Exception||text is Error;
  final scheme=Theme.of(context).colorScheme;
  messenger..clearSnackBars()..showSnackBar(SnackBar(
    duration:Duration(seconds:error?8:4),showCloseIcon:true,
    backgroundColor:error?scheme.errorContainer:scheme.inverseSurface,
    closeIconColor:error?scheme.onErrorContainer:scheme.onInverseSurface,
    action:retry==null?null:SnackBarAction(label:tr('Retry'),textColor:scheme.onErrorContainer,
      onPressed:(){if(context.mounted)retry();}),
    content:Row(children:[
      if(error)...[_StudioIcon(Icons.error_outline,color:scheme.onErrorContainer),const SizedBox(width:8)],
      Expanded(child:Text(text.toString(),style:TextStyle(
        color:error?scheme.onErrorContainer:scheme.onInverseSurface))),
    ])));
}

Future<T?> openPage<T>(BuildContext context,Widget child,{bool waitForExit=false,bool conserveMotion=false,
    bool sideTransition=false})async{
  final direction=sideTransition?Directionality.of(context):null;
  // Home has no editor proof to preserve. Retire its menus on entry.
  final owner=context is StatefulElement?context.state:null;
  final panel=owner is _StudioState&&!owner.editing&&(child is LayoutEditor||child is Workspace||child is Review)
      ?null:_desktopToolWidth(child);
  // A chapter replaces its parent guide. Keep only one active Back target.
  final document=_desktop&&(child is _HelpDocumentPage||child is _HelpDetailsPage);
  final route=PageRouteBuilder<T>(
    opaque:panel==null||document,
    transitionDuration:conserveMotion?Duration.zero:_motion(context,_Motion.emphasis),
    reverseTransitionDuration:conserveMotion?Duration.zero:_motion(context,_Motion.fast),
    pageBuilder:(ctx,a,b)=>panel==null?child:document?
      ColoredBox(color:Theme.of(ctx).scaffoldBackgroundColor,child:Center(
        child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:840),child:child))):
      _ToolDock(panel,child),transitionsBuilder:(_,a,b,page)=>sideTransition?
      SlideTransition(textDirection:direction,position:Tween<Offset>(begin:const Offset(1,0),end:Offset.zero)
        .animate(a.drive(CurveTween(curve:_Motion.settle))),child:page):
      FadeTransition(opacity:a.drive(CurveTween(curve:Curves.easeOut)),child:SlideTransition(
        position:Tween<Offset>(begin:const Offset(0,.025),end:Offset.zero)
          .animate(a.drive(CurveTween(curve:_Motion.settle))),child:conserveMotion?page:_depthEntrance(a,page))));
  final result=await Navigator.push<T>(context,route);
  if(waitForExit)await route.completed;
  return result;
}

Widget rowTile(IconData icon,String label,VoidCallback? action,{String? detail})=>
  ListTile(leading:_StudioIcon(icon),title:Text(tr(label)),
    subtitle:detail==null?null:Text(detail),trailing:const _StudioIcon(Icons.chevron_right),
    onTap:action);

Widget group(List<Widget> items)=>Padding(padding:const EdgeInsets.only(bottom:18),
  child:Material(borderRadius:_panelRadius,
    clipBehavior:Clip.antiAlias,child:Column(children:items)));

const _frames={'skipper':'Skipper · 13.3″','ringlet':'Ringlet · 10″','other':'Other'};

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
    void step(int direction){
      if(saving)return;
      final ids=_frames.keys.toList();
      final index=ids.indexWhere((id)=>id==selected);
      setState(()=>selected=ids[(index+direction).clamp(0,ids.length-1).toInt()]);
    }
    return _toolKeys(PopScope(canPop:!saving,child:Scaffold(
      appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,
        centerTitle:_desktop?false:null,title:Text(first?'OpenReflection':tr('Frame hardware'))),
      body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:520),
        child:ListView(key:_desktop?const ValueKey('windows-frame-picker'):null,
          shrinkWrap:true,padding:_desktop?const EdgeInsets.all(_WinSpace.group):const EdgeInsets.all(22),children:[
          Text(tr(_desktop?'Choose your simulation':'Choose your frame'),
            style:_desktop?theme.textTheme.titleLarge:theme.textTheme.headlineSmall),
          const SizedBox(height:8),
          Text(tr(_desktop?'Choose a paper simulation. Windows always saves the image to a PNG file.':'Choose a supported frame or share to another app. You can change it later in Settings.'),
            style:_desktop?theme.textTheme.bodyMedium:null),
          SizedBox(height:_desktop?_WinSpace.group:20),
          for(final frame in _frames.entries)Padding(padding:EdgeInsets.only(bottom:_desktop?_WinSpace.related:12),
            child:Material(
              color:selected==frame.key?theme.colorScheme.secondaryContainer:
                _desktop?theme.colorScheme.surface:theme.colorScheme.surfaceContainer,
              shape:RoundedRectangleBorder(borderRadius:_desktop?_desktopPanelRadius:BorderRadius.circular(18),
                side:BorderSide(color:selected==frame.key?theme.colorScheme.primary:
                  _desktop?theme.colorScheme.outlineVariant:Colors.transparent,
                  width:selected==frame.key||!_desktop?2:1)),
              clipBehavior:Clip.antiAlias,
              child:GestureDetector(onDoubleTap:_desktop&&!saving?(){
                setState(()=>selected=frame.key);save();
              }:null,child:RadioListTile<String>(
                key:_desktop?ValueKey('windows-frame-${frame.key}'):null,
                contentPadding:_desktop?const EdgeInsets.symmetric(horizontal:_WinSpace.panel,vertical:_WinSpace.micro):null,
                value:frame.key,groupValue:selected,controlAffinity:ListTileControlAffinity.trailing,
                onChanged:saving?null:(value)=>setState(()=>selected=value),
                secondary:SizedBox(width:_desktop?28:36,child:Center(child:frame.key=='other'?_StudioIcon(Icons.share_outlined,color:_accentInk):Container(
                  width:_desktop?(frame.key=='skipper'?22:17):(frame.key=='skipper'?30:23),
                  height:_desktop?(frame.key=='skipper'?30:23):(frame.key=='skipper'?40:30),
                  decoration:BoxDecoration(borderRadius:BorderRadius.circular(3),
                    border:Border.all(width:_desktop?2:3,color:theme.colorScheme.onSurface))))),
                title:Text(tr(frame.value),style:_desktop?theme.textTheme.titleSmall:null),
                subtitle:Text(frame.key=='other'?tr(_desktop?'Generic Spectra 6':'Share through another app'):frame.key=='skipper'?'150 ppi':'200 ppi',
                  style:_desktop?theme.textTheme.bodySmall:null))))),
          if(_desktop)...[
            const SizedBox(height:_WinSpace.related),
            const Divider(height:1),
            const SizedBox(height:_WinSpace.panel),
          ],
          Text(selected=='other'?tr('Prepared PNG · 1200 × 1600'):'Spectra 6  ·  1200 × 1600',style:theme.textTheme.bodySmall),
          if(selected=='ringlet'&&!_desktop)Padding(padding:const EdgeInsets.only(top:10),
            child:Text(tr('Ringlet transfers have not been verified on a physical frame.'))),
          SizedBox(height:_desktop?_WinSpace.group:24),
          if(_desktop)Align(alignment:AlignmentDirectional.centerEnd,
            child:FilledButton(key:const ValueKey('windows-frame-save'),onPressed:selected==null||saving?null:save,
              child:Text(tr(saving?'Saving…':first?'Continue':'Save'))))
          else FilledButton(onPressed:selected==null||saving?null:save,
            child:Text(tr(saving?'Saving…':first?'Continue':'Save'))),
        ])))))),{
      const SingleActivator(LogicalKeyboardKey.arrowUp):()=>step(-1),
      const SingleActivator(LogicalKeyboardKey.arrowDown):()=>step(1),
      const SingleActivator(LogicalKeyboardKey.enter):save,
    });
  }
}

Future<bool?> _openReadRetry(BuildContext context,String title,String detail,
    {required bool conserveMotion}){
  if(_desktop)return _motionActionDialog<bool>(context,(ctx){
    final theme=Theme.of(ctx);
    return DesktopFormDialog(title:tr(title),width:420,
      content:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        ExcludeSemantics(child:_StudioIcon(Icons.error_outline,
          color:theme.colorScheme.error,size:_WinSpace.icon)),
        const SizedBox(width:_WinSpace.related),
        Expanded(child:Text(tr(detail),key:const ValueKey('windows-open-retry-detail'),
          style:theme.textTheme.bodyMedium)),
      ]),
      actions:[
        TextButton(key:const ValueKey('windows-open-retry-cancel'),autofocus:true,
          onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
        FilledButton(key:const ValueKey('windows-open-retry-confirm'),
          onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Retry'))),
      ]);
  },conserveMotion:conserveMotion);
  return showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
    title:Text(tr(title)),content:Text(tr(detail)),
    actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
      FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Retry'))),
    ]));
}

/// The native library may return null (e.g. an unreadable file) as well as
/// throwing. Never silently dismiss the tap or interpret failure as deletion.
Future<Uint8List?> _readSavedPhoto(BuildContext context,Map args,{bool conserveMotion=false})async{
  while(context.mounted){
    try{
      final bytes=await bridge.invokeMethod<Uint8List>('saved',args);
      if(bytes!=null&&bytes.isNotEmpty)return bytes;
    }catch(_){/* The same recovery is available for native read exceptions. */}
    if(!context.mounted)return null;
    final retry=await _openReadRetry(context,'Could not open photo',
      'Try opening this saved photo again.',conserveMotion:conserveMotion);
    if(retry!=true)return null;
  }
  return null;
}

class LibraryGrid extends StatefulWidget{
  final bool stars,otherDevice;
  final void Function(String?)? manage;
  final VoidCallback? onLibraryChanged;
  final Map<String,Uint8List> Function()? warmPreviews;
  final ValueChanged<List<String>>? onListLoaded;
  const LibraryGrid(this.stars,{this.manage,this.otherDevice=false,this.onLibraryChanged,this.warmPreviews,this.onListLoaded,super.key});
  @override State<LibraryGrid> createState()=>_LibraryGridState();
}
class _LibraryGridState extends State<LibraryGrid>{
  List<String>? files;
  bool loading=false,refreshing=false,listFailed=false,oldestFirst=false;
  final previews=_SavedThumbnailCache(40);
  final warmBytes=<String,Uint8List>{};
  final scroll=ScrollController();
  final gridAnchor=_LibraryGridAnchor();
  @override void initState(){
    super.initState();
    // Seed only successful previews; the list is still read authoritatively.
    for(final entry in (widget.warmPreviews?.call()??const <String,Uint8List>{}).entries.take(40)){
      if(entry.value.isEmpty)continue;
      warmBytes[entry.key]=entry.value;
      previews.seed(entry.key,entry.value);
    }
    load();
  }
  Future<Uint8List?> thumbnail(String name){
    final result=previews.load(name,widget.stars);
    warmBytes.removeWhere((key,_)=>!previews.containsKey(key));
    return result;
  }
  void forgetThumbnail(String name){previews.remove(name);warmBytes.remove(name);}
  @override void dispose(){previews.clear();warmBytes.clear();scroll.dispose();super.dispose();}
  Map<String,dynamic> args(String name)=>{'name':name,'stars':widget.stars};
  List<String> displayOrder(List<String> values)=>oldestFirst?values.reversed.toList():values;
  Future<void> load()async{
    if(refreshing)return;
    setState((){refreshing=true;listFailed=false;});
    try{
      final result=await bridge.invokeListMethod<String>('list',widget.stars);
      if(result==null)throw StateError('Missing library list');
      if(mounted){
        if(files!=null)gridAnchor.remap(scroll,displayOrder(files!),displayOrder(result));
        setState((){
          files=List<String>.of(result);final names=result.toSet();
          previews.retain(names);
          warmBytes.removeWhere((name,_)=>!names.contains(name));
        });
        widget.onListLoaded?.call(result);
      }
    }catch(_){
      // Retain the last successful index, but keep the error and retry on
      // screen rather than relying on a short-lived notification.
      if(mounted)setState(()=>listFailed=true);
    }finally{if(mounted)setState(()=>refreshing=false);}
  }
  void changed(){
    widget.onLibraryChanged?.call();
    if(mounted)unawaited(load());
  }
  Future<void> view(String name)async{
    if(loading)return;
    setState(()=>loading=true);
    try{
      final bytes=await _readSavedPhoto(context,args(name));
      if(mounted&&bytes!=null)await openPage(context,Review(bytes,'Saved photo',onLibraryChanged:changed));
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> remove(String name)async{
    if(loading||refreshing)return;
    setState(()=>loading=true);
    try{
      final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:Text(tr('Delete this saved photo?')),
        content:Text(tr('The photo on your frame will not change.')),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Delete'))),
        ]));
      if(confirmed!=true||!mounted)return;
      final removed=await bridge.invokeMethod<Object>('remove',args(name));
      if(removed!=true&&removed is! String)throw StateError('Photo not removed');
      if(removed is String&&mounted)_undoLibraryRemoval(context,[removed],()async{
        widget.onLibraryChanged?.call();await load();
      });
      if(mounted){
        final previous=files,next=files?.where((photo)=>photo!=name).toList();
        if(previous!=null&&next!=null)gridAnchor.remap(scroll,displayOrder(previous),displayOrder(next));
        setState((){files=next;forgetThumbnail(name);});
      }
      widget.onLibraryChanged?.call();
    }catch(_){if(mounted)notice(context,tr('Could not delete photo. Please try again.'));}
    finally{if(mounted)setState(()=>loading=false);}
  }
  String label(String name,int index){
    // Sent outputs have timestamp-UUID filenames; favourites have hashes.
    // Never interpret a hash or an arbitrary file name as a date.
    if(!widget.stars){
      final match=RegExp(r'^(\d{13})-').firstMatch(name);
      final stamp=int.tryParse(match?.group(1)??'');
      if(stamp!=null)return MaterialLocalizations.of(context).formatShortDate(DateTime.fromMillisecondsSinceEpoch(stamp));
    }
    return '${tr('Saved photo')} ${index+1}';
  }
  // Centre short messages as before, but let them scroll in split-screen,
  // landscape or accessibility text sizes so the retry never falls off-screen.
  Widget status(IconData icon,String title,String detail,{bool retry=false})=>Center(child:SingleChildScrollView(
    padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
      _StudioIcon(icon,size:32,color:_secondaryText),const SizedBox(height:12),
      Text(tr(title),style:Theme.of(context).textTheme.titleMedium,textAlign:TextAlign.center),
      const SizedBox(height:6),Text(tr(detail),textAlign:TextAlign.center),
      if(retry)TextButton(onPressed:load,child:Text(tr('Retry'))),
    ])));
  @override Widget build(BuildContext context){
    final data=files;
    final ordered=data==null?<String>[]:displayOrder(data);
    final enabled=!loading&&!refreshing;
    return Scaffold(
      appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr(widget.stars?'Favourites':'Sent photos')),actions:[
        if(widget.manage!=null)IconButton(tooltip:tr('Manage library'),
          onPressed:enabled?()=>widget.manage!(null):null,icon:const _StudioIcon(Icons.dashboard_customize_outlined)),
        if(data?.isNotEmpty==true)_LibraryBackToTop(key:const ValueKey('saved-back-to-top'),scroll:scroll,enabled:enabled),
        IconButton(tooltip:tr('Refresh photos'),onPressed:enabled?load:null,icon:const _StudioIcon(Icons.refresh_rounded)),
      ]),
      body:data==null||(data.isEmpty&&(listFailed||refreshing))?listFailed?
        status(Icons.error_outline,'Could not load photos','Please try again.',retry:true):
        const Center(child:CircularProgressIndicator()):
        data.isEmpty?status(widget.stars?Icons.favorite_border:Icons.history_outlined,
          widget.stars?'No favourites yet':'No sent photos yet',
          widget.stars?'Save a favourite from a photo preview.':widget.otherDevice?_otherSentEmpty:'Photos sent to your frame appear here.'):
        LayoutBuilder(builder:(ctx,box){
          final width=math.min(900.0,box.maxWidth-24);
          final scale=MediaQuery.textScalerOf(context).scale(16)/16;
          final columns=scale>1.3?math.max(1,(width/150).floor()).clamp(1,4).toInt():
            width>=820?5:width>=650?4:width>=480?3:width>=250?2:1;
          final tileWidth=(width-_artworkGap*(columns-1))/columns;
          final decodeWidth=(tileWidth*MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1,360).toInt();
          final footerHeight=48+math.max(0.0,MediaQuery.textScalerOf(context).scale(14)-14)*2;
          final rowHeight=tileWidth*4/3+footerHeight;
          gridAnchor.layout(scroll,columns,rowHeight+_artworkGap);
          return Center(child:SizedBox(width:width,child:Column(children:[
            Padding(padding:const EdgeInsets.only(top:6,bottom:6),child:Row(children:[
              Expanded(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text('${data.length} ${tr(data.length==1?'photo':'photos')}',
                  key:const ValueKey('saved-library-count'),style:Theme.of(context).textTheme.titleSmall),
                if(!widget.stars&&widget.otherDevice)Text(tr(_otherSentOnly),
                  key:const ValueKey('library-direct-sent-only'),style:Theme.of(context).textTheme.bodySmall),
              ])),
              if(!widget.stars)Flexible(child:TextButton.icon(
                key:const ValueKey('saved-library-sort'),onPressed:enabled?(){
                  gridAnchor.cancel();setState(()=>oldestFirst=!oldestFirst);
                  if(scroll.hasClients)scroll.jumpTo(0);
                }:null,
                icon:const _StudioIcon(Icons.swap_vert_rounded),
                label:Text(tr(oldestFirst?'Oldest first':'Newest first')))),
            ])),
            if(refreshing)const LinearProgressIndicator(minHeight:2),
            if(listFailed)Semantics(key:const ValueKey('saved-library-refresh-error'),liveRegion:true,
              child:Container(margin:const EdgeInsets.only(bottom:8),
                padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),
                decoration:BoxDecoration(color:surface,border:Border.all(color:_hairline),borderRadius:_panelRadius),
                child:Row(children:[
                  _StudioIcon(Icons.error_outline,color:Theme.of(context).colorScheme.error,size:20),
                  const SizedBox(width:8),
                  Expanded(flex:2,child:Text(tr('Could not load photos'),
                    style:Theme.of(context).textTheme.bodyMedium)),
                  Flexible(child:TextButton(onPressed:enabled?load:null,child:Text(tr('Retry')))),
                ]))),
            Expanded(child:GridView.builder(
              key:const ValueKey('saved-library-grid'),controller:scroll,
              padding:const EdgeInsets.only(bottom:16),itemCount:ordered.length,
              gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:columns,
                crossAxisSpacing:_artworkGap,mainAxisSpacing:_artworkGap,mainAxisExtent:rowHeight),
              itemBuilder:(_,i){
                final name=ordered[i],title=label(name,i);
                final VoidCallback? open=enabled?()=>view(name):null;
                final VoidCallback? select=enabled&&widget.manage!=null?()=>widget.manage!(name):null;
                return Material(key:ValueKey('saved-library-photo-$name'),color:surface,
                  shape:RoundedRectangleBorder(borderRadius:_artworkRadius,side:BorderSide(color:_hairline)),
                  clipBehavior:Clip.antiAlias,
                  child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                    Expanded(child:Semantics(label:title,button:true,enabled:enabled,
                      explicitChildNodes:true,onTap:open,onLongPress:select,
                      child:InkWell(onTap:open,onLongPress:select,excludeFromSemantics:true,
                        child:ColoredBox(color:_interactive,child:_SavedPhotoPreview(
                          thumbnail:thumbnail(name),initialBytes:warmBytes[name],
                          decodeWidth:decodeWidth,retryKey:ValueKey('library-retry-thumbnail-$name'),
                          retry:enabled?()=>setState(()=>forgetThumbnail(name)):null))))),
                    Row(children:[
                      Expanded(child:ExcludeSemantics(child:InkWell(onTap:open,canRequestFocus:false,
                        child:Padding(padding:const EdgeInsets.only(left:10),
                          child:Text(title,maxLines:2,overflow:TextOverflow.ellipsis,
                            style:Theme.of(context).textTheme.titleSmall))))),
                      PopupMenuButton<String>(key:ValueKey('saved-library-options-$name'),
                        tooltip:tr('Photo options'),enabled:enabled,icon:const _StudioIcon(Icons.more_vert),
                        onSelected:(v){if(v=='manage'){select?.call();}else{remove(name);}},
                        itemBuilder:(_)=>[
                          if(select!=null)PopupMenuItem(value:'manage',child:Text(tr('Actions'))),
                          PopupMenuItem(value:'delete',child:Text(tr('Delete')))]),
                    ]),
                  ]));
              })),
          ])));
        }));
  }
}

// Shared by the reader and its inactive native Help illustration.
Widget _readerPageNavigation({required int position,required int count,
    VoidCallback? previous,VoidCallback? jump,VoidCallback? next})=>
  Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
    IconButton(onPressed:previous,icon:const _StudioIcon(Icons.chevron_left)),
    Flexible(child:TextButton(onPressed:jump,
      child:Text('$position of $count',textAlign:TextAlign.center))),
    IconButton(onPressed:next,icon:const _StudioIcon(Icons.chevron_right)),
  ]);

// The actual reader menu also supplies the inert Help illustration, so
// supported page options, order and check states cannot drift apart.
List<PopupMenuEntry<String>> _readerMenuItems(String type,{required bool mono,required bool manga,
    ValueChanged<ModalRoute<dynamic>?>? captureRoute}){
  Widget label(String text,{bool localized=true}){
    final child=Text(localized?tr(text):text);
    if(captureRoute==null)return child;
    return Builder(builder:(ctx){captureRoute(ModalRoute.of(ctx));return child;});
  }
  return [
    CheckedPopupMenuItem(value:'mono',checked:mono,child:label('Monochrome',localized:false)),
    CheckedPopupMenuItem(value:'manga',checked:manga,child:label('Manga',localized:false)),
    if(type=='EPUB')...[
      PopupMenuItem(value:'size+',child:label('Larger text')),
      PopupMenuItem(value:'size-',child:label('Smaller text')),
    ],
    PopupMenuItem(value:'margin+',child:label('Wider margins')),
    PopupMenuItem(value:'margin-',child:label('Narrower margins')),
  ];
}

class Reader extends StatefulWidget{
  final Map data;
  final bool legacyEconomy;
  const Reader(this.data,{super.key,this.legacyEconomy=false});
  @override State<Reader> createState()=>_ReaderState();
}
class _ReaderState extends State<Reader> with SingleTickerProviderStateMixin{
  late Map data=widget.data;
  bool loading=false;
  ModalRoute<dynamic>? optionsRoute;
  int turnDirection=0;
  late final turn=AnimationController(vsync:this,value:1,
    duration:const Duration(milliseconds:_Motion.normal));
  bool get animateTurn=>_motionEnabled(context)&&(_animationPolicy.mode!=null||!widget.legacyEconomy);
  void finishTurn(){if(turn.value!=1){turn.stop();turn.value=1;}}
  @override void didChangeDependencies(){super.didChangeDependencies();if(!animateTurn)finishTurn();}
  @override void dispose(){turn.dispose();super.dispose();}
  Future<void> page(int index,[Map changes=const {},Future<dynamic>? revealAfter])async{
    if(loading||index<0||index>=data['count'])return;
    finishTurn();
    setState(()=>loading=true);
    try{
      final next=await bridge.invokeMethod<Map>('page',{
        for(final k in ['mono','manga','size','margin'])k:data[k],'page':index,...changes});
      if(!mounted||next==null)return;
      final bytes=next['preview'] as Uint8List?;
      if(bytes==null||bytes.isEmpty)throw StateError(tr('Preview unavailable'));
      // Native PNG bytes are not yet a painted page. Keep the preceding
      // proof and its page number together, with sending disabled, until
      // the replacement's first frame is decoded and cacheable.
      Object? failure;
      await precacheImage(MemoryImage(bytes),context,onError:(error,_)=>failure=error);
      if(!mounted)return;
      if(failure!=null)throw StateError(tr('Preview unavailable'));
      // Prepare typography immediately, but retain the visible proof
      // until the outgoing options overlay has fully departed.
      await revealAfter;
      if(!mounted)return;
      // A page turn starts only when its decoded pixels can be shown.
      // Same-page typography changes keep the existing zoom and never turn.
      turnDirection=(next['page'] as int).compareTo(data['page'] as int);
      if(animateTurn&&turnDirection!=0)turn.forward(from:0);
      setState(()=>data=next);
    }catch(e){await revealAfter;if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> jump()async{
    int? at;
    final navigator=Navigator.of(context,rootNavigator:true);
    final route=_motionDialogRoute<bool>(context,(ctx)=>AlertDialog(
      title:Text(trFormat('Page {first}–{last}',{'first':1,'last':data['count']})),
      content:TextField(keyboardType:TextInputType.number,autofocus:true,onChanged:(s)=>at=int.tryParse(s)),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Go')))]),
      conserveMotion:_visualMotionConserve(context,widget.legacyEconomy));
    final ok=await navigator.push<bool>(route);
    // Begin fetching as soon as Go is confirmed; keep the old page and
    // number together until the keyboard/dialog dismissal is complete.
    if(ok==true&&at!=null&&mounted)await page(at!-1,const {},route.completed);
  }
  @override Widget build(BuildContext context){
    final int n=data['page'];
    return PopScope(canPop:!loading,child:Scaffold(
      appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(data['type']),actions:[
        PopupMenuButton<String>(enabled:!loading,
          popUpAnimationStyle:_visualMotionConserve(context,widget.legacyEconomy)||!_decorativeMotionEnabled(context)?
            AnimationStyle.noAnimation:AnimationStyle(duration:const Duration(milliseconds:_Motion.fast)),
          onSelected:(k){
            final exit=optionsRoute?.completed;optionsRoute=null;
            if(k=='mono'||k=='manga'){page(n,{k:!data[k]},exit);return;}
            final size=k.startsWith('size');
            final field=size?'size':'margin';
            page(n,{field:(data[field]+(k.endsWith('+')?1:-1)*(size?4:12)).clamp(size?24:0,size?90:132)},exit);
          },onCanceled:()=>optionsRoute=null,itemBuilder:(_){
            optionsRoute=null;
            return _readerMenuItems(data['type'],mono:data['mono'],manga:data['manga'],
              captureRoute:(route)=>optionsRoute=route);
          })]),
      body:SafeArea(child:Padding(padding:const EdgeInsets.all(_inset),child:LayoutBuilder(builder:(context,box){
        // Preserve the full page height on short, wide screens. Keep the
        // viewer in the same flex slot when rotating, so its page identity
        // and zoom are not reset merely by moving the controls.
        final wide=box.maxWidth>=440&&box.maxWidth>box.maxHeight;
        final controls=Column(mainAxisSize:MainAxisSize.min,
          crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          // A fixed, unobtrusive strip never covers or resizes the page.
          SizedBox(height:4,child:loading?const LinearProgressIndicator():null),
          _readerPageNavigation(position:n+1,count:data['count'],
            previous:loading||n==0?null:()=>page(n-1),jump:loading?null:jump,
            next:loading||n+1>=data['count']?null:()=>page(n+1)),
          FilledButton(onPressed:loading?null:()async{
            final sent=await openPage<bool>(context,Review(data['preview'],'Page ${n+1}'));
            if(sent==true&&mounted)await page(n+1);
          },child:Text(tr('Review page'))),
        ]);
        return Flex(direction:wide?Axis.horizontal:Axis.vertical,
          crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Expanded(child:ClipRect(child:Listener(
            onPointerDown:(_)=>finishTurn(),onPointerSignal:(_)=>finishTurn(),
            child:AnimatedBuilder(animation:turn,
              child:InteractiveViewer(key:ValueKey(n),maxScale:8,child:Image.memory(data['preview'])),
              builder:(_,child)=>Transform.translate(key:const ValueKey('reader-page-arrival'),
                transformHitTests:false,offset:Offset(12*turnDirection*(Directionality.of(context)==TextDirection.rtl?-1:1)*
                  (1-_Motion.settle.transform(turn.value)),0),child:child))))),
          if(wide)const SizedBox(width:12),
          if(wide)SizedBox(width:math.min(240.0,box.maxWidth*.40),
            child:Center(child:DecoratedBox(decoration:BoxDecoration(color:surface,
              border:Border.all(color:_hairline),borderRadius:_panelRadius),
              child:SingleChildScrollView(padding:const EdgeInsets.all(12),
                child:controls))))
          else controls,
        ]);
      })))));
  }
}

class _Split extends CustomClipper<Path>{
  final double fraction;
  final bool horizontal;
  _Split(this.fraction,{this.horizontal=false});
  @override Path getClip(Size size)=>Path()..addRect(Rect.fromLTWH(0,0,
    size.width*(horizontal?1:fraction),size.height*(horizontal?fraction:1)));
  @override bool shouldReclip(_Split old)=>fraction!=old.fraction||horizontal!=old.horizontal;
}

class ChartReview extends StatefulWidget{
  final Map data;
  final Map<String,num>? edit;
  final int? requiredPage;
  const ChartReview(this.data,{super.key,this.edit,this.requiredPage});
  @override State<ChartReview> createState()=>_ChartReviewState();
}
class _ChartReviewState extends State<ChartReview>{
  late Map report=Map.of(widget.data);
  final reportScroll=ScrollController();
  @override void dispose(){reportScroll.dispose();super.dispose();}
  void showReportStart(){
    if(reportScroll.hasClients)reportScroll.jumpTo(0);
  }
  Int32List? get colors=>report['colors'] as Int32List?;
  int get page=>(report['page'] as int?)??-1;
  bool get correctPage=>widget.requiredPage==null?page!=1:page==widget.requiredPage;
  bool get fullRequired=>widget.requiredPage!=null;
  void clearReport()=>report={};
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
  void reset(bool six){
    setState((){taps.clear();clearReport();direct=six;});showReportStart();
  }
  Future<void> sample(Offset p)async{
    if(working||taps.length>=names.length)return;
    setState((){clearReport();taps.add(p);});showReportStart();
    if(taps.length!=names.length)return;
    setState(()=>working=true);
    try{
      final result=await bridge.invokeMethod<Map>('manual',[for(final t in taps)...[t.dx,t.dy]]);
      if(mounted&&result!=null)setState(()=>report=result);
    }catch(e){if(mounted){taps.removeLast();notice(context,e);}}
    finally{if(mounted)setState(()=>working=false);}
  }
  @override Widget build(BuildContext context){
    final valid=(colors?.length??0)>=6;
    final contrast=valid&&[0,8,16].every((s)=>
      ((colors![1]>>s)&255)-((colors![0]>>s)&255)>=40);
    final canApply=contrast&&correctPage&&(!fullRequired||colors!.length==51)&&!working;
    final points=(report['points'] as Float64List?)??Float64List(0);
    final scores=(report['confidence'] as Int32List?)??Int32List(0);
    final quality=(report['quality'] as Int32List?)??Int32List(0);
    final name=tr(names[math.min(taps.length,names.length-1)]);
    final status=working?tr('Checking…'):!correctPage&&report.containsKey('page')?
      trFormat('Wrong sheet. Send and photograph {sheet} instead.',{'sheet':tr(widget.requiredPage==1?'sheet 2':'sheet 1')}):
      (report['message'] is String?tr(report['message'] as String):null) ??
      (direct?trFormat('Tap the {color} square in the first row',{'color':name}):
        trFormat('Tap the centre of the {ring} ring',{'ring':name}));
    final photo=Center(child:AspectRatio(aspectRatio:widget.data['ratio'],
      child:LayoutBuilder(builder:(_,box)=>GestureDetector(onTapUp:(d)=>sample(
        Offset(d.localPosition.dx/box.maxWidth,d.localPosition.dy/box.maxHeight)),
        child:Stack(fit:StackFit.expand,children:[
          Image.memory(widget.data['photo'],fit:BoxFit.fill),
          for(int i=0;i<points.length~/2;i++)
            Positioned(left:points[2*i]*box.maxWidth-3,top:points[2*i+1]*box.maxHeight-3,
              child:IgnorePointer(child:Container(width:6,height:6,decoration:BoxDecoration(
                shape:BoxShape.circle,color:i<scores.length&&scores[i]<55?Colors.orange:Colors.white,
                border:Border.all(color:Colors.black))))),
          for(final p in taps)Positioned(left:p.dx*box.maxWidth-8,top:p.dy*box.maxHeight-8,
            child:const _StudioIcon(Icons.adjust,size:16,color:Colors.cyan)),
        ])))));
    final details=Scrollbar(controller:reportScroll,thumbVisibility:true,child:SingleChildScrollView(
      controller:reportScroll,padding:const EdgeInsets.symmetric(horizontal:4),child:Column(
        mainAxisSize:MainAxisSize.min,children:[
          Semantics(liveRegion:true,child:Text(status,textAlign:TextAlign.center)),
          if(valid)_calibrationSwatches(colors!),
          if(quality.length==4)_CalibrationQuality(quality,scores)
          else if(valid)_PanelReport(colors!),
          Wrap(alignment:WrapAlignment.center,crossAxisAlignment:WrapCrossAlignment.center,children:[
            TextButton(onPressed:working?null:()=>reset(false),child:Text(tr('4 rings'))),
            if(!fullRequired)TextButton(onPressed:working?null:()=>reset(true),child:Text(tr('6 inks'))),
            IconButton(onPressed:working||taps.isEmpty?null:(){
              setState((){taps.removeLast();clearReport();});showReportStart();
            },icon:const _StudioIcon(Icons.undo_outlined)),
          ]),
        ])));
    final action=FilledButton(onPressed:canApply?()=>Navigator.pop(context,true):null,
      child:Text(tr(widget.requiredPage==0?'Accept sheet 1 and continue':widget.requiredPage==1?
        'Apply Professional calibration':'Apply calibration'),textAlign:TextAlign.center));
    return Scaffold(appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr('Check colours')),actions:[
        if(widget.edit!=null)TextButton(onPressed:canApply?compare:null,child:Text(tr('Preview photo'))),
      ]),body:SafeArea(child:Padding(padding:const EdgeInsets.all(_inset),
        child:LayoutBuilder(builder:(context,box){
          final wide=box.maxWidth>=500&&box.maxWidth>box.maxHeight*1.25;
          if(wide)return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Expanded(child:photo),const SizedBox(width:12),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Expanded(child:details),const SizedBox(height:8),action,
            ])),
          ]);
          // Keep a measurable photograph even with long reports at large
          // text sizes. The compact report area stays fixed as samples arrive,
          // so the taps still refer to the same chart on screen.
          final compact=box.maxHeight<580||MediaQuery.textScalerOf(context).scale(16)>22;
          final reportLimit=box.maxHeight*.46;
          return Column(children:[
            Expanded(child:photo),const SizedBox(height:12),
            if(compact)SizedBox(height:reportLimit,child:details)
            else ConstrainedBox(constraints:BoxConstraints(maxHeight:reportLimit),child:details),
            action,
          ]);
        }))));
  }
}

// Shared with the read-only Help example; the six swatches remain the
// actual measured colours without decorative tint or blending.
Widget _calibrationSwatches(List<int> colors)=>Row(children:[
  for(final c in colors.take(6))Expanded(child:Container(height:28,color:Color(c))),
]);

class _CalibrationQuality extends StatelessWidget {
  final Int32List quality,scores;
  const _CalibrationQuality(this.quality,this.scores);
  static const labels=['Marker IDs','Lighting','Sampling','Mixtures'];
  @override Widget build(BuildContext context)=>Column(children:[
    for(int row=0;row<2;row++)Row(children:[
      for(int i=row*2;i<row*2+2;i++)Expanded(child:Padding(
        padding:const EdgeInsets.symmetric(horizontal:4,vertical:2),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${tr(labels[i])} · ${quality[i]}/100',style:Theme.of(context).textTheme.labelSmall),
          LinearProgressIndicator(value:quality[i]/100,
            color:quality[i]<55?Colors.orange:null),
        ]))),
    ]),
    TextButton(onPressed:()=>showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(tr('Patch confidence')),
      content:SizedBox(width:320,child:SingleChildScrollView(child:Column(children:[
        Text(tr('Heuristic camera consistency scores, not absolute colour accuracy. Orange cells may need a retake.')),
        for(int y=0;y<10;y++)Row(children:[
          for(int x=0;x<6;x++)Expanded(child:Padding(padding:const EdgeInsets.all(2),
            child:Container(padding:const EdgeInsets.symmetric(vertical:5),
              color:scores[y*6+x]<55?Colors.orange.withOpacity(.25):surface,
              child:Text('${scores[y*6+x]}',textAlign:TextAlign.center)))),
        ]),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Done')))],
    )),child:Text(tr('View patch confidence'))),
  ]);
}

class _CameraComparison extends StatefulWidget{
  final Uint8List standard,custom;
  const _CameraComparison(this.standard,this.custom);
  @override State<_CameraComparison> createState()=>_CameraComparisonState();
}
class _CameraComparisonState extends State<_CameraComparison>{
  double split=.5;
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr('Compare colour tables'))),
    body:SafeArea(child:Column(children:[
      Text('${catalogDisplayName('Color','Standard')}   /   ${catalogDisplayName('Color','My Frame')}',textAlign:TextAlign.center),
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
        semanticFormatterCallback:(v)=>'${(100*v).round()} percent Skipper Legacy'),
      Text(tr('Both previews simulate the photographed inks.'),textAlign:TextAlign.center),
      FilledButton(onPressed:()=>Navigator.pop(context,true),child:Text(tr('Apply calibration'))),
    ])),
  );
}

class CropSheet extends StatefulWidget{
  final Uint8List image;
  final bool lightweight;
  const CropSheet(this.image,{super.key,this.lightweight=false});
  @override State<CropSheet> createState()=>_CropSheetState();
}
class _CropSheetState extends State<CropSheet>{
  double x=304,y=560;
  bool busy=false;
  Future<void> buildSheet()async{
    // The native sheet owns the auxiliary transfer raster. Reject another
    // request even before the disabled button is painted, and keep the crop
    // fixed until the approved sheet review closes or the request fails.
    if(busy)return;
    setState(()=>busy=true);
    try{
      final b=await bridge.invokeMethod<Uint8List>('sheet',{'x':x.round(),'y':y.round()});
      if(!mounted)return;
      if(b==null||b.isEmpty){notice(context,tr('Preview unavailable'));return;}
      await openPage(context,Review(b,'Test sheet'),waitForExit:true);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Widget cropPreview()=>Center(child:AspectRatio(aspectRatio:.75,child:LayoutBuilder(builder:(_,box){
    final scale=box.maxWidth/1200;
    void move(Offset p){
      if(busy)return;
      setState((){
        x=(p.dx/scale-296).clamp(0.0,608.0);y=(p.dy/scale-240).clamp(0.0,1120.0);
      });
    }
    return GestureDetector(onPanUpdate:busy?null:(d)=>move(d.localPosition),onTapUp:busy?null:(d)=>move(d.localPosition),
      child:_SheetCropFrame(x:x,y:y,busy:busy,animate:!widget.lightweight,
        source:Image.memory(widget.image,fit:BoxFit.fill)));
  })));
  Widget desktopInstructions(BuildContext context){
    final theme=Theme.of(context);
    final secondary=highContrast?theme.colorScheme.onSurface:theme.colorScheme.onSurfaceVariant;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
      Text(tr('Drag to compare the same crop across six rendering settings.'),style:theme.textTheme.bodyMedium),
      const SizedBox(height:_WinSpace.related),
      Text('X ${x.round()}   Y ${y.round()}',key:const ValueKey('windows-sheet-coordinates'),
        textDirection:TextDirection.ltr, textAlign:TextAlign.start,
        style:theme.textTheme.titleSmall?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()])),
      const SizedBox(height:_WinSpace.micro),
      Text('↑ ↓ ← →  ±1 px  ·  Shift ±10 px',textDirection:TextDirection.ltr,
        textAlign:TextAlign.start,style:theme.textTheme.bodySmall?.copyWith(color:secondary)),
    ]);
  }
  Widget desktopLayout(BuildContext context,BoxConstraints viewport){
    final action=_SheetBuildAction(busy:busy,onPressed:busy?null:buildSheet,desktop:true);
    final railWidth=MediaQuery.textScalerOf(context).scale(140).clamp(260.0,320.0).toDouble();
    if(viewport.maxWidth>=720&&viewport.maxHeight>=300)return Row(
      key:const ValueKey('windows-sheet-wide'),crossAxisAlignment:CrossAxisAlignment.start,children:[
        Expanded(child:cropPreview()),
        const SizedBox(width:_WinSpace.group),
        SizedBox(width:railWidth,child:DecoratedBox(
          decoration:BoxDecoration(border:Border.all(color:Theme.of(context).colorScheme.outlineVariant),
            borderRadius:_desktopPanelRadius),
          child:Padding(padding:_WinSpace.panelInsets,child:Column(
            mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Flexible(child:SingleChildScrollView(primary:false,child:desktopInstructions(context))),
              const SizedBox(height:_WinSpace.group),
              action,
            ])))),
      ]);
    return Column(key:const ValueKey('windows-sheet-narrow'),crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      ConstrainedBox(constraints:BoxConstraints(maxHeight:viewport.maxHeight*.30),
        child:SingleChildScrollView(primary:false,child:desktopInstructions(context))),
      const SizedBox(height:_WinSpace.related),
      Expanded(child:cropPreview()),
      const SizedBox(height:_WinSpace.related),
      Align(alignment:AlignmentDirectional.centerEnd,child:ConstrainedBox(
        constraints:const BoxConstraints(maxWidth:320),child:action)),
    ]);
  }
  @override Widget build(BuildContext context)=>_toolKeys(PopScope(canPop:!busy,child:Scaffold(
    appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr('Test sheet'))),
    body:SafeArea(child:Padding(padding:const EdgeInsets.all(_inset),child:LayoutBuilder(builder:(context,viewport){
      if(_desktop)return desktopLayout(context,viewport);
      return Column(children:[
        // Long translations and accessibility text must not consume the
        // crop. Let the instruction scroll on particularly short screens.
        ConstrainedBox(constraints:BoxConstraints(maxHeight:viewport.maxHeight*.30),
          child:SingleChildScrollView(primary:false,child:Text(
            tr('Drag to compare the same crop across six rendering settings.'),textAlign:TextAlign.center))),
        const SizedBox(height:8),
        Expanded(child:cropPreview()),
        const SizedBox(height:8),
        _SheetBuildAction(busy:busy,onPressed:busy?null:buildSheet),
      ]);
    }))))),{
    ..._nudgeKeys((d){if(!busy)setState((){
      x=(x+d.dx).clamp(0.0,608.0);y=(y+d.dy).clamp(0.0,1120.0);
    });}),
    const SingleActivator(LogicalKeyboardKey.enter):buildSheet,
  });
}

// The crop is expressed in the same frame coordinates as the native request.
// A true cutout shades only the outside rather than a huge blurred shadow.
class _SheetCropFrame extends StatelessWidget{
  final double x,y;
  final bool busy,animate;
  final Widget source;
  const _SheetCropFrame({required this.x,required this.y,required this.busy,
    required this.animate,required this.source});
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,box){
    final scale=box.maxWidth/1200;
    final rect=Rect.fromLTWH(x*scale,y*scale,592*scale,480*scale);
    return ClipRect(child:Stack(fit:StackFit.expand,children:[
      source,
      CustomPaint(painter:_SheetCropShade(rect)),
      Positioned(left:rect.left,top:rect.top,width:rect.width,height:rect.height,
        child:AnimatedContainer(key:const ValueKey('sheet-crop-chrome'),
          duration:animate?_motion(context,_Motion.normal):Duration.zero,curve:_Motion.settle,
          decoration:BoxDecoration(color:busy?accent.withAlpha(32):Colors.transparent,
            border:Border.all(color:busy?accent:Colors.white70,width:2)),
          child:CustomPaint(painter:_SheetCropCorners(_accentInk)))),
    ]));
  });
}
class _SheetCropShade extends CustomPainter{
  final Rect crop;
  const _SheetCropShade(this.crop);
  @override void paint(Canvas canvas,Size size){
    final mask=Path()..fillType=PathFillType.evenOdd
      ..addRect(Offset.zero&size)..addRect(crop);
    canvas.drawPath(mask,Paint()..color=Colors.black54);
  }
  @override bool shouldRepaint(_SheetCropShade old)=>old.crop!=crop;
}
class _SheetCropCorners extends CustomPainter{
  final Color colour;
  const _SheetCropCorners(this.colour);
  @override void paint(Canvas canvas,Size size){
    if(size.shortestSide<4)return;
    final rect=(Offset.zero&size).deflate(1.5);
    final length=math.min(12.0,rect.shortestSide*.25);
    final paint=Paint()..color=colour..strokeWidth=3..strokeCap=StrokeCap.round..style=PaintingStyle.stroke;
    for(final (point,dx,dy) in [(rect.topLeft,1,1),(rect.topRight,-1,1),
      (rect.bottomLeft,1,-1),(rect.bottomRight,-1,-1)]){
      canvas.drawPath(Path()..moveTo(point.dx+dx*length,point.dy)..lineTo(point.dx,point.dy)
        ..lineTo(point.dx,point.dy+dy*length),paint);
    }
  }
  @override bool shouldRepaint(_SheetCropCorners old)=>old.colour!=colour;
}

// Both labels use the same full-width action footprint, even if the
// localized rendering label wraps at large text sizes.
class _SheetBuildAction extends StatelessWidget{
  final bool busy;
  final VoidCallback? onPressed;
  final bool desktop;
  const _SheetBuildAction({required this.busy,required this.onPressed,this.desktop=false});
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,box){
    final style=Theme.of(context).filledButtonTheme.style?.textStyle?.resolve({})??
      Theme.of(context).textTheme.labelLarge??DefaultTextStyle.of(context).style;
    double height(String label){
      final p=TextPainter(text:TextSpan(text:tr(label),style:style),
        textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context))
        ..layout(maxWidth:math.max(1,box.maxWidth-32));
      final result=p.height.ceilToDouble();p.dispose();return result;
    }
    // Like Material's scaled button padding, let the label use the
    // available height at large text while keeping the 52 dp touch target.
    final vertical=desktop?6.0:12*(2-MediaQuery.textScalerOf(context).scale(16)/16).clamp(0.0,1.0);
    final extent=math.max(desktop?_WinSpace.commandHeight(context):52.0,math.max(height('Build sheet'),height('Rendering six tiles…'))+2*vertical);
    return SizedBox(width:double.infinity,height:extent,child:FilledButton(
      style:FilledButton.styleFrom(padding:EdgeInsets.symmetric(horizontal:16,vertical:vertical)),
      onPressed:onPressed,child:Text(tr(busy?'Rendering six tiles…':'Build sheet'),textAlign:TextAlign.center)));
  });
}


const _framing={'x','y','zoom','flip','rotation','fill','paper','light','distanceSim','Border'};

// Retain the Material dialog's theming, focus traversal and barrier when
// motion is suppressed, instead of mounting a second custom overlay.
class _InstantDialogRoute<T> extends DialogRoute<T>{
  _InstantDialogRoute({required super.context,required super.builder,
    required super.themes,required super.barrierColor,super.barrierDismissible}):
    super(traversalEdgeBehavior:TraversalEdgeBehavior.closedLoop);
  @override Duration get transitionDuration=>Duration.zero;
}

// The name dialog is also the inert Help example. Keep the labels,
// compact keyboard layout and real input footprint identical.
Widget _lookNameDialog(BuildContext ctx,{required String title,
    required ValueChanged<String> onChanged,required VoidCallback onCancel,
    required VoidCallback onSave,bool readOnly=false,TextEditingController? controller}){
  if(_desktop)return StatefulBuilder(builder:(ctx,update){
    final valid=readOnly||(controller?.text.trim().isNotEmpty??false);
    return DesktopFormDialog(title:tr(title),width:400,
      content:TextField(key:const ValueKey('windows-look-name'),controller:controller,
        autofocus:!readOnly,readOnly:readOnly,maxLength:40,
        textInputAction:TextInputAction.done,
        decoration:InputDecoration(labelText:tr('Preset name')),
        onChanged:(v){onChanged(v);update((){});},
        onSubmitted:readOnly||!valid?null:(_)=>onSave()),
      actions:[
        TextButton(onPressed:onCancel,child:Text(tr('Cancel'))),
        FilledButton(onPressed:valid?onSave:null,child:Text(tr('Save'))),
      ]);
  });
  final compact=MediaQuery.textScalerOf(ctx).scale(16)>20||MediaQuery.sizeOf(ctx).width<340;
  return AlertDialog(scrollable:true,
    insetPadding:compact?const EdgeInsets.symmetric(horizontal:16,vertical:12):null,
    titlePadding:compact?const EdgeInsets.fromLTRB(16,16,16,8):null,
    contentPadding:compact?const EdgeInsets.symmetric(horizontal:16,vertical:8):null,
    titleTextStyle:compact?Theme.of(ctx).textTheme.titleMedium:null,
    title:Text(tr(title)),content:TextField(autofocus:!readOnly,readOnly:readOnly,maxLength:40,
      onChanged:onChanged,decoration:InputDecoration(hintText:tr('Preset name'))),
    actions:[TextButton(onPressed:onCancel,child:Text(tr('Cancel'))),
      TextButton(onPressed:onSave,child:Text(tr('Save')))]);
}

Future<bool> saveLook(BuildContext context,Map presets,Map<String,num> edit,
    {String title="Save current look",bool conserveMotion=false,bool waitForExit=false})async{
    String name='';
    // The shared desktop form may switch between its wide and short layouts.
    // Retain the text until the route has completed, not just until pop.
    final controller=_desktop?TextEditingController():null;
    Widget dialog(BuildContext ctx)=>_lookNameDialog(ctx,title:title,controller:controller,
      onChanged:(v)=>name=v.trim(),onCancel:()=>Navigator.pop(ctx),onSave:()=>Navigator.pop(ctx,true));
    final navigator=Navigator.of(context,rootNavigator:true);
    bool? ok;
    try{
      ok=await (_desktop||waitForExit?_motionActionDialog<bool>(context,dialog,conserveMotion:conserveMotion):
        conserveMotion||!_decorativeMotionEnabled(context)?
        navigator.push<bool>(_InstantDialogRoute<bool>(context:context,builder:dialog,
          themes:InheritedTheme.capture(from:context,to:navigator.context),
          barrierColor:Theme.of(context).dialogTheme.barrierColor??Colors.black54)):
        showDialog<bool>(context:context,builder:dialog));
    }finally{controller?.dispose();}
    if(ok!=true||name.isEmpty)return false;
    if(presets.containsKey(name))throw Exception('Choose a different name');
    final look={...edit}..removeWhere((key,_)=>_framing.contains(key)||key.startsWith('@'));
    if(await bridge.invokeMethod('presets',jsonEncode({...presets,name:look}))==false)
      throw StateError(tr('Could not save profile'));
    presets[name]=look;
    return true;
}

// A menu successor must finish its exit before the underlying surface
// is updated. Use the same Material dialog and focus traversal.
DialogRoute<T> _motionDialogRoute<T>(BuildContext context,WidgetBuilder builder,{required bool conserveMotion,
    bool barrierDismissible=true}){
  final navigator=Navigator.of(context,rootNavigator:true);
  final themes=InheritedTheme.capture(from:context,to:navigator.context);
  final barrier=Theme.of(context).dialogTheme.barrierColor??Colors.black54;
  return conserveMotion||!_decorativeMotionEnabled(context)?
    _InstantDialogRoute<T>(context:context,builder:builder,themes:themes,barrierColor:barrier,
      barrierDismissible:barrierDismissible):
    DialogRoute<T>(context:context,builder:builder,themes:themes,barrierColor:barrier,
      barrierDismissible:barrierDismissible,traversalEdgeBehavior:TraversalEdgeBehavior.closedLoop);
}
Future<T?> _motionActionDialog<T>(BuildContext context,WidgetBuilder builder,{required bool conserveMotion,
    bool barrierDismissible=true})async{
  final navigator=Navigator.of(context,rootNavigator:true);
  final route=_motionDialogRoute<T>(context,builder,conserveMotion:conserveMotion,barrierDismissible:barrierDismissible);
  final result=await navigator.push<T>(route);
  await route.completed;
  return result;
}

Future<String?> _nameDialog(BuildContext context,String title,{String initial='',bool? conserveMotion,
    String? desktopLabel})async{
  if(_desktop&&desktopLabel!=null){
    // Keep metadata editing on the shared desktop form; select existing
    // text for immediate keyboard replacement. No tag changes before Save.
    final controller=TextEditingController(text:initial)
      ..selection=TextSelection(baseOffset:0,extentOffset:initial.length);
    try{
      return await _motionActionDialog<String>(context,(ctx)=>DesktopFormDialog(
        title:title,width:420,
        content:TextFormField(key:const ValueKey('windows-metadata-name'),
          controller:controller,autofocus:true,maxLength:48,
          decoration:InputDecoration(labelText:desktopLabel),
          onFieldSubmitted:(v)=>Navigator.pop(ctx,v.trim())),
        actions:[
          TextButton(key:const ValueKey('windows-metadata-cancel'),
            onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(key:const ValueKey('windows-metadata-save'),
            onPressed:()=>Navigator.pop(ctx,controller.text.trim()),child:Text(tr('Save'))),
        ]),conserveMotion:conserveMotion??false);
    }finally{controller.dispose();}
  }
  var name=initial;
  Widget dialog(BuildContext ctx)=>AlertDialog(
    title:Text(title),content:TextFormField(initialValue:initial,autofocus:true,maxLength:48,
      onChanged:(v)=>name=v,onFieldSubmitted:(v)=>Navigator.pop(ctx,v.trim())),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
      FilledButton(onPressed:()=>Navigator.pop(ctx,name.trim()),child:Text(tr('Save')))]);
  return conserveMotion==null?showDialog<String>(context:context,builder:dialog):
    _motionActionDialog<String>(context,dialog,conserveMotion:conserveMotion);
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
      Text(trFormat('Estimated consistency {score}/100 · Measured above reference',{'score':score}),textAlign:TextAlign.center),
      Row(children:[for(final c in reference)Expanded(child:Container(height:15,color:Color(c)))])
    ]);
  }
}

// Keep the original proof visible while a draft owns input and its own undo boundary.
double? _desktopToolWidth(Widget page){
  if(!_desktop)return null;
  // Library storage replaces the Library route's controls and Back target.
  if(page is Workspace)return page.storageOnly?null:940;
  if(page is _HelpDocumentPage||page is _HelpDetailsPage||page is WelcomeTour)return 590;
  if(page is Review||page is _ProofPair||page is _CompareSaved)return 980;
  if(page is _FramePicker)return 520;
  if(page is CropSheet)return 960;
  if(page is LayoutEditor||page is DesktopLutInspector)return 960;
  if(page is _Lab||page is ColourComparison)return 1020;
  if(page is _Mixer)return 960;
  if(page is ShadowInspector)return 960;
  if(page is _Selective)return 960;
  if(page is _Audition)return 960;
  return null;
}

Widget _toolKeys(Widget child,Map<ShortcutActivator,VoidCallback> keys)=>
  !_desktop?child:CallbackShortcuts(bindings:keys,child:Focus(autofocus:true,child:child));

class _ToolDock extends StatefulWidget {
  final double initial;
  final Widget child;
  const _ToolDock(this.initial,this.child);
  @override State<_ToolDock> createState()=>_ToolDockState();
}
class _ToolDockState extends State<_ToolDock>{
  double? width;
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,box){
    final maxWidth=box.maxWidth>=860?box.maxWidth-140:box.maxWidth;
    // Saved Library comparison starts wide enough for its report if feasible,
    // without changing other tools or overriding a deliberate divider drag.
    final initial=widget.child is _CompareSaved?
      math.max(widget.initial,640+_libraryComparisonReportWidth(context)+1+_WinSpace.gutter):widget.initial;
    final w=box.maxWidth<860?maxWidth:(width??initial).clamp(420.0,maxWidth).toDouble();
    return Align(alignment:Alignment.centerRight,child:Material(elevation:14,
      child:SizedBox(width:w,height:box.maxHeight,child:Row(textDirection:TextDirection.ltr,children:[
        MouseRegion(cursor:SystemMouseCursors.resizeColumn,child:GestureDetector(
          behavior:HitTestBehavior.opaque,onDoubleTap:()=>setState(()=>width=null),
          onHorizontalDragUpdate:(d)=>setState(()=>width=(w-d.delta.dx).clamp(420.0,math.max(420.0,maxWidth)).toDouble()),
          child:const VerticalDivider(width:8))),
        Expanded(child:MediaQuery(data:MediaQuery.of(context).copyWith(size:Size(w-8,box.maxHeight)),
          child:CallbackShortcuts(child:Focus(
            autofocus:widget.child is _Mixer||widget.child is ColourComparison,
            skipTraversal:true,child:ScaffoldMessenger(child:widget.child)),bindings:{
            const SingleActivator(LogicalKeyboardKey.escape):()=>Navigator.maybePop(context),
          }))),
      ]))));
  });
}

Map<ShortcutActivator,VoidCallback> _nudgeKeys(ValueChanged<Offset> move)=>{
  for(final step in {
    LogicalKeyboardKey.arrowLeft:Offset(-1,0),LogicalKeyboardKey.arrowRight:Offset(1,0),
    LogicalKeyboardKey.arrowUp:Offset(0,-1),LogicalKeyboardKey.arrowDown:Offset(0,1),
  }.entries)for(final large in [false,true])
    SingleActivator(step.key,shift:large):()=>move(step.value*(large?10.0:1.0)),
};
