// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// The selected tree and browsing position survive a trip to the editor,
/// but no folder permission is persisted across app launches.
class _FolderBrowseSession {
  final int id;
  final String title;
  final List<String> names;
  int anchor=0;
  _FolderBrowseSession(this.id,this.title,this.names);
}

/// The gallery keeps only a small LRU of completed proofs. Cells own their
/// native requests; disposing an offscreen cell cancels its queued work.
class _FolderProofs {
  final int session;
  final Map<String,num> look;
  final _ready=<String,Uint8List>{};
  _FolderProofs(this.session,this.look);
  String key(int index,int width)=>'$index/$width';
  Uint8List? cached(int index,int width){
    final k=key(index,width),value=_ready.remove(k);
    if(value!=null)_ready[k]=value;
    return value;
  }
  Future<Uint8List?> load(int index,int width)async{
    return await bridge.invokeMethod<Uint8List>('galleryPreview',{
      ...look,'session':session,'index':index,'width':width,
    });
  }
  void remember(int index,int width,Uint8List bytes){
    _ready.remove(key(index,width));
    _ready[key(index,width)]=bytes;
    while(_ready.length>40)_ready.remove(_ready.keys.first);
  }
  void cancel(int index,int width){
    unawaited(bridge.invokeMethod<void>('cancelGalleryPreview',{
      'session':session,'index':index,'width':width,
    }).catchError((Object _){}));
  }
}

class _FolderProof extends StatefulWidget {
  final _FolderProofs proofs;
  final int index,width;
  const _FolderProof({required this.proofs,required this.index,required this.width,super.key});
  @override State<_FolderProof> createState()=>_FolderProofState();
}
class _FolderProofState extends State<_FolderProof>{
  Uint8List? bytes;
  bool failed=false,loading=false;
  int generation=0;
  @override void initState(){super.initState();load();}
  void load(){
    final known=widget.proofs.cached(widget.index,widget.width);
    if(known!=null){bytes=known;failed=false;loading=false;return;}
    final ticket=++generation;
    loading=true;failed=false;
    widget.proofs.load(widget.index,widget.width).then((result){
      if(!mounted||ticket!=generation)return;
      setState((){
        loading=false;failed=result==null||result.isEmpty;bytes=result;
        if(!failed)widget.proofs.remember(widget.index,widget.width,result!);
      });
    },onError:(Object _){
      if(mounted&&ticket==generation)setState((){loading=false;failed=true;});
    });
  }
  @override void dispose(){
    generation++;
    if(loading)widget.proofs.cancel(widget.index,widget.width);
    super.dispose();
  }
  Widget unavailable()=>Center(child:IconButton(
    tooltip:tr('Retry thumbnail'),onPressed:()=>setState(load),
    icon:const Icon(Icons.refresh_rounded)));
  @override Widget build(BuildContext context){
    if(failed)return unavailable();
    if(bytes==null)return Center(child:Icon(Icons.image_outlined,
      color:Theme.of(context).colorScheme.onSurfaceVariant));
    return Image.memory(bytes!,fit:BoxFit.contain,cacheWidth:widget.width,
      excludeFromSemantics:true,errorBuilder:(_,__,___)=>unavailable(),
      frameBuilder:(context,child,frame,synchronous)=>synchronous?child:AnimatedOpacity(
        opacity:frame==null?0:1,duration:_motion(context,180),curve:Curves.easeOut,child:child));
  }
}

