part of 'main.dart';

class _OptionBrowser extends StatefulWidget {
  final String category;
  final List names;
  final int selected;
  final Map<String,num> Function(int) settings;
  const _OptionBrowser(this.category,this.names,this.selected,this.settings);
  @override State<_OptionBrowser> createState()=>_OptionBrowserState();
}

class _OptionBrowserState extends State<_OptionBrowser>{
  String query='';
  final cache=<int,Uint8List>{};
  final visible=<int,int>{};
  final queue=<int>[];
  final failed=<int>{};
  bool running=false,inspecting=false;
  Timer? schedule;
  final scroll=ScrollController();

  @override void dispose(){
    schedule?.cancel();
    scroll.dispose();
    bridge.invokeMethod<void>('closeOptions');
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
      return await bridge.invokeMethod<Uint8List>('optionPreview',
        {...widget.settings(id),'previewWidth':width});
    }on PlatformException{return null;}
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
    final image=request(id,600);
    final apply=await showDialog<bool>(context:context,builder:(ctx)=>Dialog(
      insetPadding:const EdgeInsets.symmetric(horizontal:14,vertical:30),
      backgroundColor:surface,child:Padding(padding:const EdgeInsets.all(14),
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          Text(widget.names[id],textAlign:TextAlign.center,style:Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height:12),
          Flexible(child:AspectRatio(aspectRatio:.75,child:FutureBuilder<Uint8List?>(
            future:image,builder:(_,snapshot){
              final bytes=snapshot.data??cache[id];
              if(bytes==null&&snapshot.connectionState==ConnectionState.done){
                return const Center(child:Text('Preview unavailable'));
              }
              return Stack(fit:StackFit.expand,children:[
                if(bytes!=null)InteractiveViewer(maxScale:8,child:Image.memory(bytes,
                  fit:BoxFit.fill,filterQuality:FilterQuality.none,gaplessPlayback:true)),
                if(snapshot.connectionState!=ConnectionState.done)
                  const Center(child:CircularProgressIndicator()),
              ]);
            }))),
          const SizedBox(height:14),
          Row(children:[
            Expanded(child:TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Back'))),
            Expanded(child:FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))),
          ]),
        ]))));
    inspecting=false;
    if(!mounted)return;
    if(apply==true){Navigator.pop(context,id);}else{pump();}
  }

  @override Widget build(BuildContext context){
    final list=widget.names;
    final ids=[for(int i=0;i<list.length;i++)
      if(list[i]!=''&&list[i].toString().toLowerCase().contains(query))i];
    // Keep persisted indices stable while making the adaptive mode easy to find.
    if(widget.category=='Dither'&&query.isEmpty){
      for(final name in ['Adaptive ordered','Adaptive regional','Perceptual']){
        final id=list.indexOf(name);
        if(id>0&&ids.remove(id))ids.insert(1,id);
      }
    }
    if(widget.category=='Color'&&query.isEmpty){
      final ink=list.indexOf('OpenInk 3');
      if(ink>1&&ids.remove(ink))ids.insert(2,ink);
    }
    final looks=widget.category=='Looks';
    final color=widget.category=='Color';
    final title=color?'Color calibration':widget.category;
    return Padding(padding:EdgeInsets.only(bottom:MediaQuery.viewInsetsOf(context).bottom),
      child:FractionallySizedBox(heightFactor:.88,child:Column(children:[
        Text(title,style:Theme.of(context).textTheme.titleLarge),
        const SizedBox(height:4),
        if(looks)TextButton.icon(onPressed:()=>Navigator.pop(context,-1),
          icon:const Icon(Icons.add_circle_outline),label:const Text('Save current look')),
        if(list.isNotEmpty)const Text('Tap to apply · Hold to enlarge',style:TextStyle(color:Colors.white70,fontSize:13)),
        if(list.length>9)Padding(padding:const EdgeInsets.fromLTRB(16,12,16,0),child:TextField(
          decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:'Search options',
            filled:true,fillColor:Colors.white10,isDense:true,
            border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)),
          onChanged:(s){
            if(scroll.hasClients)scroll.jumpTo(0);
            setState(()=>query=s.toLowerCase().trim());
          })),
        Expanded(child:ids.isEmpty?Center(child:Padding(padding:const EdgeInsets.all(24),
          child:Text(looks&&list.isEmpty?'Save your first look to preview it on any photo.':'No matching options',
            textAlign:TextAlign.center))):
          LayoutBuilder(builder:(_,box){
            final scale=MediaQuery.textScalerOf(context).scale(13)/13;
            final n=((box.maxWidth-20)/(108*scale.clamp(1,1.6))).floor().clamp(2,5).toInt();
            final w=(box.maxWidth-32-(n-1)*10)/n;
            return GridView.builder(controller:scroll,
              keyboardDismissBehavior:ScrollViewKeyboardDismissBehavior.onDrag,
              cacheExtent:35,padding:const EdgeInsets.fromLTRB(16,14,16,26),
              gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:n,
                crossAxisSpacing:10,mainAxisSpacing:12,mainAxisExtent:w*4/3+46*scale),
              itemCount:ids.length,itemBuilder:(_,i){
                final id=ids[i];
                return _OptionTile(key:ValueKey(id),owner:this,id:id);
              });
          })),
      ])));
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
    final String name=sheet.widget.names[id];
    return Semantics(selected:selected,button:true,
      child:Material(clipBehavior:Clip.antiAlias,color:selected?accent:const Color(0xff302f38),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15),
          side:BorderSide(color:selected?accent:Colors.white12,width:selected?2.5:1)),
        child:InkWell(onTap:()=>Navigator.pop(context,id),onLongPress:()=>sheet.inspect(id),
          child:Column(children:[
            AspectRatio(aspectRatio:.75,child:Stack(fit:StackFit.expand,children:[
              if(bytes!=null)Image.memory(bytes,fit:BoxFit.fill,filterQuality:FilterQuality.low,
                excludeFromSemantics:true)
              else ColoredBox(color:const Color(0xff272631),child:Center(child:
                Icon(sheet.failed.contains(id)?Icons.broken_image_outlined:Icons.image_outlined,
                  color:Colors.white38))),
              if(selected)const Positioned(right:7,top:7,child:CircleAvatar(radius:12,
                backgroundColor:accent,child:Icon(Icons.check,size:17,color:Colors.black))),
            ])),
            Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),
              child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:ConstrainedBox(
                constraints:BoxConstraints(maxWidth:math.max(100.0,MediaQuery.sizeOf(context).width/3-16)),
                child:Text(name,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(
                  fontWeight:FontWeight.w600,fontSize:13,height:1.12,
                  color:selected?Colors.black:Colors.white))))))),
          ]))));
  }
}
