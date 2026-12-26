part of 'main.dart';

typedef _SelectiveRevision=({int generation,_Edit settings});

class _Selective extends StatefulWidget{
  final _Edit settings;
  final Uint8List initial;
  final int generation;
  final _SelectiveRevision? Function() current;
  const _Selective(this.settings,this.initial,this.generation,this.current);
  @override State<_Selective> createState()=>_SelectiveState();
}

class _SelectiveState extends State<_Selective>{
  static const _defaults={'@count':0,'@tool':0,'@brightness':12,'@contrast':0,
    '@saturation':0,'@radius':100,'@feather':70};
  late final _Edit edit={..._defaults,...widget.settings};
  late int editorGeneration=widget.generation;
  final touched=<String>{};
  bool maskChanged=false;
  bool maskField(String key)=>key=='@count'||key=='@tool'||RegExp(r'^@(x|y|break)\d+$').hasMatch(key);
  void apply(){
    // A tap can reach the previously enabled button before the pending
    // proof state is painted. Never commit a mask the user has not seen.
    if(drawing||loading||failed)return;
    final current=widget.current();
    if(current==null){notice(context,tr('Wait for the preview'));return;}
    if(current.generation==editorGeneration){
      // The inspector fills in local defaults for its controls. Opening it
      // or reverting a slider is not an editor change: do not add a phantom
      // Undo entry or discard the user's pending Redo history.
      if(mapEquals(edit,{..._defaults,...current.settings})){
        Navigator.pop(context);return;
      }
      Navigator.pop(context,(generation:editorGeneration,settings:edit));return;
    }
    // Coordinates belong to the crop on which the user painted. Never
    // silently transplant them onto differently framed artwork.
    if(const ['x','y','zoom','flip','rotation','fill','Border'].any((key)=>edit[key]!=current.settings[key])){
      notice(context,tr('The photo changed. Choose an option again.'));return;
    }
    // Auto may also adjust an existing mask's effects. Preserve explicitly
    // edited axes and drawn geometry, but take untouched fields from the
    // current edit, then require a new proof and explicit approval.
    final next=<String,num>{..._defaults,...current.settings};
    if(maskChanged){
      next.removeWhere((key,_)=>maskField(key));
      next.addEntries(edit.entries.where((e)=>maskField(e.key)));
    }
    for(final key in touched){next[key]=edit[key]!;}
    setState((){edit.clear();edit.addAll(next);editorGeneration=current.generation;});
    refresh();
    notice(context,tr('The photo changed. Choose an option again.'));
  }
  late Uint8List photo=widget.initial;
  String property='brightness';
  Timer? timer;
  int ticket=0;
  bool strokeActive=false,drawing=false,loading=false,failed=false;
  Offset? gradientStart;
  int get count=>edit['@count']!.toInt();
  int get tool=>edit['@tool']!.toInt();
  @override void dispose(){
    timer?.cancel();
    // The route is already leaving. A detached native host must not
    // turn its best-effort cleanup into an unhandled editor error.
    bridge.invokeMethod<void>('closeOptions').catchError((_){});super.dispose();
  }
  void refresh(){
    final id=++ticket;timer?.cancel();
    setState((){loading=true;failed=false;});
    timer=Timer(const Duration(milliseconds:110),()async{
      Uint8List? bytes;
      try{
        bytes=await bridge.invokeMethod<Uint8List>('optionPreview',{...edit,'previewWidth':600,'previewChannel':'selective'});
      }catch(_){/* The current request exposes an explicit retry below. */}
      if(!mounted||ticket!=id)return;
      setState((){
        loading=false;failed=bytes==null||bytes.isEmpty;
        if(!failed)photo=bytes!;
      });
    });
  }
  void clear(){
    maskChanged=true;
    edit.removeWhere((k,v)=>RegExp(r'^@(x|y|break)\d+$').hasMatch(k));
    edit['@count']=0;
  }
  // Clearing or changing tools may happen while the recognizer still
  // owns a pointer. Ignore the rest of that stroke until a new pan begins.
  void cancelStroke(){strokeActive=false;gradientStart=null;drawing=false;}
  void beginStroke(Offset p,double scale){
    strokeActive=true;
    if(tool==0){point(p,scale,true);return;}
    // Linear and radial masks need two different points. Until a real drag
    // begins, a tap/cancel must leave both the existing mask and its proof intact.
    gradientStart=p;
  }
  void updateStroke(Offset p,double scale){
    if(!strokeActive)return;
    final start=gradientStart;
    if(start!=null){
      if(framePoint(start,scale)==framePoint(p,scale))return;
      gradientStart=null;
      point(start,scale,true);
    }
    point(p,scale,false);
  }
  void finishStroke(){
    if(!strokeActive)return;
    strokeActive=false;gradientStart=null;
    if(tool!=0&&!drawing)return;
    setState(()=>drawing=false);
    refresh();
  }
  Offset framePoint(Offset p,double scale)=>Offset(
    (p.dx/scale).round().clamp(0,1200).toDouble(),
    (p.dy/scale).round().clamp(0,1600).toDouble());
  void point(Offset p,double scale,bool start){
    if(start){
      // A new stroke makes the previous preview request obsolete immediately,
      // not only once the finger is lifted.
      ticket++;timer?.cancel();loading=false;failed=false;
      if(tool!=0)clear();
    }
    final k=tool==0?count:start?0:1;
    if(k>=1024)return;
    final position=framePoint(p,scale);
    final x=position.dx.toInt(),y=position.dy.toInt();
    if(!start&&tool==0&&k>0&&(x-edit['@x${k-1}']!).abs()+(y-edit['@y${k-1}']!).abs()<8)return;
    setState((){
      maskChanged=true;
      edit['@x$k']=x;edit['@y$k']=y;edit['@break$k']=start?1:0;edit['@count']=k+1;drawing=true;
    });
  }
  @override Widget build(BuildContext context){
    final key='@$property';
    final low=property=='radius'?10.0:property=='feather'?1.0:-60.0;
    final high=property=='radius'?320.0:property=='feather'?100.0:60.0;
    return Scaffold(appBar:AppBar(title:Text(tr('Selective')),actions:[
      IconButton(tooltip:tr('Clear mask'),icon:const Icon(Icons.layers_clear),onPressed:(){setState((){cancelStroke();clear();});refresh();}),
      TextButton(onPressed:drawing||loading||failed?null:apply,child:Text(tr('Apply')))]),
      body:SafeArea(child:Column(children:[
        Expanded(child:Center(child:AspectRatio(aspectRatio:.75,child:LayoutBuilder(builder:(_,box){
          final scale=box.maxWidth/1200;
          return GestureDetector(onPanDown:(e)=>beginStroke(e.localPosition,scale),
            onPanUpdate:(e)=>updateStroke(e.localPosition,scale),
            onPanEnd:(_)=>finishStroke(),
            onPanCancel:finishStroke,
            child:ClipRect(child:CustomPaint(foregroundPainter:drawing?_MaskOverlay(edit):null,
              child:Image.memory(photo,fit:BoxFit.fill,gaplessPlayback:true))));
        })))),
        if(loading)const LinearProgressIndicator(minHeight:3),
        if(failed)Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          Flexible(child:Text(tr('Preview unavailable'),textAlign:TextAlign.center)),
          TextButton(onPressed:refresh,child:Text(tr('Retry preview'))),
        ]),
        Text(tr(tool==0?'Paint on the photo · Soft brush':'Drag from full effect toward zero'),textAlign:TextAlign.center),
        Wrap(spacing:6,children:[for(int i=0;i<3;i++)ChoiceChip(
          showCheckmark:false,label:Text(tr(['Brush','Linear','Radial'][i])),selected:tool==i,
          onSelected:(_){if(tool!=i){setState((){cancelStroke();clear();edit['@tool']=i;property='brightness';});refresh();}})]),
        LayoutBuilder(builder:(context,box){
          final label='${tr(property)} ▾',number='${edit[key]}';
          double width(String value){
            final painter=TextPainter(text:TextSpan(text:value,style:DefaultTextStyle.of(context).style),
              textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context),
              maxLines:1)..layout();
            final result=painter.width;painter.dispose();return result;
          }
          final compact=width(label)+24+math.max(44,width(number)+8)+120>box.maxWidth;
          final selector=PopupMenuButton<String>(initialValue:property,onSelected:(s)=>setState(()=>property=s),
            itemBuilder:(_)=>[for(final k in ['brightness','contrast','saturation','feather',if(tool==0)'radius'])
              PopupMenuItem(value:k,child:Text(tr(k)))],
            child:Padding(padding:const EdgeInsets.all(12),child:Text(label)));
          final slider=Slider(value:edit[key]!.toDouble(),min:low,max:high,
            onChanged:(v){setState((){edit[key]=v.round();touched.add(key);});refresh();});
          final value=ConstrainedBox(constraints:const BoxConstraints(minWidth:44),
            child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),
              child:Text(number,textAlign:TextAlign.end)));
          // Long labels or large system text must not consume the slider.
          // Stack the selector and value above a full-width slider only
          // when the original one-line layout would be too crowded.
          return compact?Column(children:[
            Row(children:[Expanded(child:selector),value]),slider,
          ]):Row(children:[selector,Expanded(child:slider),value]);
        })
      ])));
  }
}

class _MaskOverlay extends CustomPainter{
  final _Edit edit;
  _MaskOverlay(this.edit);
  @override void paint(Canvas canvas,Size size){
    final s=size.width/1200;
    final paint=Paint()..color=accent.withOpacity(.45)..strokeCap=StrokeCap.round
      ..strokeWidth=(edit['@tool']==0?edit['@radius']!*s*2:3.0)..style=PaintingStyle.stroke;
    Offset? prev;
    for(int k=0;k<edit['@count']!;k++){
      final p=Offset(edit['@x$k']!*s,edit['@y$k']!*s);
      if(edit['@break$k']==1)prev=p;
      canvas.drawLine(prev??p,p,paint);
      if(edit['@tool']==2&&prev!=null)canvas.drawCircle(prev,(p-prev).distance,paint);
      prev=p;
    }
  }
  @override bool shouldRepaint(_MaskOverlay old)=>true;
}