class _FolderGallery extends StatefulWidget {
  final _FolderBrowseSession folder;
  final String profile;
  List<String> get names=>folder.names;
  final Map<String,num> look;
  const _FolderGallery({required this.folder,required this.profile,required this.look});
  @override State<_FolderGallery> createState()=>_FolderGalleryState();
}
class _FolderGalleryState extends State<_FolderGallery>{
  late final proofs=_FolderProofs(widget.folder.id,widget.look);
  ScrollController? scroll;
  int columns=1;
  double stride=1;
  final gridAnchor=_LibraryGridAnchor();
  bool inspecting=false;
  void remember(){
    if(scroll?.hasClients!=true||inspecting||widget.names.isEmpty)return;
    widget.folder.anchor=((scroll!.offset/stride).floor()*columns).clamp(0,widget.names.length-1);
  }
  @override void dispose(){gridAnchor.cancel();scroll?.dispose();super.dispose();}
  Future<void> inspect(int index)async{
    if(inspecting)return;
    inspecting=true;
    final opened=await openPage<int>(context,_FolderGalleryDetail(
      proofs:proofs,names:widget.names,index:index),waitForExit:true);
    if(!mounted)return;
    inspecting=false;
    if(opened!=null){widget.folder.anchor=opened;Navigator.pop(context,'edit');}
  }
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    return Scaffold(
      appBar:AppBar(title:Text(widget.folder.title,maxLines:1,overflow:TextOverflow.ellipsis),
        actions:[IconButton(tooltip:tr('Choose another folder'),icon:const Icon(Icons.folder_open_outlined),
          onPressed:()=>Navigator.pop(context,'change'))]),
      body:SafeArea(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Padding(padding:const EdgeInsets.fromLTRB(20,10,20,12),child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(tr('Art gallery'),style:theme.textTheme.headlineSmall),
            const SizedBox(height:4),
            Text('${widget.names.length} · ${tr("E Ink preview")} · ${tr(widget.profile)}',
              style:theme.textTheme.bodySmall),
            Text(tr('Approximate preview'),style:theme.textTheme.bodySmall),
          ])),
        Expanded(child:widget.names.isEmpty?
          Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(
            mainAxisSize:MainAxisSize.min,children:[
              const Icon(Icons.photo_library_outlined,size:42),const SizedBox(height:12),
              Text(tr('No images in this folder'),textAlign:TextAlign.center),
              const SizedBox(height:12),
              OutlinedButton(onPressed:()=>Navigator.pop(context),child:Text(tr('Back'))),
            ]))):
          LayoutBuilder(builder:(context,box){
            columns=(box.maxWidth~/180).clamp(1,5);
            stride=(box.maxWidth-36-16*(columns-1))/columns*4/3+18;
            if(scroll==null)scroll=ScrollController(
              initialScrollOffset:widget.folder.anchor~/columns*stride,keepScrollOffset:false)..addListener(remember);
            final controller=scroll!;
            gridAnchor.layout(controller,columns,stride);
            return GridView.builder(
              controller:controller,
              key:const ValueKey('folder-art-grid'),
              padding:const EdgeInsets.fromLTRB(18,0,18,24),
              gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount:columns,mainAxisSpacing:18,crossAxisSpacing:16,childAspectRatio:.75),
              cacheExtent:0,itemCount:widget.names.length,
              itemBuilder:(context,index)=>Semantics(
                label:widget.names[index],button:true,
                onTap:()=>inspect(index),container:true,
                child:Material(color:theme.colorScheme.surfaceContainerHighest,
                  shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(3),
                    side:BorderSide(color:theme.colorScheme.outlineVariant)),
                  elevation:2,clipBehavior:Clip.antiAlias,
                  child:InkWell(key:ValueKey('folder-art-$index'),excludeFromSemantics:true,onTap:()=>inspect(index),
                    child:Padding(padding:const EdgeInsets.all(5),child:_FolderProof(
                      key:ValueKey('folder-proof-$index'),proofs:proofs,index:index,width:300))))));
          })),
      ])));
  }
}

class _FolderGalleryDetail extends StatefulWidget{
  final _FolderProofs proofs;
  final List<String> names;
  final int index;
  const _FolderGalleryDetail({required this.proofs,required this.names,required this.index});
  @override State<_FolderGalleryDetail> createState()=>_FolderGalleryDetailState();
}
class _FolderGalleryDetailState extends State<_FolderGalleryDetail>{
  late int index=widget.index;
  late final pages=PageController(initialPage:index);
  bool opening=false,openFailed=false;
  @override void dispose(){pages.dispose();super.dispose();}
  Future<void> edit()async{
    if(opening)return;
    setState((){opening=true;openFailed=false;});
    final selected=index;
    try{
      final ok=await bridge.invokeMethod<bool>('openGalleryPhoto',{
        'session':widget.proofs.session,'index':selected,
      });
      if(!mounted)return;
      if(ok==true){
        setState(()=>opening=false);
        Navigator.pop(context,selected);return;
      }
      setState(()=>openFailed=true);
    }catch(_){
      if(mounted)setState(()=>openFailed=true);
    }finally{if(mounted)setState(()=>opening=false);}
  }
  void move(int direction)=>pages.animateToPage(index+direction,
    duration:_motion(context,220)==Duration.zero?const Duration(milliseconds:1):_motion(context,220),
    curve:Curves.easeOutCubic);
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    return PopScope(canPop:!opening,child:Scaffold(
      appBar:AppBar(title:Text('${index+1} / ${widget.names.length}'),
        leading:BackButton(onPressed:opening?null:()=>Navigator.pop(context))),
      body:SafeArea(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Expanded(child:PageView.builder(
          controller:pages,physics:opening?const NeverScrollableScrollPhysics():null,
          onPageChanged:(value)=>setState((){index=value;openFailed=false;}),
          itemCount:widget.names.length,itemBuilder:(context,i)=>Padding(
            padding:const EdgeInsets.fromLTRB(18,8,18,14),
            child:Center(child:AspectRatio(aspectRatio:.75,child:Material(
              color:theme.colorScheme.surfaceContainerHighest,elevation:3,
              child:_FolderProof(key:ValueKey('folder-detail-$i'),proofs:widget.proofs,index:i,width:600))))))),
        Padding(padding:const EdgeInsets.symmetric(horizontal:18),child:Text(widget.names[index],
          textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:theme.textTheme.titleSmall)),
        if(openFailed)Padding(padding:const EdgeInsets.fromLTRB(18,4,18,0),
          child:Text(tr('Could not open photo'),textAlign:TextAlign.center,
            style:theme.textTheme.bodySmall?.copyWith(color:theme.colorScheme.error))),
        const SizedBox(height:8),
        Padding(padding:const EdgeInsets.fromLTRB(12,0,12,12),child:Row(children:[
          IconButton(tooltip:tr('Previous photo'),onPressed:opening||index==0?null:()=>move(-1),
            icon:const Icon(Icons.chevron_left)),
          Expanded(child:FilledButton(key:const ValueKey('folder-edit-photo'),
            onPressed:opening?null:edit,child:Text(tr(opening?'Opening…':'Edit photo'),textAlign:TextAlign.center))),
          IconButton(tooltip:tr('Next photo'),onPressed:opening||index==widget.names.length-1?null:()=>move(1),
            icon:const Icon(Icons.chevron_right)),
        ])),
      ]))));
  }
}
